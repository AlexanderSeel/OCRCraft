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

-- A soft play ball and inspected band anchor are independent requirements.
-- Do not infer either from the presence of a medicine ball or climbing rig.
INSERT INTO equipment (seed_key,name_de,name_en,quantity_available)
SELECT req.key,req.de,req.en,0 FROM (VALUES
 ('soft-play-ball','Leichter Schaumstoffball','Light foam ball'),
 ('band-anchor','Geprüfter Bandanker','Load-rated band anchor')
) req(key,de,en)
WHERE NOT EXISTS (SELECT 1 FROM equipment WHERE seed_key=req.key)
  AND EXISTS (SELECT 1 FROM raw_imports WHERE canonical_name IN ('band squat row','medicine ball chest push multiple response'));

-- Match only known, unedited imports. A prior machine equipment conversion
-- is not approval of the new movement or its illustrations.
CREATE TEMP TABLE selected_imports AS
SELECT e.id,x.*
FROM raw_imports e JOIN (VALUES
  ('assisted motion russian twist','d5497f8513bff2f1e81ced9d973730a411d3f0f663474a37a1029e76eff4a71b','0014','medicine-ball','medicine-ball','approved','medicine-ball','low'),
  ('band alternating v-up','507d752b78fab047af49aa3cb2be19d734a11002ce546d2dd67002e4e3bb18d5','0969','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band alternating v-up with simple','d1c91962cba62b8f5616703fd358465024a87481653d18827cf227186e3d60c5','3pqGMQj','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band assisted wheel rollerout','817f0c454ffd362466b7504ed03ec69a312f04a22450f453e6ae3b2f18296812','0971','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band bench press','1d4fe553397c40d62a60a951222c9fa8fbd0bbae3cd825b5a81f301f0eb9b28c','1254','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band bent-over hip extension','1529a0ea4538db413751f3332c8a79659daab4c8b45ed010b91baef16aff1f89','0980','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band close-grip pulldown','d9d1e57efd9be24fdd63887caa7a1663dd8bd596675b87965dd67d32e5c04e4e','0974','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band close-grip push-up','5a9918f8a6888a7ab983ad489411badb46262b5f5154e223b9cda84c6bd2233c','0975','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band concentration curl','59691ba2c332f0b3e3adfcdd7e0b95476b8a9ac122c3c2467e76a8f6a0b86ce5','0976','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band fixed back close grip pulldown','a6cc164efc1554560d365f76d0e0182445b78e407e3d9fa85102eb142720d0f1','3117','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band fixed back underhand pulldown','0930365355cec0b825f27108091ab528ef1c205a02f4597680ef8c3262773639','3116','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band front lateral raise','79340f35e3b1fa5ea74dbe8cd5b7013271460995faadd95390710f42b9e01b2f','0977','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band horizontal pallof press','512331fc18941a2cbb7a6eb18a5d6f5d96f812c533bb4da3107fb01726431055','0979','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band jack knife sit-up','101772546e1f417fa3b6de351be70a5d2410293b61de51f06cd84991ba3d2735','0981','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band kneeling one arm pulldown','d4a495878317a81d3236cdb06623925bfc2ba2abd8df0dd49e61d522993a0aae','0983','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band kneeling twisting crunch','e63429ff68bea526ddf032c0dc829c66d3fba46506d5a88b60b64e0494ebbb39','0985','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band lying hip internal rotation','b67ce990d0ba63e89ec223c64c51a2e11c7880c373e32bde47a2d165e26aa814','0984','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band lying straight leg raise','016862af2e4879adf8859768c3ae28d2dc59fccdba1ad1949d8be3bbef8072b7','1002','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band one arm overhead biceps curl','3f18afc8f1bf836b6f67569ac2e9b802e467c611e9ff199a15e8188438de3c2e','0986','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band one arm single leg split squat','0605d9b036bff5d68b5c3e26d63b543437ca359fd20c777b7294875999b90420','0987','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band one arm standing low row - lateral variation','6e29b16f0b17485fed537f3c499b0bd54d38c4b0815dd427b408e0732c8d6ddd','0988','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band one arm twisting chest press','69399657921e533acaca2f2bb1237e65790a5db8c6eb6dda99a7227e36202804','0989','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band one arm twisting seated row','670d33678f760d2777795b24edacd5d08fd25e5c3163c001a34a13af81449152','0990','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band pull through','e1c608f199d0a0e924b6363f486ee65138e028ab985e91d679ac7842665778d6','0991','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band seated hip internal rotation','3b470647147c32f5666c6d3a80549bcd4e475583b198837d78eeffa93cd81b7b','0996','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band seated twist pure','ce200888fbc21e2b47b47a78a952dfeea5e958b3775c57569ba1021a7cc30707','1011','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band side triceps extension','9a42f3c6f2a9394e523a2e614449ad613fb68ff9646239d24e83cbd308c527e6','0998','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band single leg calf raise','8bd2b40fe12ef90e6f16c25518f2e5183a33b4a244c44156b017d62427e0e59f','0999','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band single leg reverse calf raise','574858563dcc97bcd8de95c1f75601a9a12ebf8e4d798742228dd2b1aaafb1a3','1000','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band single leg split squat','790ffb2c3042e8a2b44c8fd3f3018fe90d1c41ac9d442214d09e47af8d7d09b7','1001','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band squat row','fe99b767ca298a412fed57051a8611f95173283756fbf50b2f1048007dcd8eea','1003','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band standing rear delt row','1038220e227891d967e354f774495e385d2bce28ab52d8947c8fcea9c94cbc58','1022','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band standing twisting crunch','ac38819f547f0e0057469f242c61ba48b9f0ad94b17feb5eddbd39cb103149eb','1005','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band step-up','5af85b2ee93932db5464b25e9488263d0c7ffeb0c8342aab6100ac78c6811b40','1008','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band stiff leg deadlift','d84746e96460f7722adc0318330b1733ef44755883b2d9c2f7ecb0b0bd22c82d','1009','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band straight back stiff leg deadlift','e2aab4eb83edc5b4368bf5e7c356c05c2ee0f10653f57530bf04d5564edff3b4','1023','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band twisting overhead press','05658a3e95f6293b5066657d6eb987106a8a5cc5e69d844930fb6a53e7422f9b','1012','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band two legs calf raise - (band under both legs) v. 2','2b870232c48853676533930347a20fe80b0c1426c943d7b30b09ded4abebee80','1369','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band underhand pulldown','886271268981d488d3c9ad2267d856e77bd00fe4f0eeee635f89b34ab37aef08','0I5fUyn','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band v-up','d0dcc3c7451a109f821758b1654c45e99ccbcf2ec89dc7ec67cef500cd32b52a','1014','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band vertical pallof press','65a2d8a399b9784088562b905e36b8d5deba5169da92bc9058066e7754b90280','1015','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band vertical pallof press - seated variation','f3da658f0e2f715ac3814c3a7f415776238c98a12b50f2309a046d42b86f6463','kLiIFdB','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band y-raise','f2c9d22c1706170414e2cf914e66cd6a42ee74409bb8ebb3c377e07d53808a68','1017','resistance-band','resistance-band','approved','resistance-band','low'),
  ('dynamic style band side triceps extension','050fd2b2120c06ef55d1c8d7c9fb9d09de300cd4ee36e3679aa83d228e79d8e9','omsF3RN','resistance-band','resistance-band','approved','resistance-band','low'),
  ('fast band straight leg deadlift','ff35ddb96d9b0df392afcaa882940c78fb814788625e37a7a5152916352a9bcf','1010','resistance-band','resistance-band','approved','resistance-band','low'),
  ('fast style resistance band seated hip abduction','25eff85b0f8bad0f7a7d6d0ec76df30b6c2a408cb4bc380148e170e2720bd13b','Qj0HRAZ','resistance-band','resistance-band','approved','resistance-band','low'),
  ('medicine ball catch and overhead throw','9f471fc84359fd18db095d54bf5cedde74d22563d73a17b260023f7b7b407e2c','1353','medicine-ball','medicine-ball','approved','medicine-ball','low'),
  ('medicine ball chest push from 3 point stance','c3362122c1e2b4b1f2e32d3ec3a4a5e7a393ecd322950123bc5c33d110927d05','1303','medicine-ball','medicine-ball','approved','medicine-ball','low'),
  ('medicine ball chest push multiple response','a6e37d1643300b474ec7de1668e9aaf768d44473fe654541b7e3c3583ad6af03','1304','medicine-ball','medicine-ball','approved','medicine-ball','low'),
  ('medicine ball chest push single response','e75321e27fbb95c6d722193ff75534069b47016bf93745cd0ef1325dfb556141','1305','medicine-ball','medicine-ball','approved','medicine-ball','low'),
  ('medicine ball chest push with run release','8daf8277888428da0435d78f6b198b3fb2d116a8cae325b49092387074b6c649','1312','medicine-ball','medicine-ball','approved','medicine-ball','low'),
  ('medicine ball supine chest throw','6da1566d00d04506ea974a8ca206cdc075e8594d92b77329f034b7db1bc03d6a','1750','medicine-ball','medicine-ball','approved','medicine-ball','low'),
  ('narrow style band jack knife sit-up','b115b3a88f97179ccadedb951e61861d6cf1f57943033a62eca3a827730e99ab','58rdhvL','resistance-band','resistance-band','approved','resistance-band','low'),
  ('prone medicine ball close grip push up','05978fa2a38763b977a271d92e9871be5033a52f24b6f42b3559b9af31d2b965','iFsqlCD','medicine-ball','medicine-ball','approved','medicine-ball','low'),
  ('push-up medicine ball','b77fe5fb6ddb9770fc4cf008e6d7e02451ba9b3206d1acef678b37d55f7e057d','0663','medicine-ball','medicine-ball','approved','medicine-ball','low'),
  ('resistance band hip thrusts on knees (female)','e94ee0bf6adfe8e8f6e5dd2ba11d74fee70938185ce2e106502687430d23de8e','3236','resistance-band','resistance-band','approved','resistance-band','low'),
  ('resistance band leg extension','f69e018ec63abdbba125a310df0b5b77865ef63cdc881a2facda0ad636818b53','3007','resistance-band','resistance-band','approved','resistance-band','low'),
  ('resistance band seated biceps curl','1a0edb67646f2b8bab2c55ebe4c800b56bc0e42bb70838fa7bec4f2429fb3e17','3123','resistance-band','resistance-band','approved','resistance-band','low'),
  ('resistance band seated straight back row','5cd37a86813f2e3312ddb5524eca98e3d217ebd38803cae63b988de20121b685','3144','resistance-band','resistance-band','approved','resistance-band','low'),
  ('rough band push sit-up','511d2384ed75f7be503ba74dcf6d19b3cc9ba560e09cd883731032963754b9ab','0992','resistance-band','resistance-band','approved','resistance-band','low'),
  ('stability style band kneeling one arm pulldown','2bd63372109213c621efcb155be7b2960892af1dcbeea5f6d0c233dee0f2576b','JxrY9mC','resistance-band','resistance-band','approved','resistance-band','low'),
  ('supine style band alternating v-up','bb268a1f91a43a5b73da0e9a8a9ed5eb2e6774344ccee05d2072206fa24a3103','UI81amT','resistance-band','resistance-band','approved','resistance-band','low'),
  ('weighted seated bicep curl (on stability ball)','e698915dd04f330897c64b8595bb7ad0ef2eae88341a74e1ce8f43fce1a14f4e','0847','medicine-ball','medicine-ball','approved','medicine-ball','low')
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
  ('Band Anti-Rotation Press','92a82ea5d0bbab7458b285c92a10cd59cffd95472ff81ebfa51ee0326c120101','band-anti-rotation-press',10,'resistance-band'),
  ('band front raise','1c2e58ef2160c37df9c2b87520e862a6211323bb50db657ea9b5e913d165ddee',NULL,12,'resistance-band'),
  ('resistance band seated hip abduction','2496390ca3f037780de2934bac04fcfa664e154c5c3d5921c9e1cf43e97988ca',NULL,10,'box,resistance-band')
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
  ('band alternating v-up','band alternating v-up with simple','Beinwechsel, Band in beiden Händen und gleiche Ausgangslage. Der Zusatz einfach benennt keine andere Bewegung.'),
  ('band alternating v-up','supine style band alternating v-up','Beide Anleitungen beginnen in Rückenlage und nennen denselben Beinwechsel.'),
  ('band front raise','band front lateral raise','Die Arme gehen vor dem Körper bis Schulterhöhe. Kein Seitheben beschrieben.'),
  ('Band Anti-Rotation Press','band horizontal pallof press','Waagerechter Druck vor der Brust gegen seitlichen Bandzug.'),
  ('band jack knife sit-up','narrow style band jack knife sit-up','Gleiche Ausgangslage und Klappbewegung. Der Zusatz eng ändert keine Griffposition.'),
  ('band jack knife sit-up','band v-up','Gleichzeitiges Anheben beider Beine und des Oberkörpers mit demselben Bandgriff.'),
  ('band kneeling one arm pulldown','stability style band kneeling one arm pulldown','Gleicher einarmiger Zug im Kniestand vom hohen Anker. Keine zusätzliche Bewegungsphase.'),
  ('resistance band seated hip abduction','band seated hip internal rotation','Laut beiden Sprachfassungen werden die Knie im Sitz gegen das Band geöffnet. Keine Innenrotation.'),
  ('band side triceps extension','dynamic style band side triceps extension','Beidseitige Ellenbogenstreckung mit Band, keine abweichende Armstellung.'),
  ('band single leg calf raise','band single leg reverse calf raise','Auch die als umgekehrt bezeichnete Variante hebt die Ferse und verlagert auf den Vorfuß.'),
  ('band underhand pulldown','band fixed back underhand pulldown','Beidarmiger Zug zur Brust vom hohen Anker im etwas breiteren Untergriff.'),
  ('Band Anti-Rotation Press','band vertical pallof press','Der Text nennt einen seitlichen Anker und horizontalen Druck auf Brusthöhe, keine Überkopfphase.'),
  ('Band Anti-Rotation Press','band vertical pallof press - seated variation','Trotz des Namens beginnen die Schritte im Stand und führen den Bandgriff waagerecht nach vorn.'),
  ('resistance band seated hip abduction','fast style resistance band seated hip abduction','Beide Anleitungen öffnen die Knie langsam im Sitz mit dem Band oberhalb der Knie.'),
  ('medicine ball chest push multiple response','medicine ball chest push single response','Der Ball bleibt beim beidarmigen Herausdrücken in den Händen. Weder Abwurf noch einarmiger Stoß beschrieben.'),
  ('push-up medicine ball','prone medicine ball close grip push up','Beide Hände schulterbreit am Ball, gleicher Bewegungsablauf. Keine engere Griffposition in den Schritten.')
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
  ('reachball','1304','medicine ball chest push multiple response','a6e37d1643300b474ec7de1668e9aaf768d44473fe654541b7e3c3583ad6af03',6,'warmup','skill','balance-agility','coordination,strength_endurance','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'soft-play-ball','low','low','low'),
  ('rollwalk','1312','medicine ball chest push with run release','8daf8277888428da0435d78f6b198b3fb2d116a8cae325b49092387074b6c649',6,'main','skill','throw','coordination,ocr_technique','throw,walk,balance','full-body,quadriceps,glutes,shoulders,core','alternating','sagittal',1,'soft-play-ball,cones','low','low','low'),
  ('turnball','0014','assisted motion russian twist','d5497f8513bff2f1e81ced9d973730a411d3f0f663474a37a1029e76eff4a71b',8,'main','strength','core','strength_endurance,strength','rotate,brace','obliques,abs,core,shoulders','alternating','transverse',1,'mat,soft-play-ball','low','low','low'),
  ('highcatch','1353','medicine ball catch and overhead throw','9f471fc84359fd18db095d54bf5cedde74d22563d73a17b260023f7b7b407e2c',12,'main','skill','throw','coordination,ocr_technique','throw,catch,squat','shoulders,triceps,quadriceps,glutes,core','bilateral','sagittal',1,'soft-play-ball','low','medium','low'),
  ('floorball','1750','medicine ball supine chest throw','6da1566d00d04506ea974a8ca206cdc075e8594d92b77329f034b7db1bc03d6a',12,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'mat,soft-play-ball','low','medium','low'),
  ('curlball','0847','weighted seated bicep curl (on stability ball)','e698915dd04f330897c64b8595bb7ad0ef2eae88341a74e1ce8f43fce1a14f4e',12,'main','strength','strength','strength','pull','biceps,forearms-grip,upper-arms,core','bilateral','sagittal',1,'medicine-ball,box','low','medium','low'),
  ('rollside','1303','medicine ball chest push from 3 point stance','c3362122c1e2b4b1f2e32d3ec3a4a5e7a393ecd322950123bc5c33d110927d05',12,'main','strength','core','strength_endurance,strength','brace,push','core,obliques,shoulders,triceps','alternating','frontal',1,'soft-play-ball,mat','low','medium','low'),
  ('balltarget','0663','push-up medicine ball','b77fe5fb6ddb9770fc4cf008e6d7e02451ba9b3206d1acef678b37d55f7e057d',16,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'soft-play-ball,mat','low','medium','low'),
  ('kneesout','0984','band lying hip internal rotation','b67ce990d0ba63e89ec223c64c51a2e11c7880c373e32bde47a2d165e26aa814',10,'main','strength','strength','strength','rotate,brace','hips,glutes,core','bilateral','transverse',1,'resistance-band,mat','low','low','low'),
  ('hipkneel','3236','resistance band hip thrusts on knees (female)','e94ee0bf6adfe8e8f6e5dd2ba11d74fee70938185ce2e106502687430d23de8e',12,'main','strength','strength','strength','hinge,brace','glutes,hamstrings,core,hips','bilateral','sagittal',1,'resistance-band,mat','low','medium','low'),
  ('loopstep','1008','band step-up','5af85b2ee93932db5464b25e9488263d0c7ffeb0c8342aab6100ac78c6811b40',14,'main','strength','strength','strength','walk,balance','quadriceps,glutes,hips,calves,core','alternating','sagittal',1,'resistance-band,box','low','medium','low'),
  ('loopback','0980','band bent-over hip extension','1529a0ea4538db413751f3332c8a79659daab4c8b45ed010b91baef16aff1f89',12,'main','strength','strength','strength','hinge,balance','glutes,hamstrings,hips,core','alternating','sagittal',1,'resistance-band,wall','low','medium','low'),
  ('wallstride','0987','band one arm single leg split squat','0605d9b036bff5d68b5c3e26d63b543437ca359fd20c777b7294875999b90420',14,'main','strength','strength','strength','lunge,balance','quadriceps,glutes,hips,hamstrings,core','alternating','sagittal',1,'resistance-band,wall','low','medium','low'),
  ('bandstride','1001','band single leg split squat','790ffb2c3042e8a2b44c8fd3f3018fe90d1c41ac9d442214d09e47af8d7d09b7',16,'main','strength','strength','strength','lunge,brace','quadriceps,glutes,hamstrings,core,forearms-grip','alternating','sagittal',1,'resistance-band','low','medium','low'),
  ('heelone','0999','band single leg calf raise','8bd2b40fe12ef90e6f16c25518f2e5183a33b4a244c44156b017d62427e0e59f',16,'main','strength','strength','strength','balance,brace','calves,ankles-feet,core','alternating','sagittal',1,'resistance-band,wall','low','medium','low'),
  ('heeltwo','1369','band two legs calf raise - (band under both legs) v. 2','2b870232c48853676533930347a20fe80b0c1426c943d7b30b09ded4abebee80',14,'main','strength','strength','strength','balance,brace','calves,ankles-feet,core','bilateral','sagittal',1,'resistance-band','low','medium','low'),
  ('legband','3007','resistance band leg extension','f69e018ec63abdbba125a310df0b5b77865ef63cdc881a2facda0ad636818b53',14,'main','strength','strength','strength','push,brace','quadriceps,core,hip-flexors','alternating','sagittal',1,'resistance-band,box','low','medium','low'),
  ('lowhinge','1009','band stiff leg deadlift','d84746e96460f7722adc0318330b1733ef44755883b2d9c2f7ecb0b0bd22c82d',14,'main','strength','strength','strength','hinge,brace','hamstrings,glutes,core,lower-back','bilateral','sagittal',1,'resistance-band','low','medium','low'),
  ('loophinge','1023','band straight back stiff leg deadlift','e2aab4eb83edc5b4368bf5e7c356c05c2ee0f10653f57530bf04d5564edff3b4',12,'main','strength','strength','strength','hinge,brace','hamstrings,glutes,hips,core','bilateral','sagittal',1,'resistance-band','low','medium','low'),
  ('pausehinge','1010','fast band straight leg deadlift','ff35ddb96d9b0df392afcaa882940c78fb814788625e37a7a5152916352a9bcf',16,'main','strength','strength','strength','hinge,brace','hamstrings,glutes,lower-back,core,forearms-grip','bilateral','sagittal',1,'resistance-band','low','medium','low'),
  ('through','0991','band pull through','e1c608f199d0a0e924b6363f486ee65138e028ab985e91d679ac7842665778d6',18,'main','strength','strength','strength','hinge,brace','glutes,hamstrings,lower-back,core','bilateral','sagittal',1,'resistance-band,band-anchor','low','high','low'),
  ('squatrow','1003','band squat row','fe99b767ca298a412fed57051a8611f95173283756fbf50b2f1048007dcd8eea',14,'main','strength','strength','strength','squat,pull,brace','quadriceps,glutes,upper-back,lats,biceps,core','bilateral','sagittal',1,'resistance-band,band-anchor','low','medium','low'),
  ('pullclose','0974','band close-grip pulldown','d9d1e57efd9be24fdd63887caa7a1663dd8bd596675b87965dd67d32e5c04e4e',14,'main','strength','strength','strength','pull,brace','lats,biceps,upper-back,forearms-grip,core','bilateral','sagittal',1,'resistance-band,band-anchor','low','medium','low'),
  ('pullwide','0I5fUyn','band underhand pulldown','886271268981d488d3c9ad2267d856e77bd00fe4f0eeee635f89b34ab37aef08',16,'main','strength','strength','strength','pull,brace','lats,biceps,upper-back,forearms-grip,core','bilateral','sagittal',1,'resistance-band,band-anchor','low','medium','low'),
  ('pullseat','3117','band fixed back close grip pulldown','a6cc164efc1554560d365f76d0e0182445b78e407e3d9fa85102eb142720d0f1',14,'main','strength','strength','strength','pull','lats,biceps,upper-back,forearms-grip','bilateral','sagittal',1,'resistance-band,band-anchor,box','low','medium','low'),
  ('pulldown','0983','band kneeling one arm pulldown','d4a495878317a81d3236cdb06623925bfc2ba2abd8df0dd49e61d522993a0aae',16,'main','strength','strength','strength','pull,brace','lats,biceps,upper-back,obliques,forearms-grip','unilateral','sagittal',1,'resistance-band,band-anchor,mat','low','medium','low'),
  ('rowone','0988','band one arm standing low row - lateral variation','6e29b16f0b17485fed537f3c499b0bd54d38c4b0815dd427b408e0732c8d6ddd',14,'main','strength','strength','strength','pull,brace','upper-back,lats,biceps,obliques,forearms-grip','unilateral','sagittal',1,'resistance-band,band-anchor','low','medium','low'),
  ('rowturn','0990','band one arm twisting seated row','670d33678f760d2777795b24edacd5d08fd25e5c3163c001a34a13af81449152',16,'main','strength','strength','strength','pull,rotate','upper-back,lats,biceps,obliques,forearms-grip','unilateral','transverse',1,'resistance-band,band-anchor,box','low','medium','low'),
  ('rowfloor','3144','resistance band seated straight back row','5cd37a86813f2e3312ddb5524eca98e3d217ebd38803cae63b988de20121b685',12,'main','strength','strength','strength','pull,brace','upper-back,lats,biceps,forearms-grip,core','bilateral','sagittal',1,'resistance-band,band-anchor,mat','low','medium','low'),
  ('rowhigh','1022','band standing rear delt row','1038220e227891d967e354f774495e385d2bce28ab52d8947c8fcea9c94cbc58',16,'main','strength','strength','strength','pull,hinge','shoulders,upper-back,biceps,core,forearms-grip','bilateral','sagittal',1,'resistance-band','low','medium','low'),
  ('curlone','0976','band concentration curl','59691ba2c332f0b3e3adfcdd7e0b95476b8a9ac122c3c2467e76a8f6a0b86ce5',14,'main','strength','strength','strength','pull','biceps,upper-arms,forearms-grip','unilateral','sagittal',1,'resistance-band,box','low','medium','low'),
  ('curlpair','3123','resistance band seated biceps curl','1a0edb67646f2b8bab2c55ebe4c800b56bc0e42bb70838fa7bec4f2429fb3e17',12,'main','strength','strength','strength','pull','biceps,upper-arms,forearms-grip','bilateral','sagittal',1,'resistance-band,box','low','medium','low'),
  ('curlhigh','0986','band one arm overhead biceps curl','3f18afc8f1bf836b6f67569ac2e9b802e467c611e9ff199a15e8188438de3c2e',16,'main','strength','strength','strength','pull,brace','biceps,upper-arms,forearms-grip,shoulders','unilateral','frontal',1,'resistance-band,band-anchor','low','medium','low'),
  ('openarm','0998','band side triceps extension','9a42f3c6f2a9394e523a2e614449ad613fb68ff9646239d24e83cbd308c527e6',14,'main','strength','strength','strength','push','triceps,shoulders,forearms-grip','bilateral','frontal',1,'resistance-band','low','medium','low'),
  ('yreach','1017','band y-raise','f2c9d22c1706170414e2cf914e66cd6a42ee74409bb8ebb3c377e07d53808a68',14,'main','strength','strength','strength','push,brace','shoulders,upper-back,core','bilateral','frontal',1,'resistance-band','low','medium','low'),
  ('pressfloor','1254','band bench press','1d4fe553397c40d62a60a951222c9fa8fbd0bbae3cd825b5a81f301f0eb9b28c',16,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'resistance-band,mat','low','medium','low'),
  ('pressloop','0975','band close-grip push-up','5a9918f8a6888a7ab983ad489411badb46262b5f5154e223b9cda84c6bd2233c',16,'main','strength','strength','strength','push,brace','triceps,chest,shoulders,core','bilateral','sagittal',1,'resistance-band,mat','low','medium','low'),
  ('presspivot','0989','band one arm twisting chest press','69399657921e533acaca2f2bb1237e65790a5db8c6eb6dda99a7227e36202804',16,'main','strength','strength','strength','push,rotate','chest,shoulders,triceps,obliques,core','unilateral','transverse',1,'resistance-band,band-anchor','low','medium','low'),
  ('pressturn','1012','band twisting overhead press','05658a3e95f6293b5066657d6eb987106a8a5cc5e69d844930fb6a53e7422f9b',18,'main','strength','strength','strength','push,rotate','shoulders,triceps,obliques,core,upper-back','alternating','multiplanar',1,'resistance-band','low','high','low'),
  ('sitrotate','1011','band seated twist pure','ce200888fbc21e2b47b47a78a952dfeea5e958b3775c57569ba1021a7cc30707',12,'main','strength','core','strength_endurance,strength','rotate,brace','obliques,core,shoulders','alternating','transverse',1,'resistance-band,mat','low','medium','low'),
  ('kneeangle','0985','band kneeling twisting crunch','e63429ff68bea526ddf032c0dc829c66d3fba46506d5a88b60b64e0494ebbb39',16,'main','strength','core','strength_endurance,strength','rotate,brace','obliques,abs,core,shoulders','alternating','multiplanar',1,'resistance-band,band-anchor,mat','low','medium','low'),
  ('standangle','1005','band standing twisting crunch','ac38819f547f0e0057469f242c61ba48b9f0ad94b17feb5eddbd39cb103149eb',14,'main','strength','core','strength_endurance,strength','rotate,balance','obliques,abs,core,hip-flexors','alternating','multiplanar',1,'resistance-band','low','medium','low'),
  ('vone','0969','band alternating v-up','507d752b78fab047af49aa3cb2be19d734a11002ce546d2dd67002e4e3bb18d5',14,'main','strength','core','strength_endurance,strength','brace','abs,hip-flexors,core,shoulders','alternating','sagittal',1,'resistance-band,mat','low','medium','low'),
  ('vboth','0981','band jack knife sit-up','101772546e1f417fa3b6de351be70a5d2410293b61de51f06cd84991ba3d2735',16,'main','strength','core','strength_endurance,strength','brace','abs,hip-flexors,core,shoulders','bilateral','sagittal',1,'resistance-band,mat','low','medium','low'),
  ('liftband','1002','band lying straight leg raise','016862af2e4879adf8859768c3ae28d2dc59fccdba1ad1949d8be3bbef8072b7',14,'main','strength','core','strength_endurance,strength','brace','hip-flexors,abs,core,quadriceps,hips','alternating','sagittal',1,'resistance-band,mat','low','medium','low'),
  ('bandcurl','0992','rough band push sit-up','511d2384ed75f7be503ba74dcf6d19b3cc9ba560e09cd883731032963754b9ab',14,'main','strength','core','strength_endurance,strength','brace,push','abs,core,shoulders','bilateral','sagittal',1,'resistance-band,mat','low','medium','low'),
  ('rollprep','0971','band assisted wheel rollerout','817f0c454ffd362466b7504ed03ec69a312f04a22450f453e6ae3b2f18296812',18,'main','strength','core','strength_endurance,strength','brace,push','core,abs,lats,shoulders,triceps','bilateral','sagittal',1,'mat,wall,external-wheel-roller','low','high','low')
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
  ('reachball','de','Schaumstoffball vorstrecken und zurückholen','Den Ball mit beiden Händen ruhig führen','Mit hüftbreitem Stand einen leichten Schaumstoffball mit beiden Händen vor der Brust halten.','Den Ball langsam nach vorn schieben, bis beide Arme fast gestreckt sind.','Kurz halten und den Ball wieder vor die Brust holen.','Die Schultern tief lassen','Den Ball die ganze Zeit mit beiden Händen halten','Die Arme nur wenig strecken','Den Ball auf ein Zeichen zurückholen'),
  ('reachball','en','Two-handed foam ball reach and return','Guide a ball steadily with both hands','Stand hip-width apart holding a light foam ball at the chest in both hands.','Move the ball forward slowly until both arms are nearly straight.','Pause and bring the ball back to the chest.','Keep shoulders low','Keep both hands on the ball throughout','Reach only a short way','Bring the ball back on a signal'),
  ('rollwalk','de','Ball durch ein Tor rollen und nachgehen','Schritt, Abgabe und Anhalten koordinieren','In einer freien ebenen Bahn einen leichten Schaumstoffball vor dem Bauch halten, zwei Hütchen markieren ein nahes Tor.','Mit einem kurzen Schritt beide Knie beugen und den Ball beidhändig am Boden durch das Tor rollen.','Warten, bis der Ball liegt, dann hingehen und ihn mit gebeugten Knien aufnehmen.','Die Hände zum Tor führen','Nur in der eigenen freien Bahn rollen und dem Ball erst nach dem Stopp nachgehen','Das Tor verbreitern','Den Schritt mit dem anderen Fuß beginnen'),
  ('rollwalk','en','Roll a ball through a gate and walk to collect it','Coordinate stepping, release and stopping','Stand in a clear level lane holding a light foam ball at the waist with two cones marking a nearby gate.','Take a short step, bend both knees and roll the ball along the ground through the gate with both hands.','Wait for the ball to stop, walk over and bend the knees to collect it.','Point the hands towards the gate','Use an empty lane and walk only once the ball stops','Widen the gate','Lead with the opposite foot'),
  ('turnball','de','Sitzdrehung mit weichem Ball und festen Füßen','Die Drehung im Sitz kontrollieren','Auf einer Matte aufrecht sitzen, beide Füße aufstellen und einen leichten Schaumstoffball vor der Brust halten.','Die Brust ein kleines Stück nach rechts drehen, der Ball bewegt sich mit.','Zur Mitte zurückkehren und nach einer Pause links üben.','Das Becken ruhig halten','Beide Füße am Boden lassen und den Ball nah am Körper führen','Nur die Hände etwas zur Seite bewegen','In der Mitte auf ein Zeichen warten'),
  ('turnball','en','Seated foam ball turn with feet down','Control rotation in sitting','Sit upright on a mat, plant both feet and hold a light foam ball close to the chest.','Turn the chest a short way to the right with the ball moving with it.','Return to centre and pause before turning left.','Keep the pelvis still','Keep both feet down and the ball close to the body','Move just the hands a little sideways','Wait at centre for a signal'),
  ('highcatch','de','Kleine Kniebeuge mit niedrigem Eigenwurf','Abdruck und weiches Fangen verbinden','In einem freien Wurfbereich einen leichten Schaumstoffball beidhändig vor dem Bauch halten und die Knie wenig beugen.','Die Beine strecken und den Ball dicht vor dem Körper nur bis Brusthöhe hochwerfen.','Den Ball mit beiden Händen weich fangen und die Knie wieder etwas beugen.','Den Ball mit Blick und Händen begleiten','Nur einen weichen Ball verwenden und unter Gesichtshöhe bleiben','Den Ball ohne Loslassen anheben','Nach dem Fangen kurz ruhig stehen'),
  ('highcatch','en','Shallow squat with a low self-toss','Coordinate leg drive with a soft catch','Stand in a clear throwing space holding a light foam ball with both hands at waist height and bend the knees slightly.','Straighten the legs and toss the ball close in front of the body only to chest height.','Catch softly with both hands and bend the knees a little again.','Follow the ball with eyes and hands','Use a soft ball only and stay below face height','Lift without letting go','Stand still briefly after the catch'),
  ('floorball','de','Schaumstoffball in Rückenlage hochdrücken','Den Druck über der Brust ohne Abwurf kontrollieren','Auf einer Matte in Rückenlage beide Füße aufstellen und einen leichten Schaumstoffball mit beiden Händen vor der Brust halten.','Die Arme nach oben strecken und den Ball senkrecht über dem Brustbein halten.','Beide Ellenbogen ruhig beugen und den Ball zur Brust zurückführen.','Die Unterarme parallel führen','Nie loslassen und den Ball vom Gesicht fernhalten','Nur einen kurzen Weg drücken','Die Rückkehr verlangsamen'),
  ('floorball','en','Supine foam ball chest press','Control a press above the chest without release','Lie on a mat with feet planted and hold a light foam ball against the chest in both hands.','Straighten the arms upward with the ball directly above the breastbone.','Bend both elbows smoothly to return the ball to the chest.','Keep forearms parallel','Never release the ball and keep it clear of the face','Press a shorter distance','Slow down the return'),
  ('curlball','de','Beidarmiger Medizinballcurl im festen Sitz','Die Ellenbogen gemeinsam gegen leichte Last beugen','Auf einer festen Box die Füße flach aufstellen und einen kleinen leichten Medizinball mit beiden Handflächen von unten vor den Oberschenkeln halten.','Beide Ellenbogen eng am Körper beugen und den Ball bis zur Brust heben.','Den Ball langsam bis zu den Oberschenkeln zurückführen und sicher ablegen.','Die Oberarme neben dem Körper lassen','Nur bei sicherem beidarmigem Griff und stabiler Sitzfläche üben','Einen weichen Schaumstoffball nehmen','Das Absenken verlangsamen'),
  ('curlball','en','Two-handed seated medicine ball curl','Flex both elbows against a light load','Sit on a solid box with feet flat and cradle a small light medicine ball from below in front of the thighs.','Keep elbows close and bend both arms to lift the ball to chest height.','Lower slowly to the thighs and set the ball down securely.','Keep upper arms beside the trunk','Require a secure two-handed grip and a solid seat','Use a soft foam ball','Slow the lowering phase'),
  ('rollside','de','Ballrollen im Dreipunktstütz auf den Knien','Die Hüfte bei einem Handwechsel ruhig halten','Auf der Matte im Vierfüßlerstand einen leichten Schaumstoffball neben die rechte Hand legen.','Beide Knie und die linke Hand fest aufsetzen und den Ball rechts ohne Körpergewicht eine Handbreit vorrollen.','Den Ball zurückrollen, die Hand wieder aufsetzen und die Seite wechseln.','Den Rücken ruhig halten','Kein Körpergewicht auf den Ball stützen','Den Ball im Fersensitz rollen','Vor dem Zurückrollen kurz halten'),
  ('rollside','en','Ball roll from three-point kneeling support','Steady the hips as one hand moves','Start on all fours on a mat with a light foam ball beside the right hand.','Keep both knees and left hand planted and roll the ball forward one hand width with the right hand without loading it.','Roll back, plant the hand and change sides.','Keep the back still','Never support body weight on the ball','Roll while sitting on the heels','Pause before rolling back'),
  ('balltarget','de','Knie-Liegestütz mit Ball als Tiefenmarke','Die Beugetiefe mit fester Handauflage dosieren','Auf einer griffigen Matte im Kniestütz die Hände neben einen kleinen weichen Schaumstoffball unter dem Brustbein setzen.','Die Brust langsam bis knapp über den Ball senken, die Ellenbogen bleiben körpernah.','Mit beiden Händen von der Matte hochdrücken und die Knie liegen lassen.','Den Kopf in der Körperlinie halten','Beide Hände bleiben auf der Matte und bei wegrollendem Ball sofort stoppen','Weniger tief beugen','Vor dem Hochdrücken kurz halten'),
  ('balltarget','en','Kneeling push-up with a ball depth marker','Control depth with hands on a stable surface','Start in kneeling plank on a grippy mat with hands beside a small soft foam ball below the breastbone.','Lower the chest slowly to just above the ball with elbows near the ribs.','Press up from the mat with both hands and knees still grounded.','Keep the head in line','Keep both hands on the mat and stop if the ball rolls away','Use a shallower bend','Pause before pressing up'),
  ('kneesout','de','Knie in Rückenlage gegen ein Miniband öffnen','Die Hüfte bei ruhigem Becken nach außen führen','Auf einer Matte in Rückenlage die Füße hüftbreit aufstellen und ein geprüftes leichtes Miniband oberhalb der Knie anlegen.','Beide Knie mit ruhigen Füßen ein kleines Stück nach außen führen.','Langsam zurückkehren und das entspannte Band im Sitz abnehmen.','Das Becken gleichmäßig aufliegen lassen','Das Band bleibt über den Knien und die Fußsohlen bleiben am Boden','Ohne Band üben','Die offene Position kurz halten'),
  ('kneesout','en','Supine knee opening with a mini band','Open the hips while keeping the pelvis still','Lie on a mat with feet hip-width apart on the ground and a checked light mini band above the knees.','Guide both knees slightly apart while keeping the feet still.','Return slowly and remove the slack band while seated.','Keep the pelvis evenly grounded','Keep the band above the knees and both soles on the ground','Practise without the band','Pause briefly with knees open'),
  ('hipkneel','de','Hüftstreckung im hohen Kniestand mit Miniband','Aus der Hüfte bis zum aufrechten Kniestand strecken','Auf einer Matte mit hüftbreiten Knien knien, ein geprüftes Miniband über den Knien anlegen und die Hüfte etwas zu den Fersen führen.','Die Hüften nach vorn führen, bis die Oberschenkel aufrecht stehen, und die Knie parallel halten.','Die Hüfte langsam wieder Richtung Fersen bewegen und das Band entspannt abnehmen.','Die Rippen über der Hüfte halten','Beide Knie bleiben auf der Matte und der Rücken bleibt lang','Ohne Band aufrichten','Im hohen Kniestand kurz halten'),
  ('hipkneel','en','Tall kneeling hip extension with a mini band','Extend the hips to upright kneeling','Kneel hip-width on a mat with a checked mini band above both knees and hips eased towards the heels.','Bring hips forward until the thighs are upright while keeping knees parallel.','Ease hips back towards heels and remove the relaxed band.','Keep the ribs over the hips','Keep both knees on the mat and the spine long','Rise without the band','Pause in tall kneeling'),
  ('loopstep','de','Niedriger Aufstieg mit Miniband über den Knien','Die Beinachse beim Aufsteigen stabilisieren','Mit geprüftem leichtem Miniband oberhalb beider Knie den rechten Fuß ganz auf eine niedrige feste Box stellen.','Über den rechten Fuß aufstehen und den linken Fuß kontrolliert danebenstellen.','Links zuerst zurücksteigen, rechts folgen und die Seite wechseln.','Das vordere Knie in Richtung der Zehen führen','Erst sicher ohne Band aufsteigen und nie von der Box springen','Ohne Band aufsteigen','Den Abstieg verlangsamen'),
  ('loopstep','en','Low step-up with a mini band above the knees','Stabilise knee alignment on a step','With a checked light mini band above both knees plant the whole right foot on a fixed low box.','Rise through the right foot and place the left foot beside it with control.','Step back down left first then right and change sides.','Track the leading knee towards the toes','Master unbanded steps first and never jump off the box','Step up without the band','Slow the step down'),
  ('loopback','de','Hüftstreckung am Wandstütz mit Miniband','Ein Bein bei stabilem Becken nach hinten führen','Mit einem geprüften leichten Miniband oberhalb der Knie beide Hände gegen die Wand legen und leicht vorlehnen.','Das rechte Bein ein kleines Stück nach hinten führen und das linke Knie locker lassen.','Rechts neben links aufsetzen und die Seite wechseln.','Das Becken nach vorn ausrichten','Nur mit sicherem Wandstütz und ohne Hohlkreuz üben','Mit der Fußspitze nach hinten tippen','Das Bein kurz hinten halten'),
  ('loopback','en','Wall-supported mini band hip extension','Move one leg back with the pelvis steady','Wear a checked light mini band above the knees, place both hands on the wall and lean slightly forward.','Reach the right leg back a short way with the left knee soft.','Place the right foot beside the left and change sides.','Keep hips facing forward','Maintain steady wall support without arching the back','Tap toes back','Pause briefly at the back'),
  ('wallstride','de','Kniebeuge im Schrittstand mit Miniband und Handstütz','Das vordere Knie gegen den Bandzug führen','Mit geprüftem leichtem Miniband oberhalb der Knie seitlich an eine Wand stellen, eine Hand anlegen und rechts einen kurzen Schritt vorgehen.','Beide Knie wenig beugen und die rechte Fußsohle ganz am Boden lassen.','Mit beiden Beinen hochdrücken und die Seite erst im sicheren Stand wechseln.','Das vordere Knie nicht nach innen fallen lassen','Nur nach sicherem Schrittstand ohne Band und mit durchgehendem Handkontakt üben','Das Band weglassen','Den unteren Punkt kurz halten'),
  ('wallstride','en','Wall-supported mini band split squat','Guide the front knee against the band pull','With a checked light mini band above the knees stand beside a wall, touch it with one hand and step the right foot slightly forward.','Bend both knees a little with the whole right foot grounded.','Push up through both legs and change sides only once steady.','Keep the front knee from drifting inward','Master unbanded split stance first and maintain wall contact','Leave the band off','Pause briefly at the bottom'),
  ('bandstride','de','Kniebeuge im Schrittstand mit Band unter dem vorderen Fuß','Die Beine beim Aufrichten gegen leichten Zug strecken','Im kurzen Schrittstand ein geprüftes langes Band unter dem ganzen rechten Mittelfuß sichern und je ein Ende seitlich festhalten.','Beide Knie etwas beugen, die rechte Sohle bleibt am Boden und die Hände bleiben an den Hüften.','Beide Beine langsam strecken und das Band vor dem Seitenwechsel vollständig entspannen.','Die Schultern auf gleicher Höhe lassen','Bei rutschendem Band sofort stoppen und den Fuß erst nach Entlastung bewegen','Ohne Band üben','Das Absenken verlangsamen'),
  ('bandstride','en','Split squat with band beneath the front foot','Extend both legs against light resistance','Take a short split stance, secure a checked long band beneath the right midfoot and grip one end at each side.','Bend both knees slightly with right sole planted and hands by hips.','Slowly straighten both legs and release all tension before switching sides.','Keep shoulders level','Stop for slipping and move the foot only after releasing tension','Practise without the band','Slow the descent'),
  ('heelone','de','Einseitiges Fersenheben mit Miniband und Wandhilfe','Den Fußdruck beim Fersenheben auf einem Bein halten','Mit geprüftem Miniband oberhalb der Knie an der Wand abstützen, auf das linke Bein verlagern und den rechten Fuß wenig seitlich abheben.','Die linke Ferse langsam heben und das rechte Bein ruhig halten.','Die Ferse absenken, beide Füße aufstellen und die Seite wechseln.','Den Druck über den ganzen Vorfuß verteilen','Erst nach sicherem Fersenheben ohne Band und mit beiden Händen an der Wand üben','Beide Füße aufstellen','Den Rückweg verlangsamen'),
  ('heelone','en','Single heel raise with mini band and wall support','Maintain even forefoot pressure on one leg','With a checked mini band above the knees brace both hands on the wall, shift left and lift the right foot a little sideways.','Raise the left heel slowly while keeping the right leg still.','Lower the heel, plant both feet and change sides.','Share pressure across the forefoot','Master heel raises without a band first and keep both hands on the wall','Plant both feet','Slow the descent'),
  ('heeltwo','de','Beidbeiniges Fersenheben mit Miniband über den Knien','Die Knie beim Hochdrücken auf die Vorfüße parallel halten','Hüftbreit stehen und ein geprüftes leichtes Miniband oberhalb der Knie leicht spannen.','Beide Fersen gleichmäßig anheben, die Knie zeigen weiter nach vorn.','Die Fersen langsam aufstellen und das Band entspannt abnehmen.','Beide großen Zehen am Boden lassen','Nur bei sicherem Stand und ohne Band unter den Fußsohlen üben','Ohne Band an einer Wand abstützen','Oben kurz ruhig stehen'),
  ('heeltwo','en','Double heel raise with a mini band above the knees','Keep knees parallel when rising onto the forefeet','Stand hip-width apart with a checked light mini band gently stretched above the knees.','Lift both heels evenly with knees still pointing forward.','Lower the heels slowly and remove the slack band.','Keep both big toes grounded','Require steady balance and keep the band away from the soles','Use wall support without the band','Pause briefly at the top'),
  ('legband','de','Kniestreckung im Sitz mit Miniband um die Unterschenkel','Den vorderen Oberschenkel beim Strecken einsetzen','Auf einer festen Box sitzen und ein geprüftes leichtes Miniband knapp oberhalb der Sprunggelenke anlegen, beide Füße aufstellen.','Den linken Fuß fest stehen lassen und das rechte Knie ein Stück gegen den Bandzug strecken.','Den rechten Fuß kontrolliert zurückstellen und das Bein wechseln.','Die Oberschenkel auf der Box liegen lassen','Das Band bleibt oberhalb der Knöchel und das Knie bleibt weich','Ohne Band strecken','Langsamer zurückführen'),
  ('legband','en','Seated knee extension with a mini band around the lower legs','Use the front thigh to extend the knee','Sit on a solid box with a checked light mini band just above both ankles and both feet planted.','Keep the left foot firmly down and partially straighten the right knee against the band.','Return the right foot to the ground with control and switch legs.','Rest both thighs on the box','Keep the loop above the ankles and the knee soft','Extend without the band','Slow the return'),
  ('lowhinge','de','Hüftbeuge mit tiefem Miniband um die Unterschenkel','Die Beinachse bei der Hüftbeuge halten','Mit einem geprüften leichten Miniband oberhalb der Sprunggelenke hüftbreit stehen und die Hände an die Hüften legen.','Bei weichen Knien die Hüfte nach hinten führen und den Oberkörper mit langem Rücken leicht vornehmen.','Die Hüfte langsam strecken und das Band im sicheren Stand entspannen.','Die Füße parallel halten','Die Füße bleiben stehen und das Band berührt die Schuhe nicht','Ohne Band beugen','Die Vorneigung kurz halten'),
  ('lowhinge','en','Hip hinge with a low mini band around the shins','Stabilise leg alignment in a hip hinge','Stand hip-width with a checked light mini band above the ankles and hands on hips.','With soft knees send hips back and tip the torso slightly forward with a long spine.','Extend hips slowly and relax the band once steady.','Keep feet parallel','Keep both feet planted and the loop clear of shoes','Hinge without the band','Pause in the hinge'),
  ('loophinge','de','Hüftbeuge mit Miniband über den Knien','Den Kniedruck beim Zurückschieben der Hüfte kontrollieren','Ein geprüftes Miniband oberhalb der Knie anlegen, hüftbreit stehen und die Hände an die Oberschenkel legen.','Die Hüfte zurückschieben und beide Hände über die Oberschenkel bis kurz vor die Knie führen.','Mit ruhigem Rücken die Hüfte strecken und wieder aufrecht stehen.','Die Knie in Richtung der Zehen führen','Das Band bleibt über den Knien und die Füße bleiben flach aufgesetzt','Ohne Band üben','Die Abwärtsbewegung verlangsamen'),
  ('loophinge','en','Hip hinge with a mini band above the knees','Control knee pressure while sending the hips back','Wear a checked mini band above the knees, stand hip-width apart and rest hands on the thighs.','Send hips back and slide both hands down the thighs to just above the knees.','Keep the spine steady and extend the hips to stand tall.','Track knees towards the toes','Keep the loop above the knees and both feet flat','Practise without the band','Slow the downward movement'),
  ('pausehinge','de','Bandkreuzheben mit kurzem Halt an den Knien','Die Hüftbeuge unter leichtem Bandzug bremsen','Ein geprüftes langes Band mittig unter beiden Mittelfüßen sichern und die Enden vor den Oberschenkeln greifen.','Die Hüfte nach hinten führen und die Hände bei weichen Knien knapp oberhalb der Knie kurz halten.','Aus der Hüfte aufrichten und das Band vor dem Aussteigen entspannen.','Die Arme lang lassen','Erst nach sicherer Hüftbeuge ohne Band üben und die Spannung nie ruckartig lösen','Die Vorneigung verkleinern','Den Halt etwas verlängern'),
  ('pausehinge','en','Band deadlift with a pause near the knees','Brake a hinge under light band resistance','Secure a checked long band under both midfeet and hold the ends in front of the thighs.','Send hips back with soft knees and pause with hands just above the knees.','Extend the hips to stand and relax the band before stepping off it.','Keep arms long','Master unbanded hinges first and never release tension abruptly','Use a smaller hinge','Extend the pause slightly'),
  ('through','de','Hüftstreckung mit tiefem Bandzug zwischen den Beinen','Die Hüfte gegen Zug von hinten strecken','Mit dem Rücken zum geprüften tiefen Anker über dem leichten Band stehen und beide Enden zwischen den Beinen greifen.','Die Knie leicht beugen und die Hüfte nach hinten führen, die Arme folgen mit langem Rücken.','Die Hüfte strecken, den Zug langsam entlasten und erst dann loslassen.','Den Kopf in der Körperlinie halten','Nur mit geprüftem Band und belastbarem Anker außerhalb von Laufwegen üben','Die Hüftbeuge ohne Band üben','Den Rückweg verlangsamen'),
  ('through','en','Low anchored band pull-through','Extend the hips against a pull from behind','Stand astride a light band facing away from a checked low anchor and grip both ends between the legs.','Bend knees slightly and move hips back, letting the arms follow with the spine long.','Extend the hips, ease off tension slowly and only then let go.','Keep head in line','Use an inspected band and rated anchor away from traffic','Hinge without the band','Slow the return'),
  ('squatrow','de','Kleine Kniebeuge mit anschließendem Bandrudern','Beinbeugung und Zug nacheinander koordinieren','Zu einem geprüften Anker auf Hüfthöhe schauen, die Enden des leichten Bandes fassen und hüftbreit stehen.','Eine kleine Kniebeuge einnehmen und dann beide Ellenbogen an den Rippen vorbeiziehen.','Erst die Arme kontrolliert strecken, dann aufstehen und das Band entspannen.','Die Brust angehoben lassen','Erst nach sicherer Kniebeuge und mit festem Anker und geprüftem Band üben','Das Rudern im Stand ausführen','Vor dem Zug kurz innehalten'),
  ('squatrow','en','Shallow squat followed by a band row','Coordinate a knee bend followed by a pull','Face a checked hip-height anchor, hold the ends of the light band and stand hip-width apart.','Settle into a shallow squat and then pull both elbows past the ribs.','Extend arms under control first, then stand and slacken the band.','Keep the chest lifted','Master the squat and use a fixed anchor and inspected band','Row while standing','Pause briefly before the row'),
  ('pullclose','de','Bandzug von oben im engen Untergriff','Die Ellenbogen dicht am Körper nach unten führen','Im Schrittstand zu einem geprüften hohen Bandanker schauen und beide Bandenden schulterbreit mit den Handflächen nach oben fassen.','Die Ellenbogen seitlich zu den Rippen ziehen und die Hände vor der Brust halten.','Die Arme langsam schräg nach vorn oben führen und vor dem Loslassen zum Anker treten.','Den Brustkorb ruhig halten','Nur ein geprüftes leichtes Band verwenden und die Zugbahn vor dem Gesicht freihalten','Den Zugweg verkürzen','Unten kurz halten'),
  ('pullclose','en','Standing close underhand band pulldown','Pull the elbows down close to the torso','Face a checked high anchor in a staggered stance and take both band ends shoulder-width apart with palms up.','Draw the elbows down to the ribs with hands in front of the chest.','Guide the arms forward and up slowly and step towards the anchor before letting go.','Keep the rib cage steady','Use a checked light band and keep its path clear of the face','Shorten the pull','Pause at the bottom'),
  ('pullwide','de','Bandzug von oben im breiteren Untergriff','Den Rücken beim Zug mit etwas weiterem Griff stabilisieren','Mit leicht versetzten Füßen vor einem geprüften hohen Bandanker stehen und beide Enden etwas weiter als schulterbreit im Untergriff fassen.','Die Ellenbogen nach unten ziehen und die Hände außen vor der Brust stoppen.','Beide Arme langsam schräg nach vorn oben führen und die Spannung vor dem Lösen abbauen.','Die Handgelenke gerade halten','Nur mit geprüftem Band und schmerzfreiem Griff ziehen und das Gesicht aus der Zugbahn halten','Den Griff etwas verengen','Den Rückweg verlangsamen'),
  ('pullwide','en','Wider underhand band pulldown','Stabilise the back during a wider pull','Stand with feet staggered facing a checked high anchor and grip the ends slightly wider than shoulder-width with palms up.','Pull the elbows down and stop the hands just outside the chest.','Slowly guide both arms forward and up and remove tension before releasing.','Keep wrists straight','Use a checked band and comfortable grip with the face clear of the line of pull','Narrow the grip a little','Slow the return'),
  ('pullseat','de','Enger Bandzug von oben im aufrechten Sitz','Den Rücken beim Zug im Sitz ruhig halten','Auf einer festen Box vor einem geprüften hohen Anker sitzen, beide Füße aufstellen und die Bandenden eng mit einander zugewandten Handflächen greifen.','Beide Ellenbogen zu den Flanken führen und mit den Händen vor dem Brustbein stoppen.','Die Arme langsam nach vorn oben strecken und das Band vor dem Loslassen entspannen.','Die Füße am Boden lassen','Das leichte Band prüfen und die Zugbahn mit Abstand vor dem Gesicht halten','Mit weniger Vorspannung beginnen','Die Endposition kurz halten'),
  ('pullseat','en','Upright seated close neutral band pulldown','Keep the torso steady while pulling from above','Sit on a solid box facing a checked high anchor with both feet planted and a narrow palms-in grip on the band ends.','Draw both elbows to the sides and stop the hands in front of the sternum.','Extend the arms forward and up slowly and slacken the band before releasing.','Keep both feet down','Inspect the light band and keep its path well in front of the face','Start with less tension','Hold the bottom position briefly'),
  ('pulldown','de','Einarmiger Bandzug von oben im Kniestand','Beim einseitigen Zug aufrecht bleiben','Auf einer Matte vor einem geprüften hohen Anker knien und das leichte Band mit der rechten Hand vor der rechten Schulter greifen.','Den rechten Ellenbogen zur rechten Flanke ziehen und den Rumpf aufrecht halten.','Die Hand langsam nach vorn oben zurückführen und erst ohne Zug die Seite wechseln.','Das Becken waagerecht halten','Das Band prüfen und seitlich am Gesicht vorbeiführen, bei unsicherem Kniestand abbrechen','Den Zugweg verkürzen','Die untere Position kurz halten'),
  ('pulldown','en','Single-arm kneeling band pulldown','Stay upright against a one-sided pull','Kneel on a mat facing a checked high anchor and grip the light band in the right hand ahead of the right shoulder.','Draw the right elbow towards the right side of the waist while staying tall.','Slowly return the hand forward and up and release tension before changing sides.','Keep the pelvis level','Inspect the band, keep it clear of the face and stop if kneeling is unstable','Shorten the pull','Briefly hold at the bottom'),
  ('rowone','de','Einarmiges Bandrudern im Stand zur Hüfte','Beim Rudern eine Rumpfdrehung verhindern','Im Schrittstand vor einem geprüften Anker auf Hüfthöhe das leichte Band rechts mit dem Daumen nach oben greifen.','Den rechten Ellenbogen nah am Körper zurückziehen und die Hand neben die Hüfte führen.','Den Arm langsam strecken und nach Entlastung des Bandes die Seite wechseln.','Beide Schultern zeigen nach vorn','Das Band prüfen und abbrechen, wenn der Zug den Stand verschiebt','Näher an den Anker treten','An der Hüfte kurz halten'),
  ('rowone','en','Standing single-arm band row to the hip','Resist torso rotation during a row','Face a checked hip-height anchor in a staggered stance and hold the light band in the right hand with thumb up.','Draw the right elbow back close to the body and bring the hand beside the hip.','Slowly extend the arm and change sides after removing tension.','Keep both shoulders square','Check the band and stop if the pull shifts the stance','Step closer to the anchor','Pause at the hip'),
  ('rowturn','de','Einarmiges Bandrudern mit kleiner Drehung im Sitz','Armzug und Brustkorbdrehung verbinden','Auf einer festen Box vor einem geprüften Anker auf Bauchhöhe sitzen, Füße aufstellen und das Band rechts greifen.','Die Hand an die rechten Rippen ziehen und den Brustkorb leicht nach rechts drehen.','Kontrolliert zur Mitte zurückkehren, den Arm strecken und erst ohne Zug wechseln.','Die Sitzbeine gleichmäßig belasten','Erst nach sicherem Rudern mit geprüftem leichtem Band üben und die Drehung klein halten','Gerade rudern','Den Rückweg verlangsamen'),
  ('rowturn','en','Seated single-arm band row with a small turn','Coordinate a row with upper trunk rotation','Sit on a firm box facing a checked anchor at belly height with feet planted and the band in the right hand.','Pull the hand towards the right ribs and turn the chest slightly to the right.','Return to centre under control, extend the arm and switch sides once the band is slack.','Stay evenly seated','Master a straight row first and use a checked light band with a small turn','Row without turning','Slow the return'),
  ('rowfloor','de','Bandrudern im Langsitz am tiefen Anker','Im Sitz mit langem Rücken ziehen','Auf einer Matte mit leicht gebeugten Knien vor einem geprüften tiefen Anker sitzen und beide Bandenden greifen.','Die Ellenbogen eng nach hinten ziehen und die Hände zum Bauch führen.','Die Arme kontrolliert strecken und das Band vor dem Lösen entspannen.','Den Scheitel nach oben schieben','Das Band prüfen und am festen Anker statt an den Schuhen befestigen','Die Knie etwas mehr beugen','Die Hände kurz am Bauch halten'),
  ('rowfloor','en','Long sitting band row from a low anchor','Row with a tall spine in sitting','Sit on a mat facing a checked low anchor with knees slightly bent and grip both band ends.','Draw the elbows close past the sides and bring the hands towards the belly.','Extend the arms under control and slacken the band before releasing.','Reach tall through the crown of the head','Inspect the band and secure it to the fixed anchor instead of the shoes','Bend the knees a little more','Hold briefly at the belly'),
  ('rowhigh','de','Vorgebeugtes Bandrudern mit breiten Ellenbogen','Die hinteren Schultern beim Rudern einsetzen','Ein geprüftes langes Band unter beiden Mittelfüßen sichern, die Enden greifen und den Oberkörper aus der Hüfte neigen.','Die Ellenbogen nach außen und oben bis knapp unter Schulterhöhe führen.','Die Hände langsam absenken und das Band vor dem Aufrichten entlasten.','Den Nacken lang halten','Nur nach stabiler Hüftbeuge üben und bei rutschendem Band stoppen','Die Ellenbogen weniger anheben','Den Zug kurz halten'),
  ('rowhigh','en','Bent-over wide-elbow band row','Use the rear shoulders to row','Secure a checked long band beneath both midfeet, hold the ends and hinge at the hips.','Lift both elbows out and up to just below shoulder height.','Lower the hands slowly and slacken the band before standing up.','Keep the neck long','Master the hinge first and stop if the band slips','Lift the elbows less','Pause briefly at the top'),
  ('curlone','de','Einarmiger Bandcurl mit abgestütztem Oberarm','Den Ellenbogen mit ruhigem Oberarm beugen','Auf einer festen Box sitzen, ein geprüftes Band unter dem rechten Mittelfuß sichern und den rechten Oberarm innen am Oberschenkel abstützen.','Das Band rechts mit der Handfläche nach oben greifen und die Hand zur Schulter führen.','Den Unterarm langsam senken und erst bei entspanntem Band die Seite wechseln.','Das Handgelenk gerade halten','Die ganze Fußsohle belasten und bei rutschendem Band stoppen','Den Arm ohne Band beugen','Den Rückweg verlangsamen'),
  ('curlone','en','Seated supported single-arm band curl','Bend the elbow with a steady upper arm','Sit on a firm box with a checked band secured beneath the right midfoot and the right upper arm resting against the inner thigh.','Grip the band palm up in the right hand and curl towards the shoulder.','Lower the forearm slowly and change sides once the band is slack.','Keep the wrist straight','Plant the whole sole and stop if the band slips','Curl without the band','Slow the descent'),
  ('curlpair','de','Beidarmiger Bandcurl im Sitz','Beide Ellenbogen gleichmäßig beugen','Auf einer stabilen Box sitzen und die Mitte eines geprüften Bandes unter beiden Mittelfüßen sichern, je ein Ende pro Hand.','Mit den Handflächen nach oben beide Hände zu den Schultern führen.','Die Hände kontrolliert senken und erst nach Entlastung die Füße bewegen.','Die Oberarme neben dem Körper lassen','Beide Sohlen flach halten und bei Verrutschen stoppen','Den Bewegungsweg kürzen','Die Hände auf halber Höhe kurz halten'),
  ('curlpair','en','Seated two-arm band curl','Bend both elbows evenly','Sit on a stable box and secure the centre of a checked band under both midfeet with one end in each hand.','With palms up curl both hands towards the shoulders.','Lower the hands steadily and release tension before moving either foot.','Keep the upper arms beside the torso','Keep both soles flat and stop if the band shifts','Shorten the range','Pause halfway up'),
  ('curlhigh','de','Einarmiger Bandcurl mit seitlich angehobenem Oberarm','Bei angehobenem Arm den Ellenbogen beugen','Mit der rechten Seite zum geprüften Anker auf Schulterhöhe stehen, den rechten Arm seitlich anheben und das leichte Band greifen.','Den Unterarm bis zur Senkrechten beugen und die Hand deutlich seitlich vom Kopf halten.','Den Arm langsam zum Anker strecken und ohne Bandzug die Seite wechseln.','Die Schulter tief halten','Nur bei stabiler Schulter mit geprüftem Band und freier Zugbahn seitlich vom Kopf üben','Den Oberarm etwas senken','Den Unterarm kurz senkrecht halten'),
  ('curlhigh','en','Single-arm high band curl to the side','Flex the elbow with the upper arm raised','Stand right side towards a checked shoulder-height anchor, lift the right arm out to the side and grip the light band.','Curl the forearm to vertical with the hand well to the side of the head.','Slowly extend towards the anchor and remove tension before changing sides.','Keep the shoulder down','Require a steady shoulder and inspected band with the pull well clear of the head','Lower the upper arm slightly','Pause with the forearm upright'),
  ('openarm','de','Seitliches Ellenbogenstrecken mit Band vor der Brust','Beide Arme seitlich gegen leichten Zug strecken','Im stabilen Stand ein geprüftes leichtes Band mit gebeugten Ellenbogen vor der Brust halten, die Oberarme zeigen seitlich nach außen.','Beide Ellenbogen strecken und die Hände vor dem Körper seitlich auseinanderführen.','Die Unterarme langsam wieder nach innen führen und die Spannung lösen.','Die Oberarme ruhig halten','Das Band unter Kinnhöhe vor der Brust lassen und nie zurückschnellen lassen','Die Arme nur teilweise strecken','Die Rückkehr verlangsamen'),
  ('openarm','en','Sideways band elbow extensions in front of the chest','Extend both arms sideways against light tension','Stand steady with elbows bent and upper arms out to the sides holding a checked light band in front of the chest.','Straighten both elbows and move the hands apart sideways in front of the torso.','Slowly fold the forearms back in and release the tension.','Keep the upper arms still','Keep the band in front of the chest below chin level and control the recoil','Extend the arms partway','Slow the return'),
  ('yreach','de','Y-Heben mit leichtem Band zwischen den Händen','Die Schulterblätter beim Anheben der Arme führen','Im aufrechten Stand ein geprüftes leichtes Band vor der Brust zwischen beiden Händen sanft spannen.','Mit weichen Ellenbogen die Arme schräg nach außen in ein bequemes Y heben und das Band weit vor dem Körper lassen.','Beide Hände gleichzeitig bis zur Brust senken und die Spannung lösen.','Die Rippen über dem Becken halten','Nur im freien schmerzlosen Bereich heben und das Band weit vom Gesicht fernhalten','Unter Schulterhöhe bleiben','Am oberen Punkt kurz halten'),
  ('yreach','en','Y raise with a light band between the hands','Guide the shoulder blades as the arms rise','Stand upright with a checked light band gently stretched between both hands in front of the chest.','With soft elbows lift the arms diagonally out into a comfortable Y keeping the band well forward.','Lower both hands together to chest level and release the tension.','Keep ribs over the pelvis','Use only a comfortable pain-free range and keep the band well away from the face','Stay below shoulder height','Pause briefly at the top'),
  ('pressfloor','de','Brustdrücken mit Band in Rückenlage','Beide Arme vom Boden aus gleichmäßig strecken','Ein geprüftes leichtes Band flach unterhalb der Achseln um den oberen Rücken legen und auf einer Matte mit aufgestellten Füßen in Rückenlage gehen.','Mit einem Ende in jeder Hand beide Hände über die Brust drücken und die Ellenbogen weich lassen.','Die Oberarme langsam bis zur Matte senken und vor dem Aufsetzen das Band entspannen.','Die Handgelenke über den Ellenbogen halten','Das Band vom Hals fernhalten und bei Druck oder Verrutschen stoppen','Ohne Band drücken','Die Abwärtsbewegung verlangsamen'),
  ('pressfloor','en','Supine band floor press','Extend both arms evenly from the floor','Place a checked light band flat across the upper back below the armpits and lie face up on a mat with feet planted.','Holding one end in each hand press both hands above the chest with soft elbows.','Lower the upper arms slowly to the mat and remove tension before sitting up.','Keep wrists over elbows','Keep the band off the neck and stop for pressure or slipping','Press without the band','Slow the lowering phase'),
  ('pressloop','de','Enger Knieliegestütz mit Miniband an den Oberarmen','Den engen Armweg beim Drücken kontrollieren','Ein geprüftes lockeres Miniband oberhalb der Ellenbogen anlegen und auf einer Matte in den Kniestütz mit schulterbreiten Händen gehen.','Den Körper von den Knien bis zum Kopf in einer Linie etwas senken, die Ellenbogen zeigen nach hinten.','In den Kniestütz zurückdrücken, die Hüfte nach hinten schieben und das entspannte Band abnehmen.','Die Unterarme möglichst senkrecht halten','Erst nach sicheren Knieliegestützen üben und das Band bei Einschnüren sofort entlasten','Ohne Band üben','Auf halbem Weg kurz halten'),
  ('pressloop','en','Close kneeling push-up with an upper arm loop','Control a narrow elbow path during a press','Fit a checked loose mini band above the elbows and kneel in push-up position on a mat with hands shoulder-width apart.','Lower a short way with elbows pointing back and knees, hips and head aligned.','Press back up, shift the hips back and remove the slack loop.','Keep the forearms close to vertical','Master kneeling push-ups first and unload the loop immediately if it pinches','Practise without the loop','Pause halfway down'),
  ('presspivot','de','Einarmiges Banddrücken mit kleiner Rumpfdrehung','Den Druck nach vorn mit einer kleinen Drehung verbinden','Im Schrittstand mit dem Rücken zu einem geprüften Anker auf Brusthöhe stehen und das leichte Band rechts neben der Brust greifen.','Die rechte Hand nach vorn drücken und die rechte Schulter leicht mit nach vorn drehen.','Langsam zurückdrehen, den Arm beugen und nach Entlastung die Seite wechseln.','Den Stand stabil lassen','Das Band prüfen und seitlich am Körper führen, die Drehung nie erzwingen','Ohne Drehung drücken','Die Hand vorn kurz halten'),
  ('presspivot','en','Single-arm band chest press with a small turn','Combine a forward press with gentle rotation','Take a staggered stance facing away from a checked chest-height anchor and hold the light band beside the right chest.','Press the right hand forward and let the right shoulder turn slightly forward with it.','Slowly unwind and bend the arm, then release tension before changing sides.','Keep the stance steady','Check the band and route it beside the body with an easy turn','Press without turning','Pause with the hand forward'),
  ('pressturn','de','Bandschulterdrücken mit anschließender Drehung','Schulterdrücken und Rumpfdrehung getrennt steuern','Ein geprüftes langes leichtes Band mittig unter beiden Mittelfüßen sichern und die Enden neben den Schultern greifen.','Aufrecht nach oben drücken und beide Hände langsam bis zu den unteren Rippen senken.','Erst mit tiefen Händen den Brustkorb leicht zur Seite drehen, zur Mitte zurückkehren und beim nächsten Mal die andere Seite wählen.','Beim Drücken nach vorn schauen','Nur nach sicherem Schulterdrücken unter direkter Aufsicht üben und bei Verrutschen sofort entlasten','Beide Bewegungen ohne Band trennen','Vor der Drehung kurz innehalten'),
  ('pressturn','en','Band overhead press followed by a low-hand turn','Control pressing and rotation in separate steps','Secure a checked long light band under both midfeet and hold the ends beside the shoulders.','Press upwards facing straight ahead and lower both hands slowly to the lower ribs.','Only with hands low turn the chest slightly to one side, return to centre and alternate next time.','Look forward throughout the press','Require a steady overhead press and direct supervision and unload immediately if the band slips','Rehearse both phases without the band','Pause before the turn'),
  ('sitrotate','de','Drehung im Sitz mit gespanntem Band','Den Brustkorb über dem ruhigen Becken drehen','Auf einer Matte aufrecht mit aufgestellten Füßen sitzen und ein geprüftes leichtes Band vor der Brust sanft auseinanderziehen.','Den Brustkorb samt Händen langsam ein kleines Stück nach rechts drehen.','Über die Mitte nach links drehen und das Band mittig entspannen.','Beide Sitzbeine belasten','Beide Füße am Boden lassen und das Band nur zwischen den Händen halten','Ohne Band drehen','In der Mitte kurz stoppen'),
  ('sitrotate','en','Seated turn with a band between the hands','Rotate the chest over a steady pelvis','Sit tall on a mat with feet planted and gently pull a checked light band apart in front of the chest.','Slowly turn the chest and hands a small way to the right.','Return through centre, turn left and relax the band at centre.','Keep weight on both sitting bones','Keep both feet down and hold the band between the hands only','Turn without a band','Pause at centre'),
  ('kneeangle','de','Diagonaler Bandzug im hohen Kniestand','Die schräge Bauchmuskulatur beim Abbremsen einsetzen','Im hohen Kniestand auf einer Matte die rechte Seite zu einem geprüften Anker knapp über Schulterhöhe richten und das leichte Band beidhändig rechts fassen.','Die Hände schräg vor dem Körper zur linken Hüfte führen und den Brustkorb leicht mitdrehen.','Langsam zurückführen und erst ohne Zug für die Gegenseite umdrehen.','Die Hüften nach vorn ausrichten','Ein geprüftes Band mit Abstand zum Kopf führen und nur im sicheren Kniestand üben','Den diagonalen Weg kürzen','Den Rückweg verlangsamen'),
  ('kneeangle','en','Tall kneeling diagonal band pull','Brake a diagonal pull with the obliques','Kneel tall on a mat with the right side towards a checked anchor just above shoulder height and hold the light band in both hands on the right.','Guide the hands diagonally down in front towards the left hip with a small chest turn.','Return slowly and remove tension before turning round to change sides.','Keep hips square','Use a checked band clear of the head and require a steady kneeling position','Shorten the diagonal','Slow the return'),
  ('standangle','de','Knieheben über Kreuz mit Band vor der Brust','Einbeinstand und diagonales Führen verbinden','Aufrecht stehen und ein geprüftes leichtes Band mit beiden Händen vor der Brust etwas auseinanderziehen.','Das linke Knie leicht anheben und beide Hände schräg in Richtung des linken Knies führen, die rechte Schulter dreht leicht mit.','Den Fuß kontrolliert abstellen, zur Mitte zurückkehren und zur Gegenseite wechseln.','Über dem Standfuß bleiben','Erst mit sicherem Einbeinstand üben und das Band vom Gesicht fernhalten','Die Fußspitze am Boden lassen','Das Knie kurz oben halten'),
  ('standangle','en','Standing cross-body knee lift with a band','Combine single-leg balance with a diagonal reach','Stand tall and gently pull a checked light band apart between both hands in front of the chest.','Lift the left knee a little and reach diagonally towards it with both hands, bringing the right shoulder slightly forward.','Set the foot down under control, return to centre and change sides.','Stay over the supporting foot','Master single-leg balance first and keep the band well away from the face','Keep toes down','Pause with the knee lifted'),
  ('vone','de','Wechselndes Knieanziehen mit kurzem Bandcrunch','Ein Knie mit einer kleinen Rumpfbeugung verbinden','Auf der Matte in Rückenlage beide Füße aufstellen und ein geprüftes leichtes Band über der Brust zwischen den Händen sanft spannen.','Ein Knie anheben, die Schulterblätter etwas lösen und die Hände zum angehobenen Knie führen.','Den Oberkörper langsam ablegen, den Fuß aufstellen und dann wechseln.','Den Nacken lang lassen','Einen Fuß immer am Boden lassen und das Band vom Gesicht fernhalten','Den Kopf auf der Matte lassen','Die Rückkehr verlangsamen'),
  ('vone','en','Alternating single knee tuck with a short band curl','Coordinate one knee lift with a small trunk curl','Lie face up on a mat with both feet planted and gently stretch a checked light band between the hands above the chest.','Raise one knee, lift the shoulder blades slightly and reach towards the lifted knee.','Lower the upper body slowly, plant the foot and then switch.','Keep the neck long','Always keep one foot grounded and the band away from the face','Rest the head on the mat','Slow the return'),
  ('vboth','de','Beidbeiniges Knieanziehen mit kurzem Bandcrunch','Beide Knie mit ruhigem Becken heranziehen','Auf einer Matte in Rückenlage ein geprüftes leichtes Band über der Brust zwischen den Händen halten und die gebeugten Beine nacheinander anheben.','Beide Knie leicht heranziehen und die Schulterblätter mit einem kurzen Griff zu den Knien etwas anheben.','Schultern ablegen und die Füße einzeln kontrolliert abstellen, dann das Band entspannen.','Ruhig weiteratmen','Erst nach sicherem einbeinigem Knieanziehen üben und bei Hohlkreuz abbrechen','Einen Fuß am Boden lassen','Die kurze Beugung einen Atemzug halten'),
  ('vboth','en','Double knee tuck with a short band curl','Draw in both knees with a steady pelvis','Lie face up on a mat holding a checked light band between the hands over the chest and lift the bent legs one at a time.','Draw both knees in slightly while lifting the shoulder blades a little and reaching towards the knees.','Rest the shoulders down and lower one foot at a time under control before relaxing the band.','Keep breathing steadily','Master single knee tucks first and stop if the lower back arches','Keep one foot down','Hold the short curl for one breath'),
  ('liftband','de','Wechselndes Beinheben in Rückenlage mit Miniband','Ein Bein bei ruhigem Becken anheben','In Rückenlage auf der Matte ein geprüftes leichtes Miniband oberhalb beider Knie tragen und beide Beine lang ablegen.','Die rechte Ferse etwas anheben, das Knie weich lassen und das linke Bein am Boden halten.','Die rechte Ferse langsam ablegen und erst dann das Bein wechseln.','Die Beckenknochen auf gleicher Höhe halten','Nur so weit heben, wie der Rücken ruhig aufliegt und das Band am Oberschenkel bleibt','Ohne Band üben','Die Ferse kurz in der Luft halten'),
  ('liftband','en','Alternating supine leg raise with a mini band','Lift one leg while keeping the pelvis still','Lie face up on a mat with a checked light mini band above both knees and both legs resting long.','Lift the right heel slightly with a soft knee and keep the left leg grounded.','Lower the right heel slowly and only then change legs.','Keep the hips level','Limit the lift so the back stays steady and the loop stays on the thighs','Practise without a band','Pause with the heel raised'),
  ('bandcurl','de','Kurzer Crunch mit Banddruck nach oben','Die Bauchmuskulatur beim kurzen Aufrollen einsetzen','Auf einer Matte in Rückenlage beide Füße aufstellen und ein geprüftes leichtes Band mit gestreckten Armen über der Brust sanft auseinanderziehen.','Die Hände senkrecht nach oben schieben und nur die Schulterblätter etwas anheben.','Die Schulterblätter langsam ablegen und die Bandspannung lösen.','Den Blick nach oben richten','Beide Füße stehen lassen und das Band stets über der Brust fern vom Gesicht halten','Die Hände ohne Band heben','Die obere Position kurz halten'),
  ('bandcurl','en','Short curl with an upward band reach','Engage the abdominals during a small curl','Lie face up on a mat with both feet planted and arms extended above the chest gently pulling a checked light band apart.','Reach straight up with both hands and lift only the shoulder blades slightly.','Lower the shoulder blades slowly and ease the tension.','Keep looking up','Keep both feet planted and the band over the chest clear of the face','Reach without a band','Pause briefly at the top'),
  ('rollprep','de','Kurzes Ausrollen im Kniestand bis zur Wand','Die Rumpfspannung auf einem begrenzten Rollweg halten','Auf einer Matte vor einer festen Wand knien und ein geprüftes Bauchrad direkt unter den Schultern mit beiden Händen fassen, nur wenig Platz zur Wand lassen.','Das Rad langsam wenige Zentimeter bis zum sanften Wandkontakt rollen und die Hüfte mitführen.','Mit ruhigem Rücken das Rad unter die Schultern zurückziehen und die Hüfte absetzen.','Die Rippen unten halten','Nur unter direkter Aufsicht nach stabilem Unterarmstütz auf ebener rutschfester Fläche üben und bei Hohlkreuz stoppen','Im Kniestütz ohne Rad bleiben','Den kurzen Rückweg verlangsamen'),
  ('rollprep','en','Short kneeling ab wheel rollout to a wall stop','Hold trunk tension over a limited rolling distance','Kneel on a mat facing a solid wall and grip a checked ab wheel with both hands under the shoulders just a short distance from the wall.','Slowly roll forward a few centimetres until the wheel gently touches the wall, moving the hips along with it.','Pull the wheel back beneath the shoulders with a steady back and sit the hips back.','Keep ribs down','Require direct supervision, a steady forearm plank and a level non-slip surface and stop if the back arches','Hold kneeling support without a wheel','Slow the short return')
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
SELECT p.id,q.id,IF(q.seed_key='cones',2,1)
  FROM import_proposals p JOIN equipment q ON NOT q.archived AND list_contains(string_split(p.material,','),q.seed_key);
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,IF(q.seed_key='cones',2,1)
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
  ('named/willow/reachball-v1.png','ec830eee927312f0f9aef006ff6320d6cf3a8cd7bfd2d21d801a3129e82e54d9',2172,724,'medicine ball chest push multiple response','1304','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4a964869-c4e2-4c0e-a60f-ababd5044b51

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schaumstoffball vorstrecken und zurückholen
Summary: Den Ball mit beiden Händen ruhig führen
Purpose: Den Ball mit beiden Händen ruhig führen
Setup: Mit hüftbreitem Stand einen leichten Schaumstoffball mit beiden Händen vor der Brust halten.
Starting position: Mit hüftbreitem Stand einen leichten Schaumstoffball mit beiden Händen vor der Brust halten.
Ordered execution: 1. Mit hüftbreitem Stand einen leichten Schaumstoffball mit beiden Händen vor der Brust halten.
2. Den Ball langsam nach vorn schieben, bis beide Arme fast gestreckt sind.
3. Kurz halten und den Ball wieder vor die Brust holen.
Finish and reset: Kurz halten und den Ball wieder vor die Brust holen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern tief lassen; Den Ball die ganze Zeit mit beiden Händen halten
Quality criteria: Die Schultern tief lassen. Den Ball die ganze Zeit mit beiden Händen halten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern tief lassen. Die Arme nur wenig strecken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Den Ball die ganze Zeit mit beiden Händen halten.
Prerequisites: Stoppsignal verstehen. Den Ball die ganze Zeit mit beiden Händen halten.
Fallback: Die Arme nur wenig strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-handed foam ball reach and return
Summary: Guide a ball steadily with both hands
Purpose: Guide a ball steadily with both hands
Setup: Stand hip-width apart holding a light foam ball at the chest in both hands.
Starting position: Stand hip-width apart holding a light foam ball at the chest in both hands.
Ordered execution: 1. Stand hip-width apart holding a light foam ball at the chest in both hands.
2. Move the ball forward slowly until both arms are nearly straight.
3. Pause and bring the ball back to the chest.
Finish and reset: Pause and bring the ball back to the chest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders low; Keep both hands on the ball throughout
Quality criteria: Keep shoulders low. Keep both hands on the ball throughout.
Common mistakes and corrections: Control is lost. → Keep shoulders low. Reach only a short way.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both hands on the ball throughout.
Prerequisites: Understand the stop signal. Keep both hands on the ball throughout.
Fallback: Reach only a short way
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One pale blue foam ball held in both hands throughout. No release.'),
  ('named/willow/rollwalk-v2.png','7039a6cc20eeff7a2657b4525d38e8b699c782746ea67126c5707188155fe351',2172,724,'medicine ball chest push with run release','1312','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c9bfd480-b79a-499b-8f1d-fcad43842bc8

Category and type: throw; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 2), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Werfen / Throw, Gehen / Walk

German exercise reference
Name: Ball durch ein Tor rollen und nachgehen
Summary: Schritt, Abgabe und Anhalten koordinieren
Purpose: Schritt, Abgabe und Anhalten koordinieren
Setup: In einer freien ebenen Bahn einen leichten Schaumstoffball vor dem Bauch halten, zwei Hütchen markieren ein nahes Tor.
Starting position: In einer freien ebenen Bahn einen leichten Schaumstoffball vor dem Bauch halten, zwei Hütchen markieren ein nahes Tor.
Ordered execution: 1. In einer freien ebenen Bahn einen leichten Schaumstoffball vor dem Bauch halten, zwei Hütchen markieren ein nahes Tor.
2. Mit einem kurzen Schritt beide Knie beugen und den Ball beidhändig am Boden durch das Tor rollen.
3. Warten, bis der Ball liegt, dann hingehen und ihn mit gebeugten Knien aufnehmen.
Finish and reset: Warten, bis der Ball liegt, dann hingehen und ihn mit gebeugten Knien aufnehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände zum Tor führen; Nur in der eigenen freien Bahn rollen und dem Ball erst nach dem Stopp nachgehen
Quality criteria: Die Hände zum Tor führen. Nur in der eigenen freien Bahn rollen und dem Ball erst nach dem Stopp nachgehen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände zum Tor führen. Das Tor verbreitern.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur in der eigenen freien Bahn rollen und dem Ball erst nach dem Stopp nachgehen.
Prerequisites: Stoppsignal verstehen. Nur in der eigenen freien Bahn rollen und dem Ball erst nach dem Stopp nachgehen.
Fallback: Das Tor verbreitern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Roll a ball through a gate and walk to collect it
Summary: Coordinate stepping, release and stopping
Purpose: Coordinate stepping, release and stopping
Setup: Stand in a clear level lane holding a light foam ball at the waist with two cones marking a nearby gate.
Starting position: Stand in a clear level lane holding a light foam ball at the waist with two cones marking a nearby gate.
Ordered execution: 1. Stand in a clear level lane holding a light foam ball at the waist with two cones marking a nearby gate.
2. Take a short step, bend both knees and roll the ball along the ground through the gate with both hands.
3. Wait for the ball to stop, walk over and bend the knees to collect it.
Finish and reset: Wait for the ball to stop, walk over and bend the knees to collect it.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Point the hands towards the gate; Use an empty lane and walk only once the ball stops
Quality criteria: Point the hands towards the gate. Use an empty lane and walk only once the ball stops.
Common mistakes and corrections: Control is lost. → Point the hands towards the gate. Widen the gate.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use an empty lane and walk only once the ball stops.
Prerequisites: Understand the stop signal. Use an empty lane and walk only once the ball stops.
Fallback: Widen the gate
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Single ball rolled at ground level through two cones. Collect only after it stops. One athlete per frame. One gate made of TWO separate cones, gently roll a single foam ball through them along ground, wait and then bend to pick it up.'),
  ('named/willow/turnball-v1.png','66e99f909d0247c74a022678b1d42cec19fc803aafd7f59cbabe1fbfff49f8a3',2172,724,'assisted motion russian twist','0014','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0c9c1c94-7c65-4790-a7c7-5fb2adc37733

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Sitzdrehung mit weichem Ball und festen Füßen
Summary: Die Drehung im Sitz kontrollieren
Purpose: Die Drehung im Sitz kontrollieren
Setup: Auf einer Matte aufrecht sitzen, beide Füße aufstellen und einen leichten Schaumstoffball vor der Brust halten.
Starting position: Auf einer Matte aufrecht sitzen, beide Füße aufstellen und einen leichten Schaumstoffball vor der Brust halten.
Ordered execution: 1. Auf einer Matte aufrecht sitzen, beide Füße aufstellen und einen leichten Schaumstoffball vor der Brust halten.
2. Die Brust ein kleines Stück nach rechts drehen, der Ball bewegt sich mit.
3. Zur Mitte zurückkehren und nach einer Pause links üben.
Finish and reset: Zur Mitte zurückkehren und nach einer Pause links üben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken ruhig halten; Beide Füße am Boden lassen und den Ball nah am Körper führen
Quality criteria: Das Becken ruhig halten. Beide Füße am Boden lassen und den Ball nah am Körper führen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken ruhig halten. Nur die Hände etwas zur Seite bewegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Füße am Boden lassen und den Ball nah am Körper führen.
Prerequisites: Stoppsignal verstehen. Beide Füße am Boden lassen und den Ball nah am Körper führen.
Fallback: Nur die Hände etwas zur Seite bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated foam ball turn with feet down
Summary: Control rotation in sitting
Purpose: Control rotation in sitting
Setup: Sit upright on a mat, plant both feet and hold a light foam ball close to the chest.
Starting position: Sit upright on a mat, plant both feet and hold a light foam ball close to the chest.
Ordered execution: 1. Sit upright on a mat, plant both feet and hold a light foam ball close to the chest.
2. Turn the chest a short way to the right with the ball moving with it.
3. Return to centre and pause before turning left.
Finish and reset: Return to centre and pause before turning left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis still; Keep both feet down and the ball close to the body
Quality criteria: Keep the pelvis still. Keep both feet down and the ball close to the body.
Common mistakes and corrections: Control is lost. → Keep the pelvis still. Move just the hands a little sideways.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both feet down and the ball close to the body.
Prerequisites: Understand the stop signal. Keep both feet down and the ball close to the body.
Fallback: Move just the hands a little sideways
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated throughout, two feet planted, light foam ball stays in both hands.'),
  ('named/willow/highcatch-v1.png','c6b9aa2f237a73892fb93a0d578d54b0279ee130b7e28c56c295389f5f90563f',2172,724,'medicine ball catch and overhead throw','1353','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9acee2bb-b17b-4189-bc4e-2fd52bb34992

Category and type: throw; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps, secondary: Trizeps / Triceps

Movement patterns: Fangen / Catch, Kniebeuge / Squat, Werfen / Throw

German exercise reference
Name: Kleine Kniebeuge mit niedrigem Eigenwurf
Summary: Abdruck und weiches Fangen verbinden
Purpose: Abdruck und weiches Fangen verbinden
Setup: In einem freien Wurfbereich einen leichten Schaumstoffball beidhändig vor dem Bauch halten und die Knie wenig beugen.
Starting position: In einem freien Wurfbereich einen leichten Schaumstoffball beidhändig vor dem Bauch halten und die Knie wenig beugen.
Ordered execution: 1. In einem freien Wurfbereich einen leichten Schaumstoffball beidhändig vor dem Bauch halten und die Knie wenig beugen.
2. Die Beine strecken und den Ball dicht vor dem Körper nur bis Brusthöhe hochwerfen.
3. Den Ball mit beiden Händen weich fangen und die Knie wieder etwas beugen.
Finish and reset: Den Ball mit beiden Händen weich fangen und die Knie wieder etwas beugen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Ball mit Blick und Händen begleiten; Nur einen weichen Ball verwenden und unter Gesichtshöhe bleiben
Quality criteria: Den Ball mit Blick und Händen begleiten. Nur einen weichen Ball verwenden und unter Gesichtshöhe bleiben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Ball mit Blick und Händen begleiten. Den Ball ohne Loslassen anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einen weichen Ball verwenden und unter Gesichtshöhe bleiben.
Prerequisites: Stoppsignal verstehen. Nur einen weichen Ball verwenden und unter Gesichtshöhe bleiben.
Fallback: Den Ball ohne Loslassen anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow squat with a low self-toss
Summary: Coordinate leg drive with a soft catch
Purpose: Coordinate leg drive with a soft catch
Setup: Stand in a clear throwing space holding a light foam ball with both hands at waist height and bend the knees slightly.
Starting position: Stand in a clear throwing space holding a light foam ball with both hands at waist height and bend the knees slightly.
Ordered execution: 1. Stand in a clear throwing space holding a light foam ball with both hands at waist height and bend the knees slightly.
2. Straighten the legs and toss the ball close in front of the body only to chest height.
3. Catch softly with both hands and bend the knees a little again.
Finish and reset: Catch softly with both hands and bend the knees a little again.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Follow the ball with eyes and hands; Use a soft ball only and stay below face height
Quality criteria: Follow the ball with eyes and hands. Use a soft ball only and stay below face height.
Common mistakes and corrections: Control is lost. → Follow the ball with eyes and hands. Lift without letting go.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a soft ball only and stay below face height.
Prerequisites: Understand the stop signal. Use a soft ball only and stay below face height.
Fallback: Lift without letting go
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Single pale blue ball toss only to sternum height. In middle frame ball just above open hands and below face.'),
  ('named/willow/floorball-v1.png','b8bea0894a90a0dc6c230ea0fd494462ebdd32edebc7f1609df60ff832406ad1',2172,724,'medicine ball supine chest throw','1750','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cd2c6b8c-f396-4733-8d3a-b777cf84be86

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schaumstoffball in Rückenlage hochdrücken
Summary: Den Druck über der Brust ohne Abwurf kontrollieren
Purpose: Den Druck über der Brust ohne Abwurf kontrollieren
Setup: Auf einer Matte in Rückenlage beide Füße aufstellen und einen leichten Schaumstoffball mit beiden Händen vor der Brust halten.
Starting position: Auf einer Matte in Rückenlage beide Füße aufstellen und einen leichten Schaumstoffball mit beiden Händen vor der Brust halten.
Ordered execution: 1. Auf einer Matte in Rückenlage beide Füße aufstellen und einen leichten Schaumstoffball mit beiden Händen vor der Brust halten.
2. Die Arme nach oben strecken und den Ball senkrecht über dem Brustbein halten.
3. Beide Ellenbogen ruhig beugen und den Ball zur Brust zurückführen.
Finish and reset: Beide Ellenbogen ruhig beugen und den Ball zur Brust zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme parallel führen; Nie loslassen und den Ball vom Gesicht fernhalten
Quality criteria: Die Unterarme parallel führen. Nie loslassen und den Ball vom Gesicht fernhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme parallel führen. Nur einen kurzen Weg drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nie loslassen und den Ball vom Gesicht fernhalten.
Prerequisites: Stoppsignal verstehen. Nie loslassen und den Ball vom Gesicht fernhalten.
Fallback: Nur einen kurzen Weg drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine foam ball chest press
Summary: Control a press above the chest without release
Purpose: Control a press above the chest without release
Setup: Lie on a mat with feet planted and hold a light foam ball against the chest in both hands.
Starting position: Lie on a mat with feet planted and hold a light foam ball against the chest in both hands.
Ordered execution: 1. Lie on a mat with feet planted and hold a light foam ball against the chest in both hands.
2. Straighten the arms upward with the ball directly above the breastbone.
3. Bend both elbows smoothly to return the ball to the chest.
Finish and reset: Bend both elbows smoothly to return the ball to the chest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep forearms parallel; Never release the ball and keep it clear of the face
Quality criteria: Keep forearms parallel. Never release the ball and keep it clear of the face.
Common mistakes and corrections: Control is lost. → Keep forearms parallel. Press a shorter distance.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Never release the ball and keep it clear of the face.
Prerequisites: Understand the stop signal. Never release the ball and keep it clear of the face.
Fallback: Press a shorter distance
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine, both hands stay ON foam ball directly above chest, no tossing.'),
  ('named/willow/curlball-v1.png','79e629d11e335cefc311fb4f1c7f01e8ef8016114ac4ec95f00f3b2940e55b98',2172,724,'weighted seated bicep curl (on stability ball)','0847','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6a005e7f-ce6d-44ac-ba3f-6ebe237d4a35

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Medizinball / Medicine Ball (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Medizinballcurl im festen Sitz
Summary: Die Ellenbogen gemeinsam gegen leichte Last beugen
Purpose: Die Ellenbogen gemeinsam gegen leichte Last beugen
Setup: Auf einer festen Box die Füße flach aufstellen und einen kleinen leichten Medizinball mit beiden Handflächen von unten vor den Oberschenkeln halten.
Starting position: Auf einer festen Box die Füße flach aufstellen und einen kleinen leichten Medizinball mit beiden Handflächen von unten vor den Oberschenkeln halten.
Ordered execution: 1. Auf einer festen Box die Füße flach aufstellen und einen kleinen leichten Medizinball mit beiden Handflächen von unten vor den Oberschenkeln halten.
2. Beide Ellenbogen eng am Körper beugen und den Ball bis zur Brust heben.
3. Den Ball langsam bis zu den Oberschenkeln zurückführen und sicher ablegen.
Finish and reset: Den Ball langsam bis zu den Oberschenkeln zurückführen und sicher ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme neben dem Körper lassen; Nur bei sicherem beidarmigem Griff und stabiler Sitzfläche üben
Quality criteria: Die Oberarme neben dem Körper lassen. Nur bei sicherem beidarmigem Griff und stabiler Sitzfläche üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme neben dem Körper lassen. Einen weichen Schaumstoffball nehmen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem beidarmigem Griff und stabiler Sitzfläche üben.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem beidarmigem Griff und stabiler Sitzfläche üben.
Fallback: Einen weichen Schaumstoffball nehmen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-handed seated medicine ball curl
Summary: Flex both elbows against a light load
Purpose: Flex both elbows against a light load
Setup: Sit on a solid box with feet flat and cradle a small light medicine ball from below in front of the thighs.
Starting position: Sit on a solid box with feet flat and cradle a small light medicine ball from below in front of the thighs.
Ordered execution: 1. Sit on a solid box with feet flat and cradle a small light medicine ball from below in front of the thighs.
2. Keep elbows close and bend both arms to lift the ball to chest height.
3. Lower slowly to the thighs and set the ball down securely.
Finish and reset: Lower slowly to the thighs and set the ball down securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep upper arms beside the trunk; Require a secure two-handed grip and a solid seat
Quality criteria: Keep upper arms beside the trunk. Require a secure two-handed grip and a solid seat.
Common mistakes and corrections: Control is lost. → Keep upper arms beside the trunk. Use a soft foam ball.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a secure two-handed grip and a solid seat.
Prerequisites: Understand the stop signal. Require a secure two-handed grip and a solid seat.
Fallback: Use a soft foam ball
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Solid box seat, a single small ball held from underneath with both palms, no dumbbells.'),
  ('named/willow/rollside-v1.png','acc56b3b1a9fef04fb235a8c8b5b4426a1aa84e032d4fe1b39f809d933d7097b',2172,724,'medicine ball chest push from 3 point stance','1303','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 11159332-b2a0-4976-bcd6-c4e8c320f026

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Ballrollen im Dreipunktstütz auf den Knien
Summary: Die Hüfte bei einem Handwechsel ruhig halten
Purpose: Die Hüfte bei einem Handwechsel ruhig halten
Setup: Auf der Matte im Vierfüßlerstand einen leichten Schaumstoffball neben die rechte Hand legen.
Starting position: Auf der Matte im Vierfüßlerstand einen leichten Schaumstoffball neben die rechte Hand legen.
Ordered execution: 1. Auf der Matte im Vierfüßlerstand einen leichten Schaumstoffball neben die rechte Hand legen.
2. Beide Knie und die linke Hand fest aufsetzen und den Ball rechts ohne Körpergewicht eine Handbreit vorrollen.
3. Den Ball zurückrollen, die Hand wieder aufsetzen und die Seite wechseln.
Finish and reset: Den Ball zurückrollen, die Hand wieder aufsetzen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken ruhig halten; Kein Körpergewicht auf den Ball stützen
Quality criteria: Den Rücken ruhig halten. Kein Körpergewicht auf den Ball stützen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken ruhig halten. Den Ball im Fersensitz rollen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Kein Körpergewicht auf den Ball stützen.
Prerequisites: Stoppsignal verstehen. Kein Körpergewicht auf den Ball stützen.
Fallback: Den Ball im Fersensitz rollen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Ball roll from three-point kneeling support
Summary: Steady the hips as one hand moves
Purpose: Steady the hips as one hand moves
Setup: Start on all fours on a mat with a light foam ball beside the right hand.
Starting position: Start on all fours on a mat with a light foam ball beside the right hand.
Ordered execution: 1. Start on all fours on a mat with a light foam ball beside the right hand.
2. Keep both knees and left hand planted and roll the ball forward one hand width with the right hand without loading it.
3. Roll back, plant the hand and change sides.
Finish and reset: Roll back, plant the hand and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the back still; Never support body weight on the ball
Quality criteria: Keep the back still. Never support body weight on the ball.
Common mistakes and corrections: Control is lost. → Keep the back still. Roll while sitting on the heels.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Never support body weight on the ball.
Prerequisites: Understand the stop signal. Never support body weight on the ball.
Fallback: Roll while sitting on the heels
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both knees and left hand planted. Right hand nudges a small foam ball forward, no loading the ball.'),
  ('named/willow/balltarget-v1.png','e10e37f17e509ac011777ed1372761c4a3a54f9ff31f349859397636c67f4b6a',2172,724,'push-up medicine ball','0663','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: aed41a0c-bdfc-4e7b-bb09-1261aadcbb1e

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Knie-Liegestütz mit Ball als Tiefenmarke
Summary: Die Beugetiefe mit fester Handauflage dosieren
Purpose: Die Beugetiefe mit fester Handauflage dosieren
Setup: Auf einer griffigen Matte im Kniestütz die Hände neben einen kleinen weichen Schaumstoffball unter dem Brustbein setzen.
Starting position: Auf einer griffigen Matte im Kniestütz die Hände neben einen kleinen weichen Schaumstoffball unter dem Brustbein setzen.
Ordered execution: 1. Auf einer griffigen Matte im Kniestütz die Hände neben einen kleinen weichen Schaumstoffball unter dem Brustbein setzen.
2. Die Brust langsam bis knapp über den Ball senken, die Ellenbogen bleiben körpernah.
3. Mit beiden Händen von der Matte hochdrücken und die Knie liegen lassen.
Finish and reset: Mit beiden Händen von der Matte hochdrücken und die Knie liegen lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf in der Körperlinie halten; Beide Hände bleiben auf der Matte und bei wegrollendem Ball sofort stoppen
Quality criteria: Den Kopf in der Körperlinie halten. Beide Hände bleiben auf der Matte und bei wegrollendem Ball sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf in der Körperlinie halten. Weniger tief beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Hände bleiben auf der Matte und bei wegrollendem Ball sofort stoppen.
Prerequisites: Stoppsignal verstehen. Beide Hände bleiben auf der Matte und bei wegrollendem Ball sofort stoppen.
Fallback: Weniger tief beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Kneeling push-up with a ball depth marker
Summary: Control depth with hands on a stable surface
Purpose: Control depth with hands on a stable surface
Setup: Start in kneeling plank on a grippy mat with hands beside a small soft foam ball below the breastbone.
Starting position: Start in kneeling plank on a grippy mat with hands beside a small soft foam ball below the breastbone.
Ordered execution: 1. Start in kneeling plank on a grippy mat with hands beside a small soft foam ball below the breastbone.
2. Lower the chest slowly to just above the ball with elbows near the ribs.
3. Press up from the mat with both hands and knees still grounded.
Finish and reset: Press up from the mat with both hands and knees still grounded.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head in line; Keep both hands on the mat and stop if the ball rolls away
Quality criteria: Keep the head in line. Keep both hands on the mat and stop if the ball rolls away.
Common mistakes and corrections: Control is lost. → Keep the head in line. Use a shallower bend.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both hands on the mat and stop if the ball rolls away.
Prerequisites: Understand the stop signal. Keep both hands on the mat and stop if the ball rolls away.
Fallback: Use a shallower bend
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One small ball ON MAT directly under sternum as depth marker. BOTH palms planted separately on mat, no hands touching ball.'),
  ('named/willow/kneesout-v1.png','bbbf14bb31c31fa1aef617aaee72af6cec6ae047a3d5e308f91475cf21ec78b5',2172,724,'band lying hip internal rotation','0984','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4d5f4210-7a6e-4fda-9264-ae417967b40c

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Hüfte / Hips, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Knie in Rückenlage gegen ein Miniband öffnen
Summary: Die Hüfte bei ruhigem Becken nach außen führen
Purpose: Die Hüfte bei ruhigem Becken nach außen führen
Setup: Auf einer Matte in Rückenlage die Füße hüftbreit aufstellen und ein geprüftes leichtes Miniband oberhalb der Knie anlegen.
Starting position: Auf einer Matte in Rückenlage die Füße hüftbreit aufstellen und ein geprüftes leichtes Miniband oberhalb der Knie anlegen.
Ordered execution: 1. Auf einer Matte in Rückenlage die Füße hüftbreit aufstellen und ein geprüftes leichtes Miniband oberhalb der Knie anlegen.
2. Beide Knie mit ruhigen Füßen ein kleines Stück nach außen führen.
3. Langsam zurückkehren und das entspannte Band im Sitz abnehmen.
Finish and reset: Langsam zurückkehren und das entspannte Band im Sitz abnehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken gleichmäßig aufliegen lassen; Das Band bleibt über den Knien und die Fußsohlen bleiben am Boden
Quality criteria: Das Becken gleichmäßig aufliegen lassen. Das Band bleibt über den Knien und die Fußsohlen bleiben am Boden.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken gleichmäßig aufliegen lassen. Ohne Band üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Band bleibt über den Knien und die Fußsohlen bleiben am Boden.
Prerequisites: Stoppsignal verstehen. Das Band bleibt über den Knien und die Fußsohlen bleiben am Boden.
Fallback: Ohne Band üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine knee opening with a mini band
Summary: Open the hips while keeping the pelvis still
Purpose: Open the hips while keeping the pelvis still
Setup: Lie on a mat with feet hip-width apart on the ground and a checked light mini band above the knees.
Starting position: Lie on a mat with feet hip-width apart on the ground and a checked light mini band above the knees.
Ordered execution: 1. Lie on a mat with feet hip-width apart on the ground and a checked light mini band above the knees.
2. Guide both knees slightly apart while keeping the feet still.
3. Return slowly and remove the slack band while seated.
Finish and reset: Return slowly and remove the slack band while seated.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis evenly grounded; Keep the band above the knees and both soles on the ground
Quality criteria: Keep the pelvis evenly grounded. Keep the band above the knees and both soles on the ground.
Common mistakes and corrections: Control is lost. → Keep the pelvis evenly grounded. Practise without the band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep the band above the knees and both soles on the ground.
Prerequisites: Understand the stop signal. Keep the band above the knees and both soles on the ground.
Fallback: Practise without the band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Bright loop just ABOVE both knees. Both feet grounded, knees open outward.'),
  ('named/willow/hipkneel-v1.png','3496f95c4a8d635f25ca1dfe6eb1ed8a6bee5f016107bed430d70d99885d6cb4',2172,724,'resistance band hip thrusts on knees (female)','3236','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d8d96d0a-35a1-46c9-9f88-e8d140275196

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Hüfte / Hips

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Hüftstreckung im hohen Kniestand mit Miniband
Summary: Aus der Hüfte bis zum aufrechten Kniestand strecken
Purpose: Aus der Hüfte bis zum aufrechten Kniestand strecken
Setup: Auf einer Matte mit hüftbreiten Knien knien, ein geprüftes Miniband über den Knien anlegen und die Hüfte etwas zu den Fersen führen.
Starting position: Auf einer Matte mit hüftbreiten Knien knien, ein geprüftes Miniband über den Knien anlegen und die Hüfte etwas zu den Fersen führen.
Ordered execution: 1. Auf einer Matte mit hüftbreiten Knien knien, ein geprüftes Miniband über den Knien anlegen und die Hüfte etwas zu den Fersen führen.
2. Die Hüften nach vorn führen, bis die Oberschenkel aufrecht stehen, und die Knie parallel halten.
3. Die Hüfte langsam wieder Richtung Fersen bewegen und das Band entspannt abnehmen.
Finish and reset: Die Hüfte langsam wieder Richtung Fersen bewegen und das Band entspannt abnehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen über der Hüfte halten; Beide Knie bleiben auf der Matte und der Rücken bleibt lang
Quality criteria: Die Rippen über der Hüfte halten. Beide Knie bleiben auf der Matte und der Rücken bleibt lang.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen über der Hüfte halten. Ohne Band aufrichten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Knie bleiben auf der Matte und der Rücken bleibt lang.
Prerequisites: Stoppsignal verstehen. Beide Knie bleiben auf der Matte und der Rücken bleibt lang.
Fallback: Ohne Band aufrichten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Tall kneeling hip extension with a mini band
Summary: Extend the hips to upright kneeling
Purpose: Extend the hips to upright kneeling
Setup: Kneel hip-width on a mat with a checked mini band above both knees and hips eased towards the heels.
Starting position: Kneel hip-width on a mat with a checked mini band above both knees and hips eased towards the heels.
Ordered execution: 1. Kneel hip-width on a mat with a checked mini band above both knees and hips eased towards the heels.
2. Bring hips forward until the thighs are upright while keeping knees parallel.
3. Ease hips back towards heels and remove the relaxed band.
Finish and reset: Ease hips back towards heels and remove the relaxed band.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ribs over the hips; Keep both knees on the mat and the spine long
Quality criteria: Keep the ribs over the hips. Keep both knees on the mat and the spine long.
Common mistakes and corrections: Control is lost. → Keep the ribs over the hips. Rise without the band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both knees on the mat and the spine long.
Prerequisites: Understand the stop signal. Keep both knees on the mat and the spine long.
Fallback: Rise without the band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Loop ABOVE both knees. Tall kneeling, knees always grounded on mat.'),
  ('named/willow/loopstep-v1.png','7a9e359266788795e6facc7b0af5835d3db2a5e0a964a273c35f5641e8b29194',2172,724,'band step-up','1008','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: debd18c4-cc4a-4602-b791-c2594223d4a4

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Waden / Calves, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Hüfte / Hips

Movement patterns: Balancieren / Balance, Gehen / Walk

German exercise reference
Name: Niedriger Aufstieg mit Miniband über den Knien
Summary: Die Beinachse beim Aufsteigen stabilisieren
Purpose: Die Beinachse beim Aufsteigen stabilisieren
Setup: Mit geprüftem leichtem Miniband oberhalb beider Knie den rechten Fuß ganz auf eine niedrige feste Box stellen.
Starting position: Mit geprüftem leichtem Miniband oberhalb beider Knie den rechten Fuß ganz auf eine niedrige feste Box stellen.
Ordered execution: 1. Mit geprüftem leichtem Miniband oberhalb beider Knie den rechten Fuß ganz auf eine niedrige feste Box stellen.
2. Über den rechten Fuß aufstehen und den linken Fuß kontrolliert danebenstellen.
3. Links zuerst zurücksteigen, rechts folgen und die Seite wechseln.
Finish and reset: Links zuerst zurücksteigen, rechts folgen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das vordere Knie in Richtung der Zehen führen; Erst sicher ohne Band aufsteigen und nie von der Box springen
Quality criteria: Das vordere Knie in Richtung der Zehen führen. Erst sicher ohne Band aufsteigen und nie von der Box springen.
Common mistakes and corrections: Kontrolle geht verloren. → Das vordere Knie in Richtung der Zehen führen. Ohne Band aufsteigen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst sicher ohne Band aufsteigen und nie von der Box springen.
Prerequisites: Stoppsignal verstehen. Erst sicher ohne Band aufsteigen und nie von der Box springen.
Fallback: Ohne Band aufsteigen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Low step-up with a mini band above the knees
Summary: Stabilise knee alignment on a step
Purpose: Stabilise knee alignment on a step
Setup: With a checked light mini band above both knees plant the whole right foot on a fixed low box.
Starting position: With a checked light mini band above both knees plant the whole right foot on a fixed low box.
Ordered execution: 1. With a checked light mini band above both knees plant the whole right foot on a fixed low box.
2. Rise through the right foot and place the left foot beside it with control.
3. Step back down left first then right and change sides.
Finish and reset: Step back down left first then right and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track the leading knee towards the toes; Master unbanded steps first and never jump off the box
Quality criteria: Track the leading knee towards the toes. Master unbanded steps first and never jump off the box.
Common mistakes and corrections: Control is lost. → Track the leading knee towards the toes. Step up without the band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master unbanded steps first and never jump off the box.
Prerequisites: Understand the stop signal. Master unbanded steps first and never jump off the box.
Fallback: Step up without the band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Loop around thighs. Low fixed step under one foot then both.'),
  ('named/willow/loopback-v1.png','b9622131d56cb4e81ed4f82588b103863819b7396e65bb3b0472845649ccd904',2172,724,'band bent-over hip extension','0980','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b6697bd6-797e-480b-93ef-1f1d0f0cbfd4

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Hüfte / Hips

Movement patterns: Balancieren / Balance, Hüftbeuge / Hinge

German exercise reference
Name: Hüftstreckung am Wandstütz mit Miniband
Summary: Ein Bein bei stabilem Becken nach hinten führen
Purpose: Ein Bein bei stabilem Becken nach hinten führen
Setup: Mit einem geprüften leichten Miniband oberhalb der Knie beide Hände gegen die Wand legen und leicht vorlehnen.
Starting position: Mit einem geprüften leichten Miniband oberhalb der Knie beide Hände gegen die Wand legen und leicht vorlehnen.
Ordered execution: 1. Mit einem geprüften leichten Miniband oberhalb der Knie beide Hände gegen die Wand legen und leicht vorlehnen.
2. Das rechte Bein ein kleines Stück nach hinten führen und das linke Knie locker lassen.
3. Rechts neben links aufsetzen und die Seite wechseln.
Finish and reset: Rechts neben links aufsetzen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken nach vorn ausrichten; Nur mit sicherem Wandstütz und ohne Hohlkreuz üben
Quality criteria: Das Becken nach vorn ausrichten. Nur mit sicherem Wandstütz und ohne Hohlkreuz üben.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken nach vorn ausrichten. Mit der Fußspitze nach hinten tippen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit sicherem Wandstütz und ohne Hohlkreuz üben.
Prerequisites: Stoppsignal verstehen. Nur mit sicherem Wandstütz und ohne Hohlkreuz üben.
Fallback: Mit der Fußspitze nach hinten tippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall-supported mini band hip extension
Summary: Move one leg back with the pelvis steady
Purpose: Move one leg back with the pelvis steady
Setup: Wear a checked light mini band above the knees, place both hands on the wall and lean slightly forward.
Starting position: Wear a checked light mini band above the knees, place both hands on the wall and lean slightly forward.
Ordered execution: 1. Wear a checked light mini band above the knees, place both hands on the wall and lean slightly forward.
2. Reach the right leg back a short way with the left knee soft.
3. Place the right foot beside the left and change sides.
Finish and reset: Place the right foot beside the left and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips facing forward; Maintain steady wall support without arching the back
Quality criteria: Keep hips facing forward. Maintain steady wall support without arching the back.
Common mistakes and corrections: Control is lost. → Keep hips facing forward. Tap toes back.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Maintain steady wall support without arching the back.
Prerequisites: Understand the stop signal. Maintain steady wall support without arching the back.
Fallback: Tap toes back
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both hands on wall, loop ABOVE knees, one leg extended backwards.'),
  ('named/willow/wallstride-v1.png','d92bcff1f278ac9004e2346012b05629b69df275e5717f52ae4e0e57365647d2',2172,724,'band one arm single leg split squat','0987','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 15c3d747-3832-494f-b488-a75df22e8547

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings, secondary: Hüfte / Hips

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Kniebeuge im Schrittstand mit Miniband und Handstütz
Summary: Das vordere Knie gegen den Bandzug führen
Purpose: Das vordere Knie gegen den Bandzug führen
Setup: Mit geprüftem leichtem Miniband oberhalb der Knie seitlich an eine Wand stellen, eine Hand anlegen und rechts einen kurzen Schritt vorgehen.
Starting position: Mit geprüftem leichtem Miniband oberhalb der Knie seitlich an eine Wand stellen, eine Hand anlegen und rechts einen kurzen Schritt vorgehen.
Ordered execution: 1. Mit geprüftem leichtem Miniband oberhalb der Knie seitlich an eine Wand stellen, eine Hand anlegen und rechts einen kurzen Schritt vorgehen.
2. Beide Knie wenig beugen und die rechte Fußsohle ganz am Boden lassen.
3. Mit beiden Beinen hochdrücken und die Seite erst im sicheren Stand wechseln.
Finish and reset: Mit beiden Beinen hochdrücken und die Seite erst im sicheren Stand wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das vordere Knie nicht nach innen fallen lassen; Nur nach sicherem Schrittstand ohne Band und mit durchgehendem Handkontakt üben
Quality criteria: Das vordere Knie nicht nach innen fallen lassen. Nur nach sicherem Schrittstand ohne Band und mit durchgehendem Handkontakt üben.
Common mistakes and corrections: Kontrolle geht verloren. → Das vordere Knie nicht nach innen fallen lassen. Das Band weglassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Schrittstand ohne Band und mit durchgehendem Handkontakt üben.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Schrittstand ohne Band und mit durchgehendem Handkontakt üben.
Fallback: Das Band weglassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall-supported mini band split squat
Summary: Guide the front knee against the band pull
Purpose: Guide the front knee against the band pull
Setup: With a checked light mini band above the knees stand beside a wall, touch it with one hand and step the right foot slightly forward.
Starting position: With a checked light mini band above the knees stand beside a wall, touch it with one hand and step the right foot slightly forward.
Ordered execution: 1. With a checked light mini band above the knees stand beside a wall, touch it with one hand and step the right foot slightly forward.
2. Bend both knees a little with the whole right foot grounded.
3. Push up through both legs and change sides only once steady.
Finish and reset: Push up through both legs and change sides only once steady.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the front knee from drifting inward; Master unbanded split stance first and maintain wall contact
Quality criteria: Keep the front knee from drifting inward. Master unbanded split stance first and maintain wall contact.
Common mistakes and corrections: Control is lost. → Keep the front knee from drifting inward. Leave the band off.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master unbanded split stance first and maintain wall contact.
Prerequisites: Understand the stop signal. Master unbanded split stance first and maintain wall contact.
Fallback: Leave the band off
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One hand on wall, loop on thighs. Short split stance.'),
  ('named/willow/bandstride-v1.png','809077fe35b50e71543a8c46b34abaf4b467b96044c626ba89094329378e3368',2172,724,'band single leg split squat','1001','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7b0bf456-f635-4b3b-aeba-92b1c2ba550f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Rumpf stabilisieren / Brace, Ausfallschritt / Lunge

German exercise reference
Name: Kniebeuge im Schrittstand mit Band unter dem vorderen Fuß
Summary: Die Beine beim Aufrichten gegen leichten Zug strecken
Purpose: Die Beine beim Aufrichten gegen leichten Zug strecken
Setup: Im kurzen Schrittstand ein geprüftes langes Band unter dem ganzen rechten Mittelfuß sichern und je ein Ende seitlich festhalten.
Starting position: Im kurzen Schrittstand ein geprüftes langes Band unter dem ganzen rechten Mittelfuß sichern und je ein Ende seitlich festhalten.
Ordered execution: 1. Im kurzen Schrittstand ein geprüftes langes Band unter dem ganzen rechten Mittelfuß sichern und je ein Ende seitlich festhalten.
2. Beide Knie etwas beugen, die rechte Sohle bleibt am Boden und die Hände bleiben an den Hüften.
3. Beide Beine langsam strecken und das Band vor dem Seitenwechsel vollständig entspannen.
Finish and reset: Beide Beine langsam strecken und das Band vor dem Seitenwechsel vollständig entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern auf gleicher Höhe lassen; Bei rutschendem Band sofort stoppen und den Fuß erst nach Entlastung bewegen
Quality criteria: Die Schultern auf gleicher Höhe lassen. Bei rutschendem Band sofort stoppen und den Fuß erst nach Entlastung bewegen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern auf gleicher Höhe lassen. Ohne Band üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Bei rutschendem Band sofort stoppen und den Fuß erst nach Entlastung bewegen.
Prerequisites: Stoppsignal verstehen. Bei rutschendem Band sofort stoppen und den Fuß erst nach Entlastung bewegen.
Fallback: Ohne Band üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Split squat with band beneath the front foot
Summary: Extend both legs against light resistance
Purpose: Extend both legs against light resistance
Setup: Take a short split stance, secure a checked long band beneath the right midfoot and grip one end at each side.
Starting position: Take a short split stance, secure a checked long band beneath the right midfoot and grip one end at each side.
Ordered execution: 1. Take a short split stance, secure a checked long band beneath the right midfoot and grip one end at each side.
2. Bend both knees slightly with right sole planted and hands by hips.
3. Slowly straighten both legs and release all tension before switching sides.
Finish and reset: Slowly straighten both legs and release all tension before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders level; Stop for slipping and move the foot only after releasing tension
Quality criteria: Keep shoulders level. Stop for slipping and move the foot only after releasing tension.
Common mistakes and corrections: Control is lost. → Keep shoulders level. Practise without the band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Stop for slipping and move the foot only after releasing tension.
Prerequisites: Understand the stop signal. Stop for slipping and move the foot only after releasing tension.
Fallback: Practise without the band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Long elastic band passes UNDER front foot; one end gripped by each hand at hip level.'),
  ('named/willow/heelone-v1.png','37759106668332b37f19157e5c57fec2bc1172518ed832c8201a91a72d399cf4',2172,724,'band single leg calf raise','0999','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f7dc5f68-bdc6-4db2-9b8b-d9401698528b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Einseitiges Fersenheben mit Miniband und Wandhilfe
Summary: Den Fußdruck beim Fersenheben auf einem Bein halten
Purpose: Den Fußdruck beim Fersenheben auf einem Bein halten
Setup: Mit geprüftem Miniband oberhalb der Knie an der Wand abstützen, auf das linke Bein verlagern und den rechten Fuß wenig seitlich abheben.
Starting position: Mit geprüftem Miniband oberhalb der Knie an der Wand abstützen, auf das linke Bein verlagern und den rechten Fuß wenig seitlich abheben.
Ordered execution: 1. Mit geprüftem Miniband oberhalb der Knie an der Wand abstützen, auf das linke Bein verlagern und den rechten Fuß wenig seitlich abheben.
2. Die linke Ferse langsam heben und das rechte Bein ruhig halten.
3. Die Ferse absenken, beide Füße aufstellen und die Seite wechseln.
Finish and reset: Die Ferse absenken, beide Füße aufstellen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Druck über den ganzen Vorfuß verteilen; Erst nach sicherem Fersenheben ohne Band und mit beiden Händen an der Wand üben
Quality criteria: Den Druck über den ganzen Vorfuß verteilen. Erst nach sicherem Fersenheben ohne Band und mit beiden Händen an der Wand üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Druck über den ganzen Vorfuß verteilen. Beide Füße aufstellen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Fersenheben ohne Band und mit beiden Händen an der Wand üben.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Fersenheben ohne Band und mit beiden Händen an der Wand üben.
Fallback: Beide Füße aufstellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single heel raise with mini band and wall support
Summary: Maintain even forefoot pressure on one leg
Purpose: Maintain even forefoot pressure on one leg
Setup: With a checked mini band above the knees brace both hands on the wall, shift left and lift the right foot a little sideways.
Starting position: With a checked mini band above the knees brace both hands on the wall, shift left and lift the right foot a little sideways.
Ordered execution: 1. With a checked mini band above the knees brace both hands on the wall, shift left and lift the right foot a little sideways.
2. Raise the left heel slowly while keeping the right leg still.
3. Lower the heel, plant both feet and change sides.
Finish and reset: Lower the heel, plant both feet and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Share pressure across the forefoot; Master heel raises without a band first and keep both hands on the wall
Quality criteria: Share pressure across the forefoot. Master heel raises without a band first and keep both hands on the wall.
Common mistakes and corrections: Control is lost. → Share pressure across the forefoot. Plant both feet.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master heel raises without a band first and keep both hands on the wall.
Prerequisites: Understand the stop signal. Master heel raises without a band first and keep both hands on the wall.
Fallback: Plant both feet
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Rear three-quarter view. Both hands on wall. Loop on thighs. Left heel rises off ground and right foot stays free.'),
  ('named/willow/heeltwo-v1.png','23c2cded8cccd8eb490b4215fc08a1184f91cbeae6050e851918a9377786dde1',2172,724,'band two legs calf raise - (band under both legs) v. 2','1369','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c3cde58d-8880-4f49-941a-b228b5844b55

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Beidbeiniges Fersenheben mit Miniband über den Knien
Summary: Die Knie beim Hochdrücken auf die Vorfüße parallel halten
Purpose: Die Knie beim Hochdrücken auf die Vorfüße parallel halten
Setup: Hüftbreit stehen und ein geprüftes leichtes Miniband oberhalb der Knie leicht spannen.
Starting position: Hüftbreit stehen und ein geprüftes leichtes Miniband oberhalb der Knie leicht spannen.
Ordered execution: 1. Hüftbreit stehen und ein geprüftes leichtes Miniband oberhalb der Knie leicht spannen.
2. Beide Fersen gleichmäßig anheben, die Knie zeigen weiter nach vorn.
3. Die Fersen langsam aufstellen und das Band entspannt abnehmen.
Finish and reset: Die Fersen langsam aufstellen und das Band entspannt abnehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide großen Zehen am Boden lassen; Nur bei sicherem Stand und ohne Band unter den Fußsohlen üben
Quality criteria: Beide großen Zehen am Boden lassen. Nur bei sicherem Stand und ohne Band unter den Fußsohlen üben.
Common mistakes and corrections: Kontrolle geht verloren. → Beide großen Zehen am Boden lassen. Ohne Band an einer Wand abstützen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem Stand und ohne Band unter den Fußsohlen üben.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem Stand und ohne Band unter den Fußsohlen üben.
Fallback: Ohne Band an einer Wand abstützen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Double heel raise with a mini band above the knees
Summary: Keep knees parallel when rising onto the forefeet
Purpose: Keep knees parallel when rising onto the forefeet
Setup: Stand hip-width apart with a checked light mini band gently stretched above the knees.
Starting position: Stand hip-width apart with a checked light mini band gently stretched above the knees.
Ordered execution: 1. Stand hip-width apart with a checked light mini band gently stretched above the knees.
2. Lift both heels evenly with knees still pointing forward.
3. Lower the heels slowly and remove the slack band.
Finish and reset: Lower the heels slowly and remove the slack band.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both big toes grounded; Require steady balance and keep the band away from the soles
Quality criteria: Keep both big toes grounded. Require steady balance and keep the band away from the soles.
Common mistakes and corrections: Control is lost. → Keep both big toes grounded. Use wall support without the band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require steady balance and keep the band away from the soles.
Prerequisites: Understand the stop signal. Require steady balance and keep the band away from the soles.
Fallback: Use wall support without the band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both heels rise together. Orange loop around thighs, above knees.'),
  ('named/willow/legband-v1.png','02950e96a8c347c0072dc15a3ed148e904b11f6286d24453b294d8c0ab596aac',2172,724,'resistance band leg extension','3007','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6846ed48-f999-4340-9606-5fea0b78d2f8

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Kniestreckung im Sitz mit Miniband um die Unterschenkel
Summary: Den vorderen Oberschenkel beim Strecken einsetzen
Purpose: Den vorderen Oberschenkel beim Strecken einsetzen
Setup: Auf einer festen Box sitzen und ein geprüftes leichtes Miniband knapp oberhalb der Sprunggelenke anlegen, beide Füße aufstellen.
Starting position: Auf einer festen Box sitzen und ein geprüftes leichtes Miniband knapp oberhalb der Sprunggelenke anlegen, beide Füße aufstellen.
Ordered execution: 1. Auf einer festen Box sitzen und ein geprüftes leichtes Miniband knapp oberhalb der Sprunggelenke anlegen, beide Füße aufstellen.
2. Den linken Fuß fest stehen lassen und das rechte Knie ein Stück gegen den Bandzug strecken.
3. Den rechten Fuß kontrolliert zurückstellen und das Bein wechseln.
Finish and reset: Den rechten Fuß kontrolliert zurückstellen und das Bein wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberschenkel auf der Box liegen lassen; Das Band bleibt oberhalb der Knöchel und das Knie bleibt weich
Quality criteria: Die Oberschenkel auf der Box liegen lassen. Das Band bleibt oberhalb der Knöchel und das Knie bleibt weich.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberschenkel auf der Box liegen lassen. Ohne Band strecken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Band bleibt oberhalb der Knöchel und das Knie bleibt weich.
Prerequisites: Stoppsignal verstehen. Das Band bleibt oberhalb der Knöchel und das Knie bleibt weich.
Fallback: Ohne Band strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated knee extension with a mini band around the lower legs
Summary: Use the front thigh to extend the knee
Purpose: Use the front thigh to extend the knee
Setup: Sit on a solid box with a checked light mini band just above both ankles and both feet planted.
Starting position: Sit on a solid box with a checked light mini band just above both ankles and both feet planted.
Ordered execution: 1. Sit on a solid box with a checked light mini band just above both ankles and both feet planted.
2. Keep the left foot firmly down and partially straighten the right knee against the band.
3. Return the right foot to the ground with control and switch legs.
Finish and reset: Return the right foot to the ground with control and switch legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest both thighs on the box; Keep the loop above the ankles and the knee soft
Quality criteria: Rest both thighs on the box. Keep the loop above the ankles and the knee soft.
Common mistakes and corrections: Control is lost. → Rest both thighs on the box. Extend without the band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep the loop above the ankles and the knee soft.
Prerequisites: Understand the stop signal. Keep the loop above the ankles and the knee soft.
Fallback: Extend without the band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated throughout. Bright mini band joining lower legs just above ankles. One foot stays down.'),
  ('named/willow/lowhinge-v1.png','8f5690f27b18fd4ec8649d2bd56885f2f1d0a81c4e5df819e8eeea2670c5f556',2172,724,'band stiff leg deadlift','1009','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 89fdbf6b-6a25-46a3-9bef-426375c6843e

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Hüftbeuge mit tiefem Miniband um die Unterschenkel
Summary: Die Beinachse bei der Hüftbeuge halten
Purpose: Die Beinachse bei der Hüftbeuge halten
Setup: Mit einem geprüften leichten Miniband oberhalb der Sprunggelenke hüftbreit stehen und die Hände an die Hüften legen.
Starting position: Mit einem geprüften leichten Miniband oberhalb der Sprunggelenke hüftbreit stehen und die Hände an die Hüften legen.
Ordered execution: 1. Mit einem geprüften leichten Miniband oberhalb der Sprunggelenke hüftbreit stehen und die Hände an die Hüften legen.
2. Bei weichen Knien die Hüfte nach hinten führen und den Oberkörper mit langem Rücken leicht vornehmen.
3. Die Hüfte langsam strecken und das Band im sicheren Stand entspannen.
Finish and reset: Die Hüfte langsam strecken und das Band im sicheren Stand entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße parallel halten; Die Füße bleiben stehen und das Band berührt die Schuhe nicht
Quality criteria: Die Füße parallel halten. Die Füße bleiben stehen und das Band berührt die Schuhe nicht.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße parallel halten. Ohne Band beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Füße bleiben stehen und das Band berührt die Schuhe nicht.
Prerequisites: Stoppsignal verstehen. Die Füße bleiben stehen und das Band berührt die Schuhe nicht.
Fallback: Ohne Band beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hip hinge with a low mini band around the shins
Summary: Stabilise leg alignment in a hip hinge
Purpose: Stabilise leg alignment in a hip hinge
Setup: Stand hip-width with a checked light mini band above the ankles and hands on hips.
Starting position: Stand hip-width with a checked light mini band above the ankles and hands on hips.
Ordered execution: 1. Stand hip-width with a checked light mini band above the ankles and hands on hips.
2. With soft knees send hips back and tip the torso slightly forward with a long spine.
3. Extend hips slowly and relax the band once steady.
Finish and reset: Extend hips slowly and relax the band once steady.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep feet parallel; Keep both feet planted and the loop clear of shoes
Quality criteria: Keep feet parallel. Keep both feet planted and the loop clear of shoes.
Common mistakes and corrections: Control is lost. → Keep feet parallel. Hinge without the band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both feet planted and the loop clear of shoes.
Prerequisites: Understand the stop signal. Keep both feet planted and the loop clear of shoes.
Fallback: Hinge without the band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Loop only around lower shins. Hands on hips. No band in hands.'),
  ('named/willow/loophinge-v1.png','a11a2e0539f6a88348df808caffa880fffbe834831c156e90d62137bc3859788',2149,732,'band straight back stiff leg deadlift','1023','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 22554041-4882-4101-b23d-b32c3641d6da

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Hüfte / Hips

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Hüftbeuge mit Miniband über den Knien
Summary: Den Kniedruck beim Zurückschieben der Hüfte kontrollieren
Purpose: Den Kniedruck beim Zurückschieben der Hüfte kontrollieren
Setup: Ein geprüftes Miniband oberhalb der Knie anlegen, hüftbreit stehen und die Hände an die Oberschenkel legen.
Starting position: Ein geprüftes Miniband oberhalb der Knie anlegen, hüftbreit stehen und die Hände an die Oberschenkel legen.
Ordered execution: 1. Ein geprüftes Miniband oberhalb der Knie anlegen, hüftbreit stehen und die Hände an die Oberschenkel legen.
2. Die Hüfte zurückschieben und beide Hände über die Oberschenkel bis kurz vor die Knie führen.
3. Mit ruhigem Rücken die Hüfte strecken und wieder aufrecht stehen.
Finish and reset: Mit ruhigem Rücken die Hüfte strecken und wieder aufrecht stehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie in Richtung der Zehen führen; Das Band bleibt über den Knien und die Füße bleiben flach aufgesetzt
Quality criteria: Die Knie in Richtung der Zehen führen. Das Band bleibt über den Knien und die Füße bleiben flach aufgesetzt.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie in Richtung der Zehen führen. Ohne Band üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Band bleibt über den Knien und die Füße bleiben flach aufgesetzt.
Prerequisites: Stoppsignal verstehen. Das Band bleibt über den Knien und die Füße bleiben flach aufgesetzt.
Fallback: Ohne Band üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hip hinge with a mini band above the knees
Summary: Control knee pressure while sending the hips back
Purpose: Control knee pressure while sending the hips back
Setup: Wear a checked mini band above the knees, stand hip-width apart and rest hands on the thighs.
Starting position: Wear a checked mini band above the knees, stand hip-width apart and rest hands on the thighs.
Ordered execution: 1. Wear a checked mini band above the knees, stand hip-width apart and rest hands on the thighs.
2. Send hips back and slide both hands down the thighs to just above the knees.
3. Keep the spine steady and extend the hips to stand tall.
Finish and reset: Keep the spine steady and extend the hips to stand tall.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees towards the toes; Keep the loop above the knees and both feet flat
Quality criteria: Track knees towards the toes. Keep the loop above the knees and both feet flat.
Common mistakes and corrections: Control is lost. → Track knees towards the toes. Practise without the band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep the loop above the knees and both feet flat.
Prerequisites: Understand the stop signal. Keep the loop above the knees and both feet flat.
Fallback: Practise without the band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Bright loop on thighs above knees only, never held. Hands travel on thighs.'),
  ('named/willow/pausehinge-v1.png','a7e189522938466730d0d7b9abe50957cda7561c8fd97881ceb08213ac0df41f',2172,724,'fast band straight leg deadlift','1010','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 395f0387-22b7-43f7-9dd3-de292859f6c7

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Bandkreuzheben mit kurzem Halt an den Knien
Summary: Die Hüftbeuge unter leichtem Bandzug bremsen
Purpose: Die Hüftbeuge unter leichtem Bandzug bremsen
Setup: Ein geprüftes langes Band mittig unter beiden Mittelfüßen sichern und die Enden vor den Oberschenkeln greifen.
Starting position: Ein geprüftes langes Band mittig unter beiden Mittelfüßen sichern und die Enden vor den Oberschenkeln greifen.
Ordered execution: 1. Ein geprüftes langes Band mittig unter beiden Mittelfüßen sichern und die Enden vor den Oberschenkeln greifen.
2. Die Hüfte nach hinten führen und die Hände bei weichen Knien knapp oberhalb der Knie kurz halten.
3. Aus der Hüfte aufrichten und das Band vor dem Aussteigen entspannen.
Finish and reset: Aus der Hüfte aufrichten und das Band vor dem Aussteigen entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Arme lang lassen; Erst nach sicherer Hüftbeuge ohne Band üben und die Spannung nie ruckartig lösen
Quality criteria: Die Arme lang lassen. Erst nach sicherer Hüftbeuge ohne Band üben und die Spannung nie ruckartig lösen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Arme lang lassen. Die Vorneigung verkleinern.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherer Hüftbeuge ohne Band üben und die Spannung nie ruckartig lösen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherer Hüftbeuge ohne Band üben und die Spannung nie ruckartig lösen.
Fallback: Die Vorneigung verkleinern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Band deadlift with a pause near the knees
Summary: Brake a hinge under light band resistance
Purpose: Brake a hinge under light band resistance
Setup: Secure a checked long band under both midfeet and hold the ends in front of the thighs.
Starting position: Secure a checked long band under both midfeet and hold the ends in front of the thighs.
Ordered execution: 1. Secure a checked long band under both midfeet and hold the ends in front of the thighs.
2. Send hips back with soft knees and pause with hands just above the knees.
3. Extend the hips to stand and relax the band before stepping off it.
Finish and reset: Extend the hips to stand and relax the band before stepping off it.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep arms long; Master unbanded hinges first and never release tension abruptly
Quality criteria: Keep arms long. Master unbanded hinges first and never release tension abruptly.
Common mistakes and corrections: Control is lost. → Keep arms long. Use a smaller hinge.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master unbanded hinges first and never release tension abruptly.
Prerequisites: Understand the stop signal. Master unbanded hinges first and never release tension abruptly.
Fallback: Use a smaller hinge
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Long band anchored by BOTH shoes, both ends in hands. Arms straight.'),
  ('named/willow/through-v1.png','db064668a90533173833dcb946bebb8556888b09ee272ba3a542da77368eaed8',2172,724,'band pull through','0991','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b95c2505-79bc-4ce0-a80a-d66b0ab5a5bb

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Geprüfter Bandanker / Load-rated band anchor (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Hüftstreckung mit tiefem Bandzug zwischen den Beinen
Summary: Die Hüfte gegen Zug von hinten strecken
Purpose: Die Hüfte gegen Zug von hinten strecken
Setup: Mit dem Rücken zum geprüften tiefen Anker über dem leichten Band stehen und beide Enden zwischen den Beinen greifen.
Starting position: Mit dem Rücken zum geprüften tiefen Anker über dem leichten Band stehen und beide Enden zwischen den Beinen greifen.
Ordered execution: 1. Mit dem Rücken zum geprüften tiefen Anker über dem leichten Band stehen und beide Enden zwischen den Beinen greifen.
2. Die Knie leicht beugen und die Hüfte nach hinten führen, die Arme folgen mit langem Rücken.
3. Die Hüfte strecken, den Zug langsam entlasten und erst dann loslassen.
Finish and reset: Die Hüfte strecken, den Zug langsam entlasten und erst dann loslassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf in der Körperlinie halten; Nur mit geprüftem Band und belastbarem Anker außerhalb von Laufwegen üben
Quality criteria: Den Kopf in der Körperlinie halten. Nur mit geprüftem Band und belastbarem Anker außerhalb von Laufwegen üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf in der Körperlinie halten. Die Hüftbeuge ohne Band üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit geprüftem Band und belastbarem Anker außerhalb von Laufwegen üben.
Prerequisites: Stoppsignal verstehen. Nur mit geprüftem Band und belastbarem Anker außerhalb von Laufwegen üben.
Fallback: Die Hüftbeuge ohne Band üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Low anchored band pull-through
Summary: Extend the hips against a pull from behind
Purpose: Extend the hips against a pull from behind
Setup: Stand astride a light band facing away from a checked low anchor and grip both ends between the legs.
Starting position: Stand astride a light band facing away from a checked low anchor and grip both ends between the legs.
Ordered execution: 1. Stand astride a light band facing away from a checked low anchor and grip both ends between the legs.
2. Bend knees slightly and move hips back, letting the arms follow with the spine long.
3. Extend the hips, ease off tension slowly and only then let go.
Finish and reset: Extend the hips, ease off tension slowly and only then let go.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep head in line; Use an inspected band and rated anchor away from traffic
Quality criteria: Keep head in line. Use an inspected band and rated anchor away from traffic.
Common mistakes and corrections: Control is lost. → Keep head in line. Hinge without the band.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use an inspected band and rated anchor away from traffic.
Prerequisites: Understand the stop signal. Use an inspected band and rated anchor away from traffic.
Fallback: Hinge without the band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Strict side view, band coming from a single low fixed anchor BEHIND the person and running between thighs to hands.'),
  ('named/willow/squatrow-v1.png','0f90544a3872679b46a05872905e719d5d0c0f37c74ca2e965c2de0fc899215c',2172,724,'band squat row','1003','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1d2169ad-5389-4978-ad5a-11fbc86e06bf

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Geprüfter Bandanker / Load-rated band anchor (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Latissimus / Lats, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull, Kniebeuge / Squat

German exercise reference
Name: Kleine Kniebeuge mit anschließendem Bandrudern
Summary: Beinbeugung und Zug nacheinander koordinieren
Purpose: Beinbeugung und Zug nacheinander koordinieren
Setup: Zu einem geprüften Anker auf Hüfthöhe schauen, die Enden des leichten Bandes fassen und hüftbreit stehen.
Starting position: Zu einem geprüften Anker auf Hüfthöhe schauen, die Enden des leichten Bandes fassen und hüftbreit stehen.
Ordered execution: 1. Zu einem geprüften Anker auf Hüfthöhe schauen, die Enden des leichten Bandes fassen und hüftbreit stehen.
2. Eine kleine Kniebeuge einnehmen und dann beide Ellenbogen an den Rippen vorbeiziehen.
3. Erst die Arme kontrolliert strecken, dann aufstehen und das Band entspannen.
Finish and reset: Erst die Arme kontrolliert strecken, dann aufstehen und das Band entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Brust angehoben lassen; Erst nach sicherer Kniebeuge und mit festem Anker und geprüftem Band üben
Quality criteria: Die Brust angehoben lassen. Erst nach sicherer Kniebeuge und mit festem Anker und geprüftem Band üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Brust angehoben lassen. Das Rudern im Stand ausführen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherer Kniebeuge und mit festem Anker und geprüftem Band üben.
Prerequisites: Stoppsignal verstehen. Erst nach sicherer Kniebeuge und mit festem Anker und geprüftem Band üben.
Fallback: Das Rudern im Stand ausführen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow squat followed by a band row
Summary: Coordinate a knee bend followed by a pull
Purpose: Coordinate a knee bend followed by a pull
Setup: Face a checked hip-height anchor, hold the ends of the light band and stand hip-width apart.
Starting position: Face a checked hip-height anchor, hold the ends of the light band and stand hip-width apart.
Ordered execution: 1. Face a checked hip-height anchor, hold the ends of the light band and stand hip-width apart.
2. Settle into a shallow squat and then pull both elbows past the ribs.
3. Extend arms under control first, then stand and slacken the band.
Finish and reset: Extend arms under control first, then stand and slacken the band.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest lifted; Master the squat and use a fixed anchor and inspected band
Quality criteria: Keep the chest lifted. Master the squat and use a fixed anchor and inspected band.
Common mistakes and corrections: Control is lost. → Keep the chest lifted. Row while standing.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master the squat and use a fixed anchor and inspected band.
Prerequisites: Understand the stop signal. Master the squat and use a fixed anchor and inspected band.
Fallback: Row while standing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Single horizontal band doubled between fixed post ahead and both hands. Centre shows shallow squat and row, elbows back.'),
  ('named/willow/pullclose-v1.png','e3e18035df548b0c40e2d53c83244e98b901015bb1f8faffa11fb43939b02c62',2172,724,'band close-grip pulldown','0974','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0ddea0c6-127f-4ca4-bfe2-72cae4eb8b58

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Geprüfter Bandanker / Load-rated band anchor (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Bandzug von oben im engen Untergriff
Summary: Die Ellenbogen dicht am Körper nach unten führen
Purpose: Die Ellenbogen dicht am Körper nach unten führen
Setup: Im Schrittstand zu einem geprüften hohen Bandanker schauen und beide Bandenden schulterbreit mit den Handflächen nach oben fassen.
Starting position: Im Schrittstand zu einem geprüften hohen Bandanker schauen und beide Bandenden schulterbreit mit den Handflächen nach oben fassen.
Ordered execution: 1. Im Schrittstand zu einem geprüften hohen Bandanker schauen und beide Bandenden schulterbreit mit den Handflächen nach oben fassen.
2. Die Ellenbogen seitlich zu den Rippen ziehen und die Hände vor der Brust halten.
3. Die Arme langsam schräg nach vorn oben führen und vor dem Loslassen zum Anker treten.
Finish and reset: Die Arme langsam schräg nach vorn oben führen und vor dem Loslassen zum Anker treten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Brustkorb ruhig halten; Nur ein geprüftes leichtes Band verwenden und die Zugbahn vor dem Gesicht freihalten
Quality criteria: Den Brustkorb ruhig halten. Nur ein geprüftes leichtes Band verwenden und die Zugbahn vor dem Gesicht freihalten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Brustkorb ruhig halten. Den Zugweg verkürzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur ein geprüftes leichtes Band verwenden und die Zugbahn vor dem Gesicht freihalten.
Prerequisites: Stoppsignal verstehen. Nur ein geprüftes leichtes Band verwenden und die Zugbahn vor dem Gesicht freihalten.
Fallback: Den Zugweg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing close underhand band pulldown
Summary: Pull the elbows down close to the torso
Purpose: Pull the elbows down close to the torso
Setup: Face a checked high anchor in a staggered stance and take both band ends shoulder-width apart with palms up.
Starting position: Face a checked high anchor in a staggered stance and take both band ends shoulder-width apart with palms up.
Ordered execution: 1. Face a checked high anchor in a staggered stance and take both band ends shoulder-width apart with palms up.
2. Draw the elbows down to the ribs with hands in front of the chest.
3. Guide the arms forward and up slowly and step towards the anchor before letting go.
Finish and reset: Guide the arms forward and up slowly and step towards the anchor before letting go.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the rib cage steady; Use a checked light band and keep its path clear of the face
Quality criteria: Keep the rib cage steady. Use a checked light band and keep its path clear of the face.
Common mistakes and corrections: Control is lost. → Keep the rib cage steady. Shorten the pull.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a checked light band and keep its path clear of the face.
Prerequisites: Understand the stop signal. Use a checked light band and keep its path clear of the face.
Fallback: Shorten the pull
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing palms UP, hands shoulder-width. Single high fixed anchor well ahead of body, orange band to both hands.'),
  ('named/willow/pullwide-v1.png','e3370e1237cb0d9bfd7a8c5d6736aeaea8da4c04278a4c9da2b4bf52cd624f2b',2172,724,'band underhand pulldown','0I5fUyn','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 901a3de4-8abf-458d-ac02-2ecf5bb05533

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Geprüfter Bandanker / Load-rated band anchor (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Bandzug von oben im breiteren Untergriff
Summary: Den Rücken beim Zug mit etwas weiterem Griff stabilisieren
Purpose: Den Rücken beim Zug mit etwas weiterem Griff stabilisieren
Setup: Mit leicht versetzten Füßen vor einem geprüften hohen Bandanker stehen und beide Enden etwas weiter als schulterbreit im Untergriff fassen.
Starting position: Mit leicht versetzten Füßen vor einem geprüften hohen Bandanker stehen und beide Enden etwas weiter als schulterbreit im Untergriff fassen.
Ordered execution: 1. Mit leicht versetzten Füßen vor einem geprüften hohen Bandanker stehen und beide Enden etwas weiter als schulterbreit im Untergriff fassen.
2. Die Ellenbogen nach unten ziehen und die Hände außen vor der Brust stoppen.
3. Beide Arme langsam schräg nach vorn oben führen und die Spannung vor dem Lösen abbauen.
Finish and reset: Beide Arme langsam schräg nach vorn oben führen und die Spannung vor dem Lösen abbauen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke gerade halten; Nur mit geprüftem Band und schmerzfreiem Griff ziehen und das Gesicht aus der Zugbahn halten
Quality criteria: Die Handgelenke gerade halten. Nur mit geprüftem Band und schmerzfreiem Griff ziehen und das Gesicht aus der Zugbahn halten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke gerade halten. Den Griff etwas verengen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit geprüftem Band und schmerzfreiem Griff ziehen und das Gesicht aus der Zugbahn halten.
Prerequisites: Stoppsignal verstehen. Nur mit geprüftem Band und schmerzfreiem Griff ziehen und das Gesicht aus der Zugbahn halten.
Fallback: Den Griff etwas verengen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wider underhand band pulldown
Summary: Stabilise the back during a wider pull
Purpose: Stabilise the back during a wider pull
Setup: Stand with feet staggered facing a checked high anchor and grip the ends slightly wider than shoulder-width with palms up.
Starting position: Stand with feet staggered facing a checked high anchor and grip the ends slightly wider than shoulder-width with palms up.
Ordered execution: 1. Stand with feet staggered facing a checked high anchor and grip the ends slightly wider than shoulder-width with palms up.
2. Pull the elbows down and stop the hands just outside the chest.
3. Slowly guide both arms forward and up and remove tension before releasing.
Finish and reset: Slowly guide both arms forward and up and remove tension before releasing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Use a checked band and comfortable grip with the face clear of the line of pull
Quality criteria: Keep wrists straight. Use a checked band and comfortable grip with the face clear of the line of pull.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Narrow the grip a little.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a checked band and comfortable grip with the face clear of the line of pull.
Prerequisites: Understand the stop signal. Use a checked band and comfortable grip with the face clear of the line of pull.
Fallback: Narrow the grip a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing wide palms UP grip. Orange band from fixed high point in front to each hand. Elbows down in middle.'),
  ('named/willow/pullseat-v1.png','622d172713a7a4841ef1ec40b5966e590c95a03542f7667f1084dec161fd2607',2149,732,'band fixed back close grip pulldown','3117','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2d8ec602-8e0e-4f6e-8841-efcd73f2c5b9

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Geprüfter Bandanker / Load-rated band anchor (quantity 1), Box / Kasten / Box (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Enger Bandzug von oben im aufrechten Sitz
Summary: Den Rücken beim Zug im Sitz ruhig halten
Purpose: Den Rücken beim Zug im Sitz ruhig halten
Setup: Auf einer festen Box vor einem geprüften hohen Anker sitzen, beide Füße aufstellen und die Bandenden eng mit einander zugewandten Handflächen greifen.
Starting position: Auf einer festen Box vor einem geprüften hohen Anker sitzen, beide Füße aufstellen und die Bandenden eng mit einander zugewandten Handflächen greifen.
Ordered execution: 1. Auf einer festen Box vor einem geprüften hohen Anker sitzen, beide Füße aufstellen und die Bandenden eng mit einander zugewandten Handflächen greifen.
2. Beide Ellenbogen zu den Flanken führen und mit den Händen vor dem Brustbein stoppen.
3. Die Arme langsam nach vorn oben strecken und das Band vor dem Loslassen entspannen.
Finish and reset: Die Arme langsam nach vorn oben strecken und das Band vor dem Loslassen entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße am Boden lassen; Das leichte Band prüfen und die Zugbahn mit Abstand vor dem Gesicht halten
Quality criteria: Die Füße am Boden lassen. Das leichte Band prüfen und die Zugbahn mit Abstand vor dem Gesicht halten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße am Boden lassen. Mit weniger Vorspannung beginnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das leichte Band prüfen und die Zugbahn mit Abstand vor dem Gesicht halten.
Prerequisites: Stoppsignal verstehen. Das leichte Band prüfen und die Zugbahn mit Abstand vor dem Gesicht halten.
Fallback: Mit weniger Vorspannung beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Upright seated close neutral band pulldown
Summary: Keep the torso steady while pulling from above
Purpose: Keep the torso steady while pulling from above
Setup: Sit on a solid box facing a checked high anchor with both feet planted and a narrow palms-in grip on the band ends.
Starting position: Sit on a solid box facing a checked high anchor with both feet planted and a narrow palms-in grip on the band ends.
Ordered execution: 1. Sit on a solid box facing a checked high anchor with both feet planted and a narrow palms-in grip on the band ends.
2. Draw both elbows to the sides and stop the hands in front of the sternum.
3. Extend the arms forward and up slowly and slacken the band before releasing.
Finish and reset: Extend the arms forward and up slowly and slacken the band before releasing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both feet down; Inspect the light band and keep its path well in front of the face
Quality criteria: Keep both feet down. Inspect the light band and keep its path well in front of the face.
Common mistakes and corrections: Control is lost. → Keep both feet down. Start with less tension.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Inspect the light band and keep its path well in front of the face.
Prerequisites: Understand the stop signal. Inspect the light band and keep its path well in front of the face.
Fallback: Start with less tension
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on low box, palms facing each other, close hands. Orange band from a single high point ahead down to both hands.'),
  ('named/willow/pulldown-v1.png','69033df5fb3f27cbf9f96ac7b3423f33b490e2e60b64494d8e90a3df952c03c0',2172,724,'band kneeling one arm pulldown','0983','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 48eb2feb-90e9-45ee-b602-def25e0496a4

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Geprüfter Bandanker / Load-rated band anchor (quantity 1), Matte / Mat (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Seitlicher Core / Obliques, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Einarmiger Bandzug von oben im Kniestand
Summary: Beim einseitigen Zug aufrecht bleiben
Purpose: Beim einseitigen Zug aufrecht bleiben
Setup: Auf einer Matte vor einem geprüften hohen Anker knien und das leichte Band mit der rechten Hand vor der rechten Schulter greifen.
Starting position: Auf einer Matte vor einem geprüften hohen Anker knien und das leichte Band mit der rechten Hand vor der rechten Schulter greifen.
Ordered execution: 1. Auf einer Matte vor einem geprüften hohen Anker knien und das leichte Band mit der rechten Hand vor der rechten Schulter greifen.
2. Den rechten Ellenbogen zur rechten Flanke ziehen und den Rumpf aufrecht halten.
3. Die Hand langsam nach vorn oben zurückführen und erst ohne Zug die Seite wechseln.
Finish and reset: Die Hand langsam nach vorn oben zurückführen und erst ohne Zug die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken waagerecht halten; Das Band prüfen und seitlich am Gesicht vorbeiführen, bei unsicherem Kniestand abbrechen
Quality criteria: Das Becken waagerecht halten. Das Band prüfen und seitlich am Gesicht vorbeiführen, bei unsicherem Kniestand abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken waagerecht halten. Den Zugweg verkürzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Band prüfen und seitlich am Gesicht vorbeiführen, bei unsicherem Kniestand abbrechen.
Prerequisites: Stoppsignal verstehen. Das Band prüfen und seitlich am Gesicht vorbeiführen, bei unsicherem Kniestand abbrechen.
Fallback: Den Zugweg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm kneeling band pulldown
Summary: Stay upright against a one-sided pull
Purpose: Stay upright against a one-sided pull
Setup: Kneel on a mat facing a checked high anchor and grip the light band in the right hand ahead of the right shoulder.
Starting position: Kneel on a mat facing a checked high anchor and grip the light band in the right hand ahead of the right shoulder.
Ordered execution: 1. Kneel on a mat facing a checked high anchor and grip the light band in the right hand ahead of the right shoulder.
2. Draw the right elbow towards the right side of the waist while staying tall.
3. Slowly return the hand forward and up and release tension before changing sides.
Finish and reset: Slowly return the hand forward and up and release tension before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis level; Inspect the band, keep it clear of the face and stop if kneeling is unstable
Quality criteria: Keep the pelvis level. Inspect the band, keep it clear of the face and stop if kneeling is unstable.
Common mistakes and corrections: Control is lost. → Keep the pelvis level. Shorten the pull.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Inspect the band, keep it clear of the face and stop if kneeling is unstable.
Prerequisites: Understand the stop signal. Inspect the band, keep it clear of the face and stop if kneeling is unstable.
Fallback: Shorten the pull
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both knees stay on mat, single high anchor well ahead, orange elastic to ONLY right hand.'),
  ('named/willow/rowone-v1.png','9c742d06958e4063b95c1158b53d14ab2f0102b722665b6748e8100384ddd5c3',2172,724,'band one arm standing low row - lateral variation','0988','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8a76c25b-80c9-4f96-8167-058044de0de9

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Geprüfter Bandanker / Load-rated band anchor (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats, secondary: Seitlicher Core / Obliques

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Einarmiges Bandrudern im Stand zur Hüfte
Summary: Beim Rudern eine Rumpfdrehung verhindern
Purpose: Beim Rudern eine Rumpfdrehung verhindern
Setup: Im Schrittstand vor einem geprüften Anker auf Hüfthöhe das leichte Band rechts mit dem Daumen nach oben greifen.
Starting position: Im Schrittstand vor einem geprüften Anker auf Hüfthöhe das leichte Band rechts mit dem Daumen nach oben greifen.
Ordered execution: 1. Im Schrittstand vor einem geprüften Anker auf Hüfthöhe das leichte Band rechts mit dem Daumen nach oben greifen.
2. Den rechten Ellenbogen nah am Körper zurückziehen und die Hand neben die Hüfte führen.
3. Den Arm langsam strecken und nach Entlastung des Bandes die Seite wechseln.
Finish and reset: Den Arm langsam strecken und nach Entlastung des Bandes die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Schultern zeigen nach vorn; Das Band prüfen und abbrechen, wenn der Zug den Stand verschiebt
Quality criteria: Beide Schultern zeigen nach vorn. Das Band prüfen und abbrechen, wenn der Zug den Stand verschiebt.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Schultern zeigen nach vorn. Näher an den Anker treten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Band prüfen und abbrechen, wenn der Zug den Stand verschiebt.
Prerequisites: Stoppsignal verstehen. Das Band prüfen und abbrechen, wenn der Zug den Stand verschiebt.
Fallback: Näher an den Anker treten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing single-arm band row to the hip
Summary: Resist torso rotation during a row
Purpose: Resist torso rotation during a row
Setup: Face a checked hip-height anchor in a staggered stance and hold the light band in the right hand with thumb up.
Starting position: Face a checked hip-height anchor in a staggered stance and hold the light band in the right hand with thumb up.
Ordered execution: 1. Face a checked hip-height anchor in a staggered stance and hold the light band in the right hand with thumb up.
2. Draw the right elbow back close to the body and bring the hand beside the hip.
3. Slowly extend the arm and change sides after removing tension.
Finish and reset: Slowly extend the arm and change sides after removing tension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both shoulders square; Check the band and stop if the pull shifts the stance
Quality criteria: Keep both shoulders square. Check the band and stop if the pull shifts the stance.
Common mistakes and corrections: Control is lost. → Keep both shoulders square. Step closer to the anchor.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check the band and stop if the pull shifts the stance.
Prerequisites: Understand the stop signal. Check the band and stop if the pull shifts the stance.
Fallback: Step closer to the anchor
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Staggered feet, one band from post ahead at waist height to RIGHT hand, elbow back by hip, left arm clear.'),
  ('named/willow/rowturn-v1.png','fc1d7f5e4444ee74e0b6c7422505e06b2f4e8dba2691b30efbc70570f62fcdd7',2172,724,'band one arm twisting seated row','0990','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 214dea1f-45c7-44e7-8db0-ecc7f9f3ad43

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Geprüfter Bandanker / Load-rated band anchor (quantity 1), Box / Kasten / Box (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats, secondary: Seitlicher Core / Obliques

Movement patterns: Ziehen / Pull, Rotieren / Rotate

German exercise reference
Name: Einarmiges Bandrudern mit kleiner Drehung im Sitz
Summary: Armzug und Brustkorbdrehung verbinden
Purpose: Armzug und Brustkorbdrehung verbinden
Setup: Auf einer festen Box vor einem geprüften Anker auf Bauchhöhe sitzen, Füße aufstellen und das Band rechts greifen.
Starting position: Auf einer festen Box vor einem geprüften Anker auf Bauchhöhe sitzen, Füße aufstellen und das Band rechts greifen.
Ordered execution: 1. Auf einer festen Box vor einem geprüften Anker auf Bauchhöhe sitzen, Füße aufstellen und das Band rechts greifen.
2. Die Hand an die rechten Rippen ziehen und den Brustkorb leicht nach rechts drehen.
3. Kontrolliert zur Mitte zurückkehren, den Arm strecken und erst ohne Zug wechseln.
Finish and reset: Kontrolliert zur Mitte zurückkehren, den Arm strecken und erst ohne Zug wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Sitzbeine gleichmäßig belasten; Erst nach sicherem Rudern mit geprüftem leichtem Band üben und die Drehung klein halten
Quality criteria: Die Sitzbeine gleichmäßig belasten. Erst nach sicherem Rudern mit geprüftem leichtem Band üben und die Drehung klein halten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Sitzbeine gleichmäßig belasten. Gerade rudern.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Rudern mit geprüftem leichtem Band üben und die Drehung klein halten.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Rudern mit geprüftem leichtem Band üben und die Drehung klein halten.
Fallback: Gerade rudern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated single-arm band row with a small turn
Summary: Coordinate a row with upper trunk rotation
Purpose: Coordinate a row with upper trunk rotation
Setup: Sit on a firm box facing a checked anchor at belly height with feet planted and the band in the right hand.
Starting position: Sit on a firm box facing a checked anchor at belly height with feet planted and the band in the right hand.
Ordered execution: 1. Sit on a firm box facing a checked anchor at belly height with feet planted and the band in the right hand.
2. Pull the hand towards the right ribs and turn the chest slightly to the right.
3. Return to centre under control, extend the arm and switch sides once the band is slack.
Finish and reset: Return to centre under control, extend the arm and switch sides once the band is slack.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stay evenly seated; Master a straight row first and use a checked light band with a small turn
Quality criteria: Stay evenly seated. Master a straight row first and use a checked light band with a small turn.
Common mistakes and corrections: Control is lost. → Stay evenly seated. Row without turning.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master a straight row first and use a checked light band with a small turn.
Prerequisites: Understand the stop signal. Master a straight row first and use a checked light band with a small turn.
Fallback: Row without turning
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on box, feet flat. One band to right hand from post ahead. Pull with slight chest turn, hips still.'),
  ('named/willow/rowfloor-v1.png','4b446094a84bb7e83dd3779c8a07208f6790da97157c5494febe315728f49cfc',2172,724,'resistance band seated straight back row','3144','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f5277c4d-df1c-4caa-b114-5b9bc8112cff

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Geprüfter Bandanker / Load-rated band anchor (quantity 1), Matte / Mat (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Bandrudern im Langsitz am tiefen Anker
Summary: Im Sitz mit langem Rücken ziehen
Purpose: Im Sitz mit langem Rücken ziehen
Setup: Auf einer Matte mit leicht gebeugten Knien vor einem geprüften tiefen Anker sitzen und beide Bandenden greifen.
Starting position: Auf einer Matte mit leicht gebeugten Knien vor einem geprüften tiefen Anker sitzen und beide Bandenden greifen.
Ordered execution: 1. Auf einer Matte mit leicht gebeugten Knien vor einem geprüften tiefen Anker sitzen und beide Bandenden greifen.
2. Die Ellenbogen eng nach hinten ziehen und die Hände zum Bauch führen.
3. Die Arme kontrolliert strecken und das Band vor dem Lösen entspannen.
Finish and reset: Die Arme kontrolliert strecken und das Band vor dem Lösen entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Scheitel nach oben schieben; Das Band prüfen und am festen Anker statt an den Schuhen befestigen
Quality criteria: Den Scheitel nach oben schieben. Das Band prüfen und am festen Anker statt an den Schuhen befestigen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Scheitel nach oben schieben. Die Knie etwas mehr beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Band prüfen und am festen Anker statt an den Schuhen befestigen.
Prerequisites: Stoppsignal verstehen. Das Band prüfen und am festen Anker statt an den Schuhen befestigen.
Fallback: Die Knie etwas mehr beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Long sitting band row from a low anchor
Summary: Row with a tall spine in sitting
Purpose: Row with a tall spine in sitting
Setup: Sit on a mat facing a checked low anchor with knees slightly bent and grip both band ends.
Starting position: Sit on a mat facing a checked low anchor with knees slightly bent and grip both band ends.
Ordered execution: 1. Sit on a mat facing a checked low anchor with knees slightly bent and grip both band ends.
2. Draw the elbows close past the sides and bring the hands towards the belly.
3. Extend the arms under control and slacken the band before releasing.
Finish and reset: Extend the arms under control and slacken the band before releasing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Reach tall through the crown of the head; Inspect the band and secure it to the fixed anchor instead of the shoes
Quality criteria: Reach tall through the crown of the head. Inspect the band and secure it to the fixed anchor instead of the shoes.
Common mistakes and corrections: Control is lost. → Reach tall through the crown of the head. Bend the knees a little more.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Inspect the band and secure it to the fixed anchor instead of the shoes.
Prerequisites: Understand the stop signal. Inspect the band and secure it to the fixed anchor instead of the shoes.
Fallback: Bend the knees a little more
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Long sitting on mat. Both ends of orange band lead to low post BEYOND the feet. No contact with feet.'),
  ('named/willow/rowhigh-v1.png','a2eb8fe889128a655736217e9a0d90bc6e98e79d434ab9ab0f4c248c55bdb229',2172,724,'band standing rear delt row','1022','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2a877edd-41be-40d7-a193-1a59d3f4e3db

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Vorgebeugtes Bandrudern mit breiten Ellenbogen
Summary: Die hinteren Schultern beim Rudern einsetzen
Purpose: Die hinteren Schultern beim Rudern einsetzen
Setup: Ein geprüftes langes Band unter beiden Mittelfüßen sichern, die Enden greifen und den Oberkörper aus der Hüfte neigen.
Starting position: Ein geprüftes langes Band unter beiden Mittelfüßen sichern, die Enden greifen und den Oberkörper aus der Hüfte neigen.
Ordered execution: 1. Ein geprüftes langes Band unter beiden Mittelfüßen sichern, die Enden greifen und den Oberkörper aus der Hüfte neigen.
2. Die Ellenbogen nach außen und oben bis knapp unter Schulterhöhe führen.
3. Die Hände langsam absenken und das Band vor dem Aufrichten entlasten.
Finish and reset: Die Hände langsam absenken und das Band vor dem Aufrichten entlasten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken lang halten; Nur nach stabiler Hüftbeuge üben und bei rutschendem Band stoppen
Quality criteria: Den Nacken lang halten. Nur nach stabiler Hüftbeuge üben und bei rutschendem Band stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken lang halten. Die Ellenbogen weniger anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach stabiler Hüftbeuge üben und bei rutschendem Band stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach stabiler Hüftbeuge üben und bei rutschendem Band stoppen.
Fallback: Die Ellenbogen weniger anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent-over wide-elbow band row
Summary: Use the rear shoulders to row
Purpose: Use the rear shoulders to row
Setup: Secure a checked long band beneath both midfeet, hold the ends and hinge at the hips.
Starting position: Secure a checked long band beneath both midfeet, hold the ends and hinge at the hips.
Ordered execution: 1. Secure a checked long band beneath both midfeet, hold the ends and hinge at the hips.
2. Lift both elbows out and up to just below shoulder height.
3. Lower the hands slowly and slacken the band before standing up.
Finish and reset: Lower the hands slowly and slacken the band before standing up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Master the hinge first and stop if the band slips
Quality criteria: Keep the neck long. Master the hinge first and stop if the band slips.
Common mistakes and corrections: Control is lost. → Keep the neck long. Lift the elbows less.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master the hinge first and stop if the band slips.
Prerequisites: Understand the stop signal. Master the hinge first and stop if the band slips.
Fallback: Lift the elbows less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Three quarter front view, bent at hips throughout. Orange band under shoes, one end in each hand. Elbows flare wide in centre.'),
  ('named/willow/curlone-v1.png','725fb016871d922c504201edbeec09f0fc9967e69f741eee92ff7ecd940b2e42',2172,724,'band concentration curl','0976','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ff116d9b-e622-4b49-afb8-a912308a2191

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einarmiger Bandcurl mit abgestütztem Oberarm
Summary: Den Ellenbogen mit ruhigem Oberarm beugen
Purpose: Den Ellenbogen mit ruhigem Oberarm beugen
Setup: Auf einer festen Box sitzen, ein geprüftes Band unter dem rechten Mittelfuß sichern und den rechten Oberarm innen am Oberschenkel abstützen.
Starting position: Auf einer festen Box sitzen, ein geprüftes Band unter dem rechten Mittelfuß sichern und den rechten Oberarm innen am Oberschenkel abstützen.
Ordered execution: 1. Auf einer festen Box sitzen, ein geprüftes Band unter dem rechten Mittelfuß sichern und den rechten Oberarm innen am Oberschenkel abstützen.
2. Das Band rechts mit der Handfläche nach oben greifen und die Hand zur Schulter führen.
3. Den Unterarm langsam senken und erst bei entspanntem Band die Seite wechseln.
Finish and reset: Den Unterarm langsam senken und erst bei entspanntem Band die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Handgelenk gerade halten; Die ganze Fußsohle belasten und bei rutschendem Band stoppen
Quality criteria: Das Handgelenk gerade halten. Die ganze Fußsohle belasten und bei rutschendem Band stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Handgelenk gerade halten. Den Arm ohne Band beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die ganze Fußsohle belasten und bei rutschendem Band stoppen.
Prerequisites: Stoppsignal verstehen. Die ganze Fußsohle belasten und bei rutschendem Band stoppen.
Fallback: Den Arm ohne Band beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated supported single-arm band curl
Summary: Bend the elbow with a steady upper arm
Purpose: Bend the elbow with a steady upper arm
Setup: Sit on a firm box with a checked band secured beneath the right midfoot and the right upper arm resting against the inner thigh.
Starting position: Sit on a firm box with a checked band secured beneath the right midfoot and the right upper arm resting against the inner thigh.
Ordered execution: 1. Sit on a firm box with a checked band secured beneath the right midfoot and the right upper arm resting against the inner thigh.
2. Grip the band palm up in the right hand and curl towards the shoulder.
3. Lower the forearm slowly and change sides once the band is slack.
Finish and reset: Lower the forearm slowly and change sides once the band is slack.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrist straight; Plant the whole sole and stop if the band slips
Quality criteria: Keep the wrist straight. Plant the whole sole and stop if the band slips.
Common mistakes and corrections: Control is lost. → Keep the wrist straight. Curl without the band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Plant the whole sole and stop if the band slips.
Prerequisites: Understand the stop signal. Plant the whole sole and stop if the band slips.
Fallback: Curl without the band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting on box, elbow braced on inner thigh throughout, orange band from under right shoe to right hand only.'),
  ('named/willow/curlpair-v1.png','65e5945f925204310b96722673b1f3554035a2ecfccd78e252e9bb404a3f5d91',2172,724,'resistance band seated biceps curl','3123','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f50b7d01-2bd7-42d2-a696-17374abe4a1f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Bandcurl im Sitz
Summary: Beide Ellenbogen gleichmäßig beugen
Purpose: Beide Ellenbogen gleichmäßig beugen
Setup: Auf einer stabilen Box sitzen und die Mitte eines geprüften Bandes unter beiden Mittelfüßen sichern, je ein Ende pro Hand.
Starting position: Auf einer stabilen Box sitzen und die Mitte eines geprüften Bandes unter beiden Mittelfüßen sichern, je ein Ende pro Hand.
Ordered execution: 1. Auf einer stabilen Box sitzen und die Mitte eines geprüften Bandes unter beiden Mittelfüßen sichern, je ein Ende pro Hand.
2. Mit den Handflächen nach oben beide Hände zu den Schultern führen.
3. Die Hände kontrolliert senken und erst nach Entlastung die Füße bewegen.
Finish and reset: Die Hände kontrolliert senken und erst nach Entlastung die Füße bewegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme neben dem Körper lassen; Beide Sohlen flach halten und bei Verrutschen stoppen
Quality criteria: Die Oberarme neben dem Körper lassen. Beide Sohlen flach halten und bei Verrutschen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme neben dem Körper lassen. Den Bewegungsweg kürzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Sohlen flach halten und bei Verrutschen stoppen.
Prerequisites: Stoppsignal verstehen. Beide Sohlen flach halten und bei Verrutschen stoppen.
Fallback: Den Bewegungsweg kürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated two-arm band curl
Summary: Bend both elbows evenly
Purpose: Bend both elbows evenly
Setup: Sit on a stable box and secure the centre of a checked band under both midfeet with one end in each hand.
Starting position: Sit on a stable box and secure the centre of a checked band under both midfeet with one end in each hand.
Ordered execution: 1. Sit on a stable box and secure the centre of a checked band under both midfeet with one end in each hand.
2. With palms up curl both hands towards the shoulders.
3. Lower the hands steadily and release tension before moving either foot.
Finish and reset: Lower the hands steadily and release tension before moving either foot.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arms beside the torso; Keep both soles flat and stop if the band shifts
Quality criteria: Keep the upper arms beside the torso. Keep both soles flat and stop if the band shifts.
Common mistakes and corrections: Control is lost. → Keep the upper arms beside the torso. Shorten the range.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both soles flat and stop if the band shifts.
Prerequisites: Understand the stop signal. Keep both soles flat and stop if the band shifts.
Fallback: Shorten the range
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated box curl. Single elastic under both shoes up to both hands. Upper arms vertical.'),
  ('named/willow/curlhigh-v1.png','92a556d173012b89e7c76287221b96e05d75f84ef3972bddb265ca28d31c72c0',2172,724,'band one arm overhead biceps curl','0986','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 11261cd3-553c-4bd4-9814-f5bec212f8d7

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Geprüfter Bandanker / Load-rated band anchor (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders, secondary: Oberarme / Upper Arms

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Einarmiger Bandcurl mit seitlich angehobenem Oberarm
Summary: Bei angehobenem Arm den Ellenbogen beugen
Purpose: Bei angehobenem Arm den Ellenbogen beugen
Setup: Mit der rechten Seite zum geprüften Anker auf Schulterhöhe stehen, den rechten Arm seitlich anheben und das leichte Band greifen.
Starting position: Mit der rechten Seite zum geprüften Anker auf Schulterhöhe stehen, den rechten Arm seitlich anheben und das leichte Band greifen.
Ordered execution: 1. Mit der rechten Seite zum geprüften Anker auf Schulterhöhe stehen, den rechten Arm seitlich anheben und das leichte Band greifen.
2. Den Unterarm bis zur Senkrechten beugen und die Hand deutlich seitlich vom Kopf halten.
3. Den Arm langsam zum Anker strecken und ohne Bandzug die Seite wechseln.
Finish and reset: Den Arm langsam zum Anker strecken und ohne Bandzug die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schulter tief halten; Nur bei stabiler Schulter mit geprüftem Band und freier Zugbahn seitlich vom Kopf üben
Quality criteria: Die Schulter tief halten. Nur bei stabiler Schulter mit geprüftem Band und freier Zugbahn seitlich vom Kopf üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schulter tief halten. Den Oberarm etwas senken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei stabiler Schulter mit geprüftem Band und freier Zugbahn seitlich vom Kopf üben.
Prerequisites: Stoppsignal verstehen. Nur bei stabiler Schulter mit geprüftem Band und freier Zugbahn seitlich vom Kopf üben.
Fallback: Den Oberarm etwas senken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm high band curl to the side
Summary: Flex the elbow with the upper arm raised
Purpose: Flex the elbow with the upper arm raised
Setup: Stand right side towards a checked shoulder-height anchor, lift the right arm out to the side and grip the light band.
Starting position: Stand right side towards a checked shoulder-height anchor, lift the right arm out to the side and grip the light band.
Ordered execution: 1. Stand right side towards a checked shoulder-height anchor, lift the right arm out to the side and grip the light band.
2. Curl the forearm to vertical with the hand well to the side of the head.
3. Slowly extend towards the anchor and remove tension before changing sides.
Finish and reset: Slowly extend towards the anchor and remove tension before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulder down; Require a steady shoulder and inspected band with the pull well clear of the head
Quality criteria: Keep the shoulder down. Require a steady shoulder and inspected band with the pull well clear of the head.
Common mistakes and corrections: Control is lost. → Keep the shoulder down. Lower the upper arm slightly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady shoulder and inspected band with the pull well clear of the head.
Prerequisites: Understand the stop signal. Require a steady shoulder and inspected band with the pull well clear of the head.
Fallback: Lower the upper arm slightly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view, SINGLE elastic from post at shoulder height to near hand. Upper arm horizontal out to side, forearm upright in centre.'),
  ('named/willow/openarm-v1.png','b4201c12898091dac97c68aaa90de63ed143c79ebb801b80fd7c81541c884bc9',2172,724,'band side triceps extension','0998','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ebcca584-e0ca-450a-beb5-115e5aa81c6e

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Seitliches Ellenbogenstrecken mit Band vor der Brust
Summary: Beide Arme seitlich gegen leichten Zug strecken
Purpose: Beide Arme seitlich gegen leichten Zug strecken
Setup: Im stabilen Stand ein geprüftes leichtes Band mit gebeugten Ellenbogen vor der Brust halten, die Oberarme zeigen seitlich nach außen.
Starting position: Im stabilen Stand ein geprüftes leichtes Band mit gebeugten Ellenbogen vor der Brust halten, die Oberarme zeigen seitlich nach außen.
Ordered execution: 1. Im stabilen Stand ein geprüftes leichtes Band mit gebeugten Ellenbogen vor der Brust halten, die Oberarme zeigen seitlich nach außen.
2. Beide Ellenbogen strecken und die Hände vor dem Körper seitlich auseinanderführen.
3. Die Unterarme langsam wieder nach innen führen und die Spannung lösen.
Finish and reset: Die Unterarme langsam wieder nach innen führen und die Spannung lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme ruhig halten; Das Band unter Kinnhöhe vor der Brust lassen und nie zurückschnellen lassen
Quality criteria: Die Oberarme ruhig halten. Das Band unter Kinnhöhe vor der Brust lassen und nie zurückschnellen lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme ruhig halten. Die Arme nur teilweise strecken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Band unter Kinnhöhe vor der Brust lassen und nie zurückschnellen lassen.
Prerequisites: Stoppsignal verstehen. Das Band unter Kinnhöhe vor der Brust lassen und nie zurückschnellen lassen.
Fallback: Die Arme nur teilweise strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Sideways band elbow extensions in front of the chest
Summary: Extend both arms sideways against light tension
Purpose: Extend both arms sideways against light tension
Setup: Stand steady with elbows bent and upper arms out to the sides holding a checked light band in front of the chest.
Starting position: Stand steady with elbows bent and upper arms out to the sides holding a checked light band in front of the chest.
Ordered execution: 1. Stand steady with elbows bent and upper arms out to the sides holding a checked light band in front of the chest.
2. Straighten both elbows and move the hands apart sideways in front of the torso.
3. Slowly fold the forearms back in and release the tension.
Finish and reset: Slowly fold the forearms back in and release the tension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arms still; Keep the band in front of the chest below chin level and control the recoil
Quality criteria: Keep the upper arms still. Keep the band in front of the chest below chin level and control the recoil.
Common mistakes and corrections: Control is lost. → Keep the upper arms still. Extend the arms partway.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep the band in front of the chest below chin level and control the recoil.
Prerequisites: Understand the stop signal. Keep the band in front of the chest below chin level and control the recoil.
Fallback: Extend the arms partway
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view. Chest level band IN FRONT between hands. Bent elbows to wide straight arms then bent. No other equipment.'),
  ('named/willow/yreach-v1.png','931fc4bf07bc1b92291c28c40088ca61a8dbd75c8c1eb73c63c821242f9fd8ae',2172,724,'band y-raise','1017','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 97fc06f1-d74f-4dde-b579-31061b835d45

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Y-Heben mit leichtem Band zwischen den Händen
Summary: Die Schulterblätter beim Anheben der Arme führen
Purpose: Die Schulterblätter beim Anheben der Arme führen
Setup: Im aufrechten Stand ein geprüftes leichtes Band vor der Brust zwischen beiden Händen sanft spannen.
Starting position: Im aufrechten Stand ein geprüftes leichtes Band vor der Brust zwischen beiden Händen sanft spannen.
Ordered execution: 1. Im aufrechten Stand ein geprüftes leichtes Band vor der Brust zwischen beiden Händen sanft spannen.
2. Mit weichen Ellenbogen die Arme schräg nach außen in ein bequemes Y heben und das Band weit vor dem Körper lassen.
3. Beide Hände gleichzeitig bis zur Brust senken und die Spannung lösen.
Finish and reset: Beide Hände gleichzeitig bis zur Brust senken und die Spannung lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen über dem Becken halten; Nur im freien schmerzlosen Bereich heben und das Band weit vom Gesicht fernhalten
Quality criteria: Die Rippen über dem Becken halten. Nur im freien schmerzlosen Bereich heben und das Band weit vom Gesicht fernhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen über dem Becken halten. Unter Schulterhöhe bleiben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur im freien schmerzlosen Bereich heben und das Band weit vom Gesicht fernhalten.
Prerequisites: Stoppsignal verstehen. Nur im freien schmerzlosen Bereich heben und das Band weit vom Gesicht fernhalten.
Fallback: Unter Schulterhöhe bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Y raise with a light band between the hands
Summary: Guide the shoulder blades as the arms rise
Purpose: Guide the shoulder blades as the arms rise
Setup: Stand upright with a checked light band gently stretched between both hands in front of the chest.
Starting position: Stand upright with a checked light band gently stretched between both hands in front of the chest.
Ordered execution: 1. Stand upright with a checked light band gently stretched between both hands in front of the chest.
2. With soft elbows lift the arms diagonally out into a comfortable Y keeping the band well forward.
3. Lower both hands together to chest level and release the tension.
Finish and reset: Lower both hands together to chest level and release the tension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs over the pelvis; Use only a comfortable pain-free range and keep the band well away from the face
Quality criteria: Keep ribs over the pelvis. Use only a comfortable pain-free range and keep the band well away from the face.
Common mistakes and corrections: Control is lost. → Keep ribs over the pelvis. Stay below shoulder height.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use only a comfortable pain-free range and keep the band well away from the face.
Prerequisites: Understand the stop signal. Use only a comfortable pain-free range and keep the band well away from the face.
Fallback: Stay below shoulder height
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front three-quarter view. Band stretched ONLY between hands in front. Raise arms to a wide Y then lower.'),
  ('named/willow/pressfloor-v1.png','f58ad7085d00efc069dff7dbca983c0f653a1882cd480552b97d1c600880008f',2172,724,'band bench press','1254','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4ac75786-f1ae-484f-b26c-4265e9336fb9

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Brustdrücken mit Band in Rückenlage
Summary: Beide Arme vom Boden aus gleichmäßig strecken
Purpose: Beide Arme vom Boden aus gleichmäßig strecken
Setup: Ein geprüftes leichtes Band flach unterhalb der Achseln um den oberen Rücken legen und auf einer Matte mit aufgestellten Füßen in Rückenlage gehen.
Starting position: Ein geprüftes leichtes Band flach unterhalb der Achseln um den oberen Rücken legen und auf einer Matte mit aufgestellten Füßen in Rückenlage gehen.
Ordered execution: 1. Ein geprüftes leichtes Band flach unterhalb der Achseln um den oberen Rücken legen und auf einer Matte mit aufgestellten Füßen in Rückenlage gehen.
2. Mit einem Ende in jeder Hand beide Hände über die Brust drücken und die Ellenbogen weich lassen.
3. Die Oberarme langsam bis zur Matte senken und vor dem Aufsetzen das Band entspannen.
Finish and reset: Die Oberarme langsam bis zur Matte senken und vor dem Aufsetzen das Band entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke über den Ellenbogen halten; Das Band vom Hals fernhalten und bei Druck oder Verrutschen stoppen
Quality criteria: Die Handgelenke über den Ellenbogen halten. Das Band vom Hals fernhalten und bei Druck oder Verrutschen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke über den Ellenbogen halten. Ohne Band drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Band vom Hals fernhalten und bei Druck oder Verrutschen stoppen.
Prerequisites: Stoppsignal verstehen. Das Band vom Hals fernhalten und bei Druck oder Verrutschen stoppen.
Fallback: Ohne Band drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine band floor press
Summary: Extend both arms evenly from the floor
Purpose: Extend both arms evenly from the floor
Setup: Place a checked light band flat across the upper back below the armpits and lie face up on a mat with feet planted.
Starting position: Place a checked light band flat across the upper back below the armpits and lie face up on a mat with feet planted.
Ordered execution: 1. Place a checked light band flat across the upper back below the armpits and lie face up on a mat with feet planted.
2. Holding one end in each hand press both hands above the chest with soft elbows.
3. Lower the upper arms slowly to the mat and remove tension before sitting up.
Finish and reset: Lower the upper arms slowly to the mat and remove tension before sitting up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists over elbows; Keep the band off the neck and stop for pressure or slipping
Quality criteria: Keep wrists over elbows. Keep the band off the neck and stop for pressure or slipping.
Common mistakes and corrections: Control is lost. → Keep wrists over elbows. Press without the band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep the band off the neck and stop for pressure or slipping.
Prerequisites: Understand the stop signal. Keep the band off the neck and stop for pressure or slipping.
Fallback: Press without the band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine on mat with feet down. Long elastic behind upper BACK below armpits, ends in hands, press vertically over chest.'),
  ('named/willow/pressloop-v1.png','2a4da7e343f868cd828cccb0d9d5865a5f0108743d7174f18a055753461af9e2',2172,724,'band close-grip push-up','0975','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 94b0b683-917b-49f3-a24e-4b1fab2113df

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Enger Knieliegestütz mit Miniband an den Oberarmen
Summary: Den engen Armweg beim Drücken kontrollieren
Purpose: Den engen Armweg beim Drücken kontrollieren
Setup: Ein geprüftes lockeres Miniband oberhalb der Ellenbogen anlegen und auf einer Matte in den Kniestütz mit schulterbreiten Händen gehen.
Starting position: Ein geprüftes lockeres Miniband oberhalb der Ellenbogen anlegen und auf einer Matte in den Kniestütz mit schulterbreiten Händen gehen.
Ordered execution: 1. Ein geprüftes lockeres Miniband oberhalb der Ellenbogen anlegen und auf einer Matte in den Kniestütz mit schulterbreiten Händen gehen.
2. Den Körper von den Knien bis zum Kopf in einer Linie etwas senken, die Ellenbogen zeigen nach hinten.
3. In den Kniestütz zurückdrücken, die Hüfte nach hinten schieben und das entspannte Band abnehmen.
Finish and reset: In den Kniestütz zurückdrücken, die Hüfte nach hinten schieben und das entspannte Band abnehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme möglichst senkrecht halten; Erst nach sicheren Knieliegestützen üben und das Band bei Einschnüren sofort entlasten
Quality criteria: Die Unterarme möglichst senkrecht halten. Erst nach sicheren Knieliegestützen üben und das Band bei Einschnüren sofort entlasten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme möglichst senkrecht halten. Ohne Band üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicheren Knieliegestützen üben und das Band bei Einschnüren sofort entlasten.
Prerequisites: Stoppsignal verstehen. Erst nach sicheren Knieliegestützen üben und das Band bei Einschnüren sofort entlasten.
Fallback: Ohne Band üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close kneeling push-up with an upper arm loop
Summary: Control a narrow elbow path during a press
Purpose: Control a narrow elbow path during a press
Setup: Fit a checked loose mini band above the elbows and kneel in push-up position on a mat with hands shoulder-width apart.
Starting position: Fit a checked loose mini band above the elbows and kneel in push-up position on a mat with hands shoulder-width apart.
Ordered execution: 1. Fit a checked loose mini band above the elbows and kneel in push-up position on a mat with hands shoulder-width apart.
2. Lower a short way with elbows pointing back and knees, hips and head aligned.
3. Press back up, shift the hips back and remove the slack loop.
Finish and reset: Press back up, shift the hips back and remove the slack loop.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the forearms close to vertical; Master kneeling push-ups first and unload the loop immediately if it pinches
Quality criteria: Keep the forearms close to vertical. Master kneeling push-ups first and unload the loop immediately if it pinches.
Common mistakes and corrections: Control is lost. → Keep the forearms close to vertical. Practise without the loop.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master kneeling push-ups first and unload the loop immediately if it pinches.
Prerequisites: Understand the stop signal. Master kneeling push-ups first and unload the loop immediately if it pinches.
Fallback: Practise without the loop
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. BOTH knees stay on mat. Short orange loop around upper arms immediately ABOVE elbows. Hands on mat.'),
  ('named/willow/presspivot-v1.png','9183a79e6bb6cf311797cfd982fc7bc4d0ade03bab73ac6575b0cb4a0ff7bef5',2172,724,'band one arm twisting chest press','0989','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 03dd7a5a-baa4-4c72-8e12-ffc9ac1d275c

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Geprüfter Bandanker / Load-rated band anchor (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push, Rotieren / Rotate

German exercise reference
Name: Einarmiges Banddrücken mit kleiner Rumpfdrehung
Summary: Den Druck nach vorn mit einer kleinen Drehung verbinden
Purpose: Den Druck nach vorn mit einer kleinen Drehung verbinden
Setup: Im Schrittstand mit dem Rücken zu einem geprüften Anker auf Brusthöhe stehen und das leichte Band rechts neben der Brust greifen.
Starting position: Im Schrittstand mit dem Rücken zu einem geprüften Anker auf Brusthöhe stehen und das leichte Band rechts neben der Brust greifen.
Ordered execution: 1. Im Schrittstand mit dem Rücken zu einem geprüften Anker auf Brusthöhe stehen und das leichte Band rechts neben der Brust greifen.
2. Die rechte Hand nach vorn drücken und die rechte Schulter leicht mit nach vorn drehen.
3. Langsam zurückdrehen, den Arm beugen und nach Entlastung die Seite wechseln.
Finish and reset: Langsam zurückdrehen, den Arm beugen und nach Entlastung die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Stand stabil lassen; Das Band prüfen und seitlich am Körper führen, die Drehung nie erzwingen
Quality criteria: Den Stand stabil lassen. Das Band prüfen und seitlich am Körper führen, die Drehung nie erzwingen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Stand stabil lassen. Ohne Drehung drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Band prüfen und seitlich am Körper führen, die Drehung nie erzwingen.
Prerequisites: Stoppsignal verstehen. Das Band prüfen und seitlich am Körper führen, die Drehung nie erzwingen.
Fallback: Ohne Drehung drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm band chest press with a small turn
Summary: Combine a forward press with gentle rotation
Purpose: Combine a forward press with gentle rotation
Setup: Take a staggered stance facing away from a checked chest-height anchor and hold the light band beside the right chest.
Starting position: Take a staggered stance facing away from a checked chest-height anchor and hold the light band beside the right chest.
Ordered execution: 1. Take a staggered stance facing away from a checked chest-height anchor and hold the light band beside the right chest.
2. Press the right hand forward and let the right shoulder turn slightly forward with it.
3. Slowly unwind and bend the arm, then release tension before changing sides.
Finish and reset: Slowly unwind and bend the arm, then release tension before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the stance steady; Check the band and route it beside the body with an easy turn
Quality criteria: Keep the stance steady. Check the band and route it beside the body with an easy turn.
Common mistakes and corrections: Control is lost. → Keep the stance steady. Press without turning.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check the band and route it beside the body with an easy turn.
Prerequisites: Understand the stop signal. Check the band and route it beside the body with an easy turn.
Fallback: Press without turning
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Single horizontal elastic from fixed post behind to right hand. One-arm standing chest press, stable feet.'),
  ('named/willow/pressturn-v1.png','02f2ce67817b4d056b5f5fbf4b78bf92e938aea2822447f2cf9e2dde6d048ce7',2172,724,'band twisting overhead press','1012','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ca78a264-371f-41ab-ad00-576eb81cb640

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Drücken / Push, Rotieren / Rotate

German exercise reference
Name: Bandschulterdrücken mit anschließender Drehung
Summary: Schulterdrücken und Rumpfdrehung getrennt steuern
Purpose: Schulterdrücken und Rumpfdrehung getrennt steuern
Setup: Ein geprüftes langes leichtes Band mittig unter beiden Mittelfüßen sichern und die Enden neben den Schultern greifen.
Starting position: Ein geprüftes langes leichtes Band mittig unter beiden Mittelfüßen sichern und die Enden neben den Schultern greifen.
Ordered execution: 1. Ein geprüftes langes leichtes Band mittig unter beiden Mittelfüßen sichern und die Enden neben den Schultern greifen.
2. Aufrecht nach oben drücken und beide Hände langsam bis zu den unteren Rippen senken.
3. Erst mit tiefen Händen den Brustkorb leicht zur Seite drehen, zur Mitte zurückkehren und beim nächsten Mal die andere Seite wählen.
Finish and reset: Erst mit tiefen Händen den Brustkorb leicht zur Seite drehen, zur Mitte zurückkehren und beim nächsten Mal die andere Seite wählen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beim Drücken nach vorn schauen; Nur nach sicherem Schulterdrücken unter direkter Aufsicht üben und bei Verrutschen sofort entlasten
Quality criteria: Beim Drücken nach vorn schauen. Nur nach sicherem Schulterdrücken unter direkter Aufsicht üben und bei Verrutschen sofort entlasten.
Common mistakes and corrections: Kontrolle geht verloren. → Beim Drücken nach vorn schauen. Beide Bewegungen ohne Band trennen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Schulterdrücken unter direkter Aufsicht üben und bei Verrutschen sofort entlasten.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Schulterdrücken unter direkter Aufsicht üben und bei Verrutschen sofort entlasten.
Fallback: Beide Bewegungen ohne Band trennen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Band overhead press followed by a low-hand turn
Summary: Control pressing and rotation in separate steps
Purpose: Control pressing and rotation in separate steps
Setup: Secure a checked long light band under both midfeet and hold the ends beside the shoulders.
Starting position: Secure a checked long light band under both midfeet and hold the ends beside the shoulders.
Ordered execution: 1. Secure a checked long light band under both midfeet and hold the ends beside the shoulders.
2. Press upwards facing straight ahead and lower both hands slowly to the lower ribs.
3. Only with hands low turn the chest slightly to one side, return to centre and alternate next time.
Finish and reset: Only with hands low turn the chest slightly to one side, return to centre and alternate next time.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Look forward throughout the press; Require a steady overhead press and direct supervision and unload immediately if the band slips
Quality criteria: Look forward throughout the press. Require a steady overhead press and direct supervision and unload immediately if the band slips.
Common mistakes and corrections: Control is lost. → Look forward throughout the press. Rehearse both phases without the band.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady overhead press and direct supervision and unload immediately if the band slips.
Prerequisites: Understand the stop signal. Require a steady overhead press and direct supervision and unload immediately if the band slips.
Fallback: Rehearse both phases without the band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing, single band beneath shoes to both hands. Centre shows symmetrical overhead press, final view hands low by ribs during small turn.'),
  ('named/willow/sitrotate-v1.png','b98313a6722d3277f14f2f91f2e1e518598a3f816d6c8a00bc161706a44c0395',2170,725,'band seated twist pure','1011','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5a514ba4-635d-4212-9d1b-7cba62861d14

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Drehung im Sitz mit gespanntem Band
Summary: Den Brustkorb über dem ruhigen Becken drehen
Purpose: Den Brustkorb über dem ruhigen Becken drehen
Setup: Auf einer Matte aufrecht mit aufgestellten Füßen sitzen und ein geprüftes leichtes Band vor der Brust sanft auseinanderziehen.
Starting position: Auf einer Matte aufrecht mit aufgestellten Füßen sitzen und ein geprüftes leichtes Band vor der Brust sanft auseinanderziehen.
Ordered execution: 1. Auf einer Matte aufrecht mit aufgestellten Füßen sitzen und ein geprüftes leichtes Band vor der Brust sanft auseinanderziehen.
2. Den Brustkorb samt Händen langsam ein kleines Stück nach rechts drehen.
3. Über die Mitte nach links drehen und das Band mittig entspannen.
Finish and reset: Über die Mitte nach links drehen und das Band mittig entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Sitzbeine belasten; Beide Füße am Boden lassen und das Band nur zwischen den Händen halten
Quality criteria: Beide Sitzbeine belasten. Beide Füße am Boden lassen und das Band nur zwischen den Händen halten.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Sitzbeine belasten. Ohne Band drehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Füße am Boden lassen und das Band nur zwischen den Händen halten.
Prerequisites: Stoppsignal verstehen. Beide Füße am Boden lassen und das Band nur zwischen den Händen halten.
Fallback: Ohne Band drehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated turn with a band between the hands
Summary: Rotate the chest over a steady pelvis
Purpose: Rotate the chest over a steady pelvis
Setup: Sit tall on a mat with feet planted and gently pull a checked light band apart in front of the chest.
Starting position: Sit tall on a mat with feet planted and gently pull a checked light band apart in front of the chest.
Ordered execution: 1. Sit tall on a mat with feet planted and gently pull a checked light band apart in front of the chest.
2. Slowly turn the chest and hands a small way to the right.
3. Return through centre, turn left and relax the band at centre.
Finish and reset: Return through centre, turn left and relax the band at centre.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep weight on both sitting bones; Keep both feet down and hold the band between the hands only
Quality criteria: Keep weight on both sitting bones. Keep both feet down and hold the band between the hands only.
Common mistakes and corrections: Control is lost. → Keep weight on both sitting bones. Turn without a band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both feet down and hold the band between the hands only.
Prerequisites: Understand the stop signal. Keep both feet down and hold the band between the hands only.
Fallback: Turn without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated throughout, feet flat. Short orange elastic stretched between both hands only, turning with hands.'),
  ('named/willow/kneeangle-v1.png','395ca73e0f812084219f476303580277d2b892eeef3a07e5007df5ec36b8a3a1',2172,724,'band kneeling twisting crunch','0985','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 940552a7-22c4-4889-a370-13ca0b620caa

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Geprüfter Bandanker / Load-rated band anchor (quantity 1), Matte / Mat (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Diagonaler Bandzug im hohen Kniestand
Summary: Die schräge Bauchmuskulatur beim Abbremsen einsetzen
Purpose: Die schräge Bauchmuskulatur beim Abbremsen einsetzen
Setup: Im hohen Kniestand auf einer Matte die rechte Seite zu einem geprüften Anker knapp über Schulterhöhe richten und das leichte Band beidhändig rechts fassen.
Starting position: Im hohen Kniestand auf einer Matte die rechte Seite zu einem geprüften Anker knapp über Schulterhöhe richten und das leichte Band beidhändig rechts fassen.
Ordered execution: 1. Im hohen Kniestand auf einer Matte die rechte Seite zu einem geprüften Anker knapp über Schulterhöhe richten und das leichte Band beidhändig rechts fassen.
2. Die Hände schräg vor dem Körper zur linken Hüfte führen und den Brustkorb leicht mitdrehen.
3. Langsam zurückführen und erst ohne Zug für die Gegenseite umdrehen.
Finish and reset: Langsam zurückführen und erst ohne Zug für die Gegenseite umdrehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüften nach vorn ausrichten; Ein geprüftes Band mit Abstand zum Kopf führen und nur im sicheren Kniestand üben
Quality criteria: Die Hüften nach vorn ausrichten. Ein geprüftes Band mit Abstand zum Kopf führen und nur im sicheren Kniestand üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüften nach vorn ausrichten. Den diagonalen Weg kürzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ein geprüftes Band mit Abstand zum Kopf führen und nur im sicheren Kniestand üben.
Prerequisites: Stoppsignal verstehen. Ein geprüftes Band mit Abstand zum Kopf führen und nur im sicheren Kniestand üben.
Fallback: Den diagonalen Weg kürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Tall kneeling diagonal band pull
Summary: Brake a diagonal pull with the obliques
Purpose: Brake a diagonal pull with the obliques
Setup: Kneel tall on a mat with the right side towards a checked anchor just above shoulder height and hold the light band in both hands on the right.
Starting position: Kneel tall on a mat with the right side towards a checked anchor just above shoulder height and hold the light band in both hands on the right.
Ordered execution: 1. Kneel tall on a mat with the right side towards a checked anchor just above shoulder height and hold the light band in both hands on the right.
2. Guide the hands diagonally down in front towards the left hip with a small chest turn.
3. Return slowly and remove tension before turning round to change sides.
Finish and reset: Return slowly and remove tension before turning round to change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips square; Use a checked band clear of the head and require a steady kneeling position
Quality criteria: Keep hips square. Use a checked band clear of the head and require a steady kneeling position.
Common mistakes and corrections: Control is lost. → Keep hips square. Shorten the diagonal.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a checked band clear of the head and require a steady kneeling position.
Prerequisites: Understand the stop signal. Use a checked band clear of the head and require a steady kneeling position.
Fallback: Shorten the diagonal
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Knees always on mat. Single band from fixed post at athlete''s right just above shoulder to clasped hands, diagonal pull to opposite hip.'),
  ('named/willow/standangle-v1.png','8196403ea11cae03a59856840c0e4204ace4f18f48de1a4607cbbb4e86c59c60',2172,724,'band standing twisting crunch','1005','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a5c511cf-33a5-4e6d-963f-4ab1456c5de3

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Balancieren / Balance, Rotieren / Rotate

German exercise reference
Name: Knieheben über Kreuz mit Band vor der Brust
Summary: Einbeinstand und diagonales Führen verbinden
Purpose: Einbeinstand und diagonales Führen verbinden
Setup: Aufrecht stehen und ein geprüftes leichtes Band mit beiden Händen vor der Brust etwas auseinanderziehen.
Starting position: Aufrecht stehen und ein geprüftes leichtes Band mit beiden Händen vor der Brust etwas auseinanderziehen.
Ordered execution: 1. Aufrecht stehen und ein geprüftes leichtes Band mit beiden Händen vor der Brust etwas auseinanderziehen.
2. Das linke Knie leicht anheben und beide Hände schräg in Richtung des linken Knies führen, die rechte Schulter dreht leicht mit.
3. Den Fuß kontrolliert abstellen, zur Mitte zurückkehren und zur Gegenseite wechseln.
Finish and reset: Den Fuß kontrolliert abstellen, zur Mitte zurückkehren und zur Gegenseite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Über dem Standfuß bleiben; Erst mit sicherem Einbeinstand üben und das Band vom Gesicht fernhalten
Quality criteria: Über dem Standfuß bleiben. Erst mit sicherem Einbeinstand üben und das Band vom Gesicht fernhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Über dem Standfuß bleiben. Die Fußspitze am Boden lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst mit sicherem Einbeinstand üben und das Band vom Gesicht fernhalten.
Prerequisites: Stoppsignal verstehen. Erst mit sicherem Einbeinstand üben und das Band vom Gesicht fernhalten.
Fallback: Die Fußspitze am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing cross-body knee lift with a band
Summary: Combine single-leg balance with a diagonal reach
Purpose: Combine single-leg balance with a diagonal reach
Setup: Stand tall and gently pull a checked light band apart between both hands in front of the chest.
Starting position: Stand tall and gently pull a checked light band apart between both hands in front of the chest.
Ordered execution: 1. Stand tall and gently pull a checked light band apart between both hands in front of the chest.
2. Lift the left knee a little and reach diagonally towards it with both hands, bringing the right shoulder slightly forward.
3. Set the foot down under control, return to centre and change sides.
Finish and reset: Set the foot down under control, return to centre and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stay over the supporting foot; Master single-leg balance first and keep the band well away from the face
Quality criteria: Stay over the supporting foot. Master single-leg balance first and keep the band well away from the face.
Common mistakes and corrections: Control is lost. → Stay over the supporting foot. Keep toes down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master single-leg balance first and keep the band well away from the face.
Prerequisites: Understand the stop signal. Master single-leg balance first and keep the band well away from the face.
Fallback: Keep toes down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing. Band between hands only, moving diagonally down toward raised left knee. No contact with legs.'),
  ('named/willow/vone-v1.png','a8f2ee1d31aecc89b3441d8c584769853d366bafd65ceafc2b84e68992e1f1d2',2172,724,'band alternating v-up','0969','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 952bb0a9-72f3-4349-97a1-41010a93e8ab

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Wechselndes Knieanziehen mit kurzem Bandcrunch
Summary: Ein Knie mit einer kleinen Rumpfbeugung verbinden
Purpose: Ein Knie mit einer kleinen Rumpfbeugung verbinden
Setup: Auf der Matte in Rückenlage beide Füße aufstellen und ein geprüftes leichtes Band über der Brust zwischen den Händen sanft spannen.
Starting position: Auf der Matte in Rückenlage beide Füße aufstellen und ein geprüftes leichtes Band über der Brust zwischen den Händen sanft spannen.
Ordered execution: 1. Auf der Matte in Rückenlage beide Füße aufstellen und ein geprüftes leichtes Band über der Brust zwischen den Händen sanft spannen.
2. Ein Knie anheben, die Schulterblätter etwas lösen und die Hände zum angehobenen Knie führen.
3. Den Oberkörper langsam ablegen, den Fuß aufstellen und dann wechseln.
Finish and reset: Den Oberkörper langsam ablegen, den Fuß aufstellen und dann wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken lang lassen; Einen Fuß immer am Boden lassen und das Band vom Gesicht fernhalten
Quality criteria: Den Nacken lang lassen. Einen Fuß immer am Boden lassen und das Band vom Gesicht fernhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken lang lassen. Den Kopf auf der Matte lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Einen Fuß immer am Boden lassen und das Band vom Gesicht fernhalten.
Prerequisites: Stoppsignal verstehen. Einen Fuß immer am Boden lassen und das Band vom Gesicht fernhalten.
Fallback: Den Kopf auf der Matte lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating single knee tuck with a short band curl
Summary: Coordinate one knee lift with a small trunk curl
Purpose: Coordinate one knee lift with a small trunk curl
Setup: Lie face up on a mat with both feet planted and gently stretch a checked light band between the hands above the chest.
Starting position: Lie face up on a mat with both feet planted and gently stretch a checked light band between the hands above the chest.
Ordered execution: 1. Lie face up on a mat with both feet planted and gently stretch a checked light band between the hands above the chest.
2. Raise one knee, lift the shoulder blades slightly and reach towards the lifted knee.
3. Lower the upper body slowly, plant the foot and then switch.
Finish and reset: Lower the upper body slowly, plant the foot and then switch.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Always keep one foot grounded and the band away from the face
Quality criteria: Keep the neck long. Always keep one foot grounded and the band away from the face.
Common mistakes and corrections: Control is lost. → Keep the neck long. Rest the head on the mat.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Always keep one foot grounded and the band away from the face.
Prerequisites: Understand the stop signal. Always keep one foot grounded and the band away from the face.
Fallback: Rest the head on the mat
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine, single band in hands ONLY. One foot stays planted and ONE bent knee lifts, opposite foot grounded.'),
  ('named/willow/vboth-v1.png','c2c55c0539ccc72b6be2baea7071e2abc1f402b681a0415c30b839307e82e5aa',2172,724,'band jack knife sit-up','0981','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: be74a5ce-6990-4762-94cd-258fa349a0cf

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Beidbeiniges Knieanziehen mit kurzem Bandcrunch
Summary: Beide Knie mit ruhigem Becken heranziehen
Purpose: Beide Knie mit ruhigem Becken heranziehen
Setup: Auf einer Matte in Rückenlage ein geprüftes leichtes Band über der Brust zwischen den Händen halten und die gebeugten Beine nacheinander anheben.
Starting position: Auf einer Matte in Rückenlage ein geprüftes leichtes Band über der Brust zwischen den Händen halten und die gebeugten Beine nacheinander anheben.
Ordered execution: 1. Auf einer Matte in Rückenlage ein geprüftes leichtes Band über der Brust zwischen den Händen halten und die gebeugten Beine nacheinander anheben.
2. Beide Knie leicht heranziehen und die Schulterblätter mit einem kurzen Griff zu den Knien etwas anheben.
3. Schultern ablegen und die Füße einzeln kontrolliert abstellen, dann das Band entspannen.
Finish and reset: Schultern ablegen und die Füße einzeln kontrolliert abstellen, dann das Band entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Ruhig weiteratmen; Erst nach sicherem einbeinigem Knieanziehen üben und bei Hohlkreuz abbrechen
Quality criteria: Ruhig weiteratmen. Erst nach sicherem einbeinigem Knieanziehen üben und bei Hohlkreuz abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Ruhig weiteratmen. Einen Fuß am Boden lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem einbeinigem Knieanziehen üben und bei Hohlkreuz abbrechen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem einbeinigem Knieanziehen üben und bei Hohlkreuz abbrechen.
Fallback: Einen Fuß am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Double knee tuck with a short band curl
Summary: Draw in both knees with a steady pelvis
Purpose: Draw in both knees with a steady pelvis
Setup: Lie face up on a mat holding a checked light band between the hands over the chest and lift the bent legs one at a time.
Starting position: Lie face up on a mat holding a checked light band between the hands over the chest and lift the bent legs one at a time.
Ordered execution: 1. Lie face up on a mat holding a checked light band between the hands over the chest and lift the bent legs one at a time.
2. Draw both knees in slightly while lifting the shoulder blades a little and reaching towards the knees.
3. Rest the shoulders down and lower one foot at a time under control before relaxing the band.
Finish and reset: Rest the shoulders down and lower one foot at a time under control before relaxing the band.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep breathing steadily; Master single knee tucks first and stop if the lower back arches
Quality criteria: Keep breathing steadily. Master single knee tucks first and stop if the lower back arches.
Common mistakes and corrections: Control is lost. → Keep breathing steadily. Keep one foot down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master single knee tucks first and stop if the lower back arches.
Prerequisites: Understand the stop signal. Master single knee tucks first and stop if the lower back arches.
Fallback: Keep one foot down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine, band only between hands. BOTH bent knees tuck at once in middle. Never hook a foot.'),
  ('named/willow/liftband-v2.png','9d292f4bf7a6edcd7aed6d06eb1b977818347fe7dc2596de9cc3d466f1deefdd',2149,732,'band lying straight leg raise','1002','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3531c918-1fa7-4828-a686-1f38561ab220

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüfte / Hips, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Wechselndes Beinheben in Rückenlage mit Miniband
Summary: Ein Bein bei ruhigem Becken anheben
Purpose: Ein Bein bei ruhigem Becken anheben
Setup: In Rückenlage auf der Matte ein geprüftes leichtes Miniband oberhalb beider Knie tragen und beide Beine lang ablegen.
Starting position: In Rückenlage auf der Matte ein geprüftes leichtes Miniband oberhalb beider Knie tragen und beide Beine lang ablegen.
Ordered execution: 1. In Rückenlage auf der Matte ein geprüftes leichtes Miniband oberhalb beider Knie tragen und beide Beine lang ablegen.
2. Die rechte Ferse etwas anheben, das Knie weich lassen und das linke Bein am Boden halten.
3. Die rechte Ferse langsam ablegen und erst dann das Bein wechseln.
Finish and reset: Die rechte Ferse langsam ablegen und erst dann das Bein wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Beckenknochen auf gleicher Höhe halten; Nur so weit heben, wie der Rücken ruhig aufliegt und das Band am Oberschenkel bleibt
Quality criteria: Die Beckenknochen auf gleicher Höhe halten. Nur so weit heben, wie der Rücken ruhig aufliegt und das Band am Oberschenkel bleibt.
Common mistakes and corrections: Kontrolle geht verloren. → Die Beckenknochen auf gleicher Höhe halten. Ohne Band üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur so weit heben, wie der Rücken ruhig aufliegt und das Band am Oberschenkel bleibt.
Prerequisites: Stoppsignal verstehen. Nur so weit heben, wie der Rücken ruhig aufliegt und das Band am Oberschenkel bleibt.
Fallback: Ohne Band üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating supine leg raise with a mini band
Summary: Lift one leg while keeping the pelvis still
Purpose: Lift one leg while keeping the pelvis still
Setup: Lie face up on a mat with a checked light mini band above both knees and both legs resting long.
Starting position: Lie face up on a mat with a checked light mini band above both knees and both legs resting long.
Ordered execution: 1. Lie face up on a mat with a checked light mini band above both knees and both legs resting long.
2. Lift the right heel slightly with a soft knee and keep the left leg grounded.
3. Lower the right heel slowly and only then change legs.
Finish and reset: Lower the right heel slowly and only then change legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the hips level; Limit the lift so the back stays steady and the loop stays on the thighs
Quality criteria: Keep the hips level. Limit the lift so the back stays steady and the loop stays on the thighs.
Common mistakes and corrections: Control is lost. → Keep the hips level. Practise without a band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Limit the lift so the back stays steady and the loop stays on the thighs.
Prerequisites: Understand the stop signal. Limit the lift so the back stays steady and the loop stays on the thighs.
Fallback: Practise without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying on back with head down, loop above knees around thighs. One straight leg slightly raised, other stays flat. Important: in each of the three panels the back of her head is fully resting ON the mat with eyes looking up, chin relaxed, NO curl or neck flexion. Only one leg lifts slightly. Band around both thighs.'),
  ('named/willow/bandcurl-v1.png','f37a63b60fe9ea35034ad102cb0a85b6eb1b37333f5b9584399383713d52f18f',2172,724,'rough band push sit-up','0992','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1735943f-f058-4e1e-950e-61fe78f1c4d7

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Kurzer Crunch mit Banddruck nach oben
Summary: Die Bauchmuskulatur beim kurzen Aufrollen einsetzen
Purpose: Die Bauchmuskulatur beim kurzen Aufrollen einsetzen
Setup: Auf einer Matte in Rückenlage beide Füße aufstellen und ein geprüftes leichtes Band mit gestreckten Armen über der Brust sanft auseinanderziehen.
Starting position: Auf einer Matte in Rückenlage beide Füße aufstellen und ein geprüftes leichtes Band mit gestreckten Armen über der Brust sanft auseinanderziehen.
Ordered execution: 1. Auf einer Matte in Rückenlage beide Füße aufstellen und ein geprüftes leichtes Band mit gestreckten Armen über der Brust sanft auseinanderziehen.
2. Die Hände senkrecht nach oben schieben und nur die Schulterblätter etwas anheben.
3. Die Schulterblätter langsam ablegen und die Bandspannung lösen.
Finish and reset: Die Schulterblätter langsam ablegen und die Bandspannung lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Blick nach oben richten; Beide Füße stehen lassen und das Band stets über der Brust fern vom Gesicht halten
Quality criteria: Den Blick nach oben richten. Beide Füße stehen lassen und das Band stets über der Brust fern vom Gesicht halten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Blick nach oben richten. Die Hände ohne Band heben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Füße stehen lassen und das Band stets über der Brust fern vom Gesicht halten.
Prerequisites: Stoppsignal verstehen. Beide Füße stehen lassen und das Band stets über der Brust fern vom Gesicht halten.
Fallback: Die Hände ohne Band heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short curl with an upward band reach
Summary: Engage the abdominals during a small curl
Purpose: Engage the abdominals during a small curl
Setup: Lie face up on a mat with both feet planted and arms extended above the chest gently pulling a checked light band apart.
Starting position: Lie face up on a mat with both feet planted and arms extended above the chest gently pulling a checked light band apart.
Ordered execution: 1. Lie face up on a mat with both feet planted and arms extended above the chest gently pulling a checked light band apart.
2. Reach straight up with both hands and lift only the shoulder blades slightly.
3. Lower the shoulder blades slowly and ease the tension.
Finish and reset: Lower the shoulder blades slowly and ease the tension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep looking up; Keep both feet planted and the band over the chest clear of the face
Quality criteria: Keep looking up. Keep both feet planted and the band over the chest clear of the face.
Common mistakes and corrections: Control is lost. → Keep looking up. Reach without a band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both feet planted and the band over the chest clear of the face.
Prerequisites: Understand the stop signal. Keep both feet planted and the band over the chest clear of the face.
Fallback: Reach without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Feet and hips fixed on mat throughout. Small shoulder blade lift. Band ONLY between hands directly above chest.'),
  ('named/willow/rollprep-v1.png','7e8437e68638e91f2b906bac862bf7a7fb2fddc6a0395d41d9bb4d1ddbf4826c',2149,732,'band assisted wheel rollerout','0971','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7f2b0ea6-d02a-43f4-ab10-5d5873afd261

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Bauchroller / Ab wheel (quantity 1), Matte / Mat (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Core / Core, secondary: Bauchmuskulatur / Abdominals, secondary: Latissimus / Lats, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Kurzes Ausrollen im Kniestand bis zur Wand
Summary: Die Rumpfspannung auf einem begrenzten Rollweg halten
Purpose: Die Rumpfspannung auf einem begrenzten Rollweg halten
Setup: Auf einer Matte vor einer festen Wand knien und ein geprüftes Bauchrad direkt unter den Schultern mit beiden Händen fassen, nur wenig Platz zur Wand lassen.
Starting position: Auf einer Matte vor einer festen Wand knien und ein geprüftes Bauchrad direkt unter den Schultern mit beiden Händen fassen, nur wenig Platz zur Wand lassen.
Ordered execution: 1. Auf einer Matte vor einer festen Wand knien und ein geprüftes Bauchrad direkt unter den Schultern mit beiden Händen fassen, nur wenig Platz zur Wand lassen.
2. Das Rad langsam wenige Zentimeter bis zum sanften Wandkontakt rollen und die Hüfte mitführen.
3. Mit ruhigem Rücken das Rad unter die Schultern zurückziehen und die Hüfte absetzen.
Finish and reset: Mit ruhigem Rücken das Rad unter die Schultern zurückziehen und die Hüfte absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen unten halten; Nur unter direkter Aufsicht nach stabilem Unterarmstütz auf ebener rutschfester Fläche üben und bei Hohlkreuz stoppen
Quality criteria: Die Rippen unten halten. Nur unter direkter Aufsicht nach stabilem Unterarmstütz auf ebener rutschfester Fläche üben und bei Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen unten halten. Im Kniestütz ohne Rad bleiben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Unterarmstütz auf ebener rutschfester Fläche üben und bei Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Unterarmstütz auf ebener rutschfester Fläche üben und bei Hohlkreuz stoppen.
Fallback: Im Kniestütz ohne Rad bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short kneeling ab wheel rollout to a wall stop
Summary: Hold trunk tension over a limited rolling distance
Purpose: Hold trunk tension over a limited rolling distance
Setup: Kneel on a mat facing a solid wall and grip a checked ab wheel with both hands under the shoulders just a short distance from the wall.
Starting position: Kneel on a mat facing a solid wall and grip a checked ab wheel with both hands under the shoulders just a short distance from the wall.
Ordered execution: 1. Kneel on a mat facing a solid wall and grip a checked ab wheel with both hands under the shoulders just a short distance from the wall.
2. Slowly roll forward a few centimetres until the wheel gently touches the wall, moving the hips along with it.
3. Pull the wheel back beneath the shoulders with a steady back and sit the hips back.
Finish and reset: Pull the wheel back beneath the shoulders with a steady back and sit the hips back.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs down; Require direct supervision, a steady forearm plank and a level non-slip surface and stop if the back arches
Quality criteria: Keep ribs down. Require direct supervision, a steady forearm plank and a level non-slip surface and stop if the back arches.
Common mistakes and corrections: Control is lost. → Keep ribs down. Hold kneeling support without a wheel.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady forearm plank and a level non-slip surface and stop if the back arches.
Prerequisites: Understand the stop signal. Require direct supervision, a steady forearm plank and a level non-slip surface and stop if the back arches.
Fallback: Hold kneeling support without a wheel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Strict side view, both knees on mat. Hands grip handles either side of one small ab wheel just in front of wall. Middle shows wheel touching wall. No band.')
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
INSERT INTO schema_migrations(version,name) VALUES (119,'bands_and_balls');
