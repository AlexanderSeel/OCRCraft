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
  ('cable alternate triceps extension','fdd1e5c21f25425e639cd9889bec55c920dc64ee540afba94b209480abaa98ca','0149','external-cable',NULL,'approved','resistance-band','low'),
  ('cable concentration curl','cc5c8b46d6263b784b4b77a9ddf400fd5537e703f0bb42081a45505d03f8932f','1631','external-cable',NULL,'approved','resistance-band','low'),
  ('cable concentration extension (on knee)','648932838639f6238b5cd0d7fdc75620130ca6ec20827baf52e10441f0a887fa','0152','external-cable',NULL,'approved','resistance-band','low'),
  ('cable drag curl','f94b2ef197acb5671670e9499a0808f731ecf45419c4feec72a902e5c0a8c718','1632','external-cable',NULL,'approved','resistance-band','low'),
  ('cable hammer curl (with rope)','ba4e47ddd0f5637ad47360469280ec9123fb7f3a75acc3ce7347b9af95de7b28','0165','external-cable',NULL,'approved','resistance-band','low'),
  ('cable high pulley overhead tricep extension','a11c2535248de2f80e0cc2cf42a4b6bb6abbd81e489ac57e817d1f45020cafa4','1722','external-cable',NULL,'approved','resistance-band','low'),
  ('cable incline pushdown','373a96b3e55bb3742354cfd467f60a77ca13a403c9a3e6d8534d130c9a296370','0172','external-cable',NULL,'approved','resistance-band','low'),
  ('cable incline triceps extension','dae5f3001907c9f1b16949fb5eae292e7b97c024d3d63415a243e4e160353e6d','0173','external-cable',NULL,'approved','resistance-band','low'),
  ('cable kickback','da2a1523b4b53b37dcce65155064e8274a0d6914b1fb87f9f966580f9f87d7cd','0860','external-cable',NULL,'approved','resistance-band','low'),
  ('cable kneeling triceps extension','61b167f97fc709fc4abb661644a5ac419ec33cb1d34e35922478663d7ac2f927','0176','external-cable',NULL,'approved','resistance-band','low'),
  ('cable lying bicep curl','707b00484395f0f13bae0bb4ee2604eada99994498065556516c7a9b10182130','1634','external-cable',NULL,'approved','resistance-band','low'),
  ('cable lying close-grip curl','fd1a794377b4d6ae1608618ed2c764aca25cb23f0b17c41491d71042f44cad4f','0182','external-cable',NULL,'approved','resistance-band','low'),
  ('cable lying triceps extension v. 2','9ff3ae107da9949f6349830a4bd6416cde50baed4a0de4bcdce943eb8764192b','0186','external-cable',NULL,'approved','resistance-band','low'),
  ('cable one arm curl','bff62dbf8317b889f0db12a5e855fb12596bf123bbf5bae8bebd5d3e4c82d6ee','0190','external-cable',NULL,'approved','resistance-band','low'),
  ('cable one arm reverse preacher curl','f860e69890a623583de44fd8265dcffb9f70d98d41f3836ec3e9122d57e363c5','1413','external-cable,external-preacher-bench',NULL,'approved','resistance-band','low'),
  ('cable one arm tricep pushdown','c77ee25f5f7308c9957c8176bcb109ae9c991fb129309a92d178a92b1818366f','1723','external-cable',NULL,'approved','resistance-band','low'),
  ('cable overhead curl','ad7232d5a6642dc1fe90b6d056e85fb5c4d3194b282b4166fe7f9962a927f980','1636','external-cable',NULL,'approved','resistance-band','low'),
  ('cable overhead curl on exercise ball','85d247f93308be1cce234c4dbaab40f5360f078d3dc1ce38bc5abc7082d03e6a','1637','external-cable,external-stability-ball',NULL,'approved','resistance-band','low'),
  ('cable overhead triceps extension (rope attachment)','764158a1cfaf00a89a25235461a9d584984e15e26994f1c595f9baef67d4d17b','0194','external-cable',NULL,'approved','resistance-band','low'),
  ('cable preacher curl','7cfede235c16ce4ac16126e92837f1506706f4ac0e23de9be52d9487f24115cf','0195','external-cable',NULL,'approved','resistance-band','low'),
  ('cable pulldown bicep curl','515a7c37659ba58512681112b2ace31fe1f84d488f171b74581381a37e805214','1638','external-cable',NULL,'approved','resistance-band','low'),
  ('cable pushdown','10728e8c9b75c42db405975692d7d9a7a9a0d70152d6e1989c5f502452da3c74','0201','external-cable',NULL,'approved','resistance-band','low'),
  ('cable pushdown (with rope attachment)','e3282821a794c46fcd42fc68fd77ce13c92b934c0acff568e5c7ae2260c95ea5','0200','external-cable',NULL,'approved','resistance-band','low'),
  ('cable reverse grip triceps pushdown (sz-bar) (with arm blaster)','0244fdae331969e2003171816dfc388efd9e1a003fd7a867b63a71ee77cff9ca','2406','external-cable',NULL,'approved','resistance-band','low'),
  ('cable reverse wrist curl','0e87b95b2d5095986ad066722c1e14812dabc6b7193ae2190a2805af26990951','0210','external-cable',NULL,'approved','resistance-band','low'),
  ('cable reverse-grip pushdown','898e3b915fffa66f6ea2673f24927643435686115052549b25a63d7a6ffe6e88','0207','external-cable',NULL,'approved','resistance-band','low'),
  ('cable rope hammer preacher curl','83fa5487d4a82de71c20de1cd8ebf80947ab8c3f45d7bfc260162e9db5390ba6','1639','external-cable,external-preacher-bench',NULL,'approved','resistance-band','low'),
  ('cable rope incline tricep extension','1e7b8fe5ab61643a45a3cb0cb571c038bdb54eee423bd3271085666593cf0135','1725','external-cable,external-incline-bench',NULL,'approved','resistance-band','low'),
  ('cable rope incline tricep extension - reverse variation','c446ddb8b4943ca8d6e523788bbcbadd3aaff17c9b5c06dd2286e865192a819d','vNPJbDA','external-cable,external-incline-bench',NULL,'approved','resistance-band','low'),
  ('cable rope lying on floor tricep extension','25be4d2b5a11cc1c47cb594fd22a6bc0c685e9caf7be7ea2c080618df69bb39a','1726','external-cable',NULL,'approved','resistance-band','low'),
  ('cable rope one arm hammer preacher curl','98771628d3ff94ce9157b50f3e657b7046d8bdf4724d77ebd8b8c09d1671ee08','1640','external-cable,external-preacher-bench',NULL,'approved','resistance-band','low'),
  ('cable seated curl','e68cfaeb93007f69d8e6950a43e778143a4d41e8e6860fb8f942e177e94b7505','1641','external-cable',NULL,'approved','resistance-band','low'),
  ('cable seated one arm concentration curl','50fc14b13ccc85f4d19278987cd2f808aec04387327dc7b7e9e411db262af787','1642','external-cable',NULL,'approved','resistance-band','low'),
  ('cable squatting curl','17c05ca863ead7e00643ebd9adc4b5ee9c31b6d71b7608c0b45f00e4959a292a','1644','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing back wrist curl','4e7322052c65866cee0abe9e26238cec168feabd9829206a4d63fc68cef5d2b3','0224','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing inner curl','0e7463bcb522293d2caf55a531c380b780a09a6d91e342252299408fbaa026a1','0229','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing one arm triceps extension','f55e517307ea324b7e189e7fb0807c1a8804be23b9c3200bdb7a16e8399043e6','0231','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing reverse grip one arm overhead tricep extension','23cd1132ef6e878db9328b21421ab4da6c39bb83c7858f85f0398376591daadb','1727','external-cable',NULL,'approved','resistance-band','low'),
  ('cable two arm curl on incline bench','afb5b48f6773dc12c4e700c67d83992495dec2ac2971b05bb165dee401483e53','1645','external-cable,external-incline-bench',NULL,'approved','resistance-band','low'),
  ('cable two arm tricep kickback','d8762f8c0d8ed0c0a16f36210bf9234f5859d91911243332977cc08e3a3b81c2','1728','external-cable',NULL,'approved','resistance-band','low'),
  ('cable wrist curl','a71ddc274137cf1420206cf14a29d55da4bd6412395f3942405b2046b1f76c69','0247','external-cable',NULL,'approved','resistance-band','low'),
  ('flexible cable triceps pushdown (v-bar)','78042cbfbd5803aefef10ce35a35fe7f9f8acb98de99e1d2abee0dd089e5becf','0241','external-cable',NULL,'approved','resistance-band','low')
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
  ('cable concentration curl','cable seated one arm concentration curl','Beide Varianten beugen den Arm im Sitzen am tiefen Kabel mit Ellenbogenstütze innen am Oberschenkel.'),
  ('cable lying bicep curl','cable lying close-grip curl','Trotz Enggriff im Titel beschreiben beide Anleitungen schulterbreiten Untergriff auf der Flachbank.'),
  ('cable reverse-grip pushdown','cable reverse grip triceps pushdown (sz-bar) (with arm blaster)','Beide Anleitungen nennen eine gerade Stange und beidarmiges Trizepsdrücken im Untergriff ohne zusätzliche Armstütze.'),
  ('cable rope incline tricep extension','cable rope incline tricep extension - reverse variation','Der Umkehrzusatz ändert die beschriebene Griffhaltung am Seil und die Streckrichtung nicht.'),
  ('cable overhead triceps extension (rope attachment)','cable high pulley overhead tricep extension','Beidarmiges Strecken mit Seil über Kopf vom hohen Block im Stand mit dem Rücken zur Rolle.'),
  ('cable reverse-grip pushdown','cable pulldown bicep curl','Der bezeichnete Bizepscurl führt laut Text am hohen Block im Untergriff mit fixierten Oberarmen bis zu den Oberschenkeln. Die beschriebene Streckung entspricht dem Trizepsdrücken im Untergriff.')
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
  ('focus','1631','cable concentration curl','cc5c8b46d6263b784b4b77a9ddf400fd5537e703f0bb42081a45505d03f8932f',16,'main','strength','strength','strength','pull','biceps,forearms-grip','unilateral','sagittal',1,'cable-handle,external-cable,flat-bench','low','medium','low'),
  ('drag','1632','cable drag curl','f94b2ef197acb5671670e9499a0808f731ecf45419c4feec72a902e5c0a8c718',18,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'cable-bar,external-cable','low','high','low'),
  ('hammer','0165','cable hammer curl (with rope)','ba4e47ddd0f5637ad47360469280ec9123fb7f3a75acc3ce7347b9af95de7b28',16,'main','strength','strength','strength','pull','forearms-grip,biceps,upper-arms','bilateral','sagittal',1,'cable-rope,external-cable','low','medium','low'),
  ('lie','1634','cable lying bicep curl','707b00484395f0f13bae0bb4ee2604eada99994498065556516c7a9b10182130',18,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'cable-bar,external-cable,flat-bench','low','high','low'),
  ('one','0190','cable one arm curl','bff62dbf8317b889f0db12a5e855fb12596bf123bbf5bae8bebd5d3e4c82d6ee',16,'main','strength','strength','strength','pull','biceps,forearms-grip','unilateral','sagittal',1,'cable-handle,external-cable','low','medium','low'),
  ('reverse','1413','cable one arm reverse preacher curl','f860e69890a623583de44fd8265dcffb9f70d98d41f3836ec3e9122d57e363c5',18,'main','strength','strength','strength','pull','forearms-grip,biceps,upper-arms','unilateral','sagittal',1,'cable-handle,external-cable,external-preacher-bench','low','high','low'),
  ('high','1636','cable overhead curl','ad7232d5a6642dc1fe90b6d056e85fb5c4d3194b282b4166fe7f9962a927f980',18,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'cable-bar,external-cable','low','high','low'),
  ('sit','1637','cable overhead curl on exercise ball','85d247f93308be1cce234c4dbaab40f5360f078d3dc1ce38bc5abc7082d03e6a',18,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'cable-bar,external-cable,flat-bench','low','high','low'),
  ('preacher','0195','cable preacher curl','7cfede235c16ce4ac16126e92837f1506706f4ac0e23de9be52d9487f24115cf',16,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'cable-bar,external-cable,external-preacher-bench','low','medium','low'),
  ('pad','1639','cable rope hammer preacher curl','83fa5487d4a82de71c20de1cd8ebf80947ab8c3f45d7bfc260162e9db5390ba6',16,'main','strength','strength','strength','pull','forearms-grip,biceps,upper-arms','bilateral','sagittal',1,'cable-rope,external-cable,external-preacher-bench','low','medium','low'),
  ('single','1640','cable rope one arm hammer preacher curl','98771628d3ff94ce9157b50f3e657b7046d8bdf4724d77ebd8b8c09d1671ee08',18,'main','strength','strength','strength','pull','forearms-grip,biceps,upper-arms','unilateral','sagittal',1,'cable-rope,external-cable,external-preacher-bench','low','high','low'),
  ('seat','1641','cable seated curl','e68cfaeb93007f69d8e6950a43e778143a4d41e8e6860fb8f942e177e94b7505',16,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'cable-bar,external-cable','low','medium','low'),
  ('squat','1644','cable squatting curl','17c05ca863ead7e00643ebd9adc4b5ee9c31b6d71b7608c0b45f00e4959a292a',18,'main','strength','strength','strength','pull,squat','biceps,forearms-grip,quadriceps,glutes,core','bilateral','sagittal',1,'cable-bar,external-cable','low','high','low'),
  ('inner','0229','cable standing inner curl','0e7463bcb522293d2caf55a531c380b780a09a6d91e342252299408fbaa026a1',16,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'cable-handle,external-cable','low','medium','low'),
  ('incline','1645','cable two arm curl on incline bench','afb5b48f6773dc12c4e700c67d83992495dec2ac2971b05bb165dee401483e53',18,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'cable-handle,external-cable,external-incline-bench','low','high','low'),
  ('wrist','0210','cable reverse wrist curl','0e87b95b2d5095986ad066722c1e14812dabc6b7193ae2190a2805af26990951',16,'main','strength','strength','strength','push','forearms-grip','bilateral','sagittal',1,'cable-bar,external-cable,flat-bench','low','medium','low'),
  ('stand','0224','cable standing back wrist curl','4e7322052c65866cee0abe9e26238cec168feabd9829206a4d63fc68cef5d2b3',16,'main','strength','strength','strength','push','forearms-grip','bilateral','sagittal',1,'cable-bar,external-cable','low','medium','low'),
  ('flex','0247','cable wrist curl','a71ddc274137cf1420206cf14a29d55da4bd6412395f3942405b2046b1f76c69',16,'main','strength','strength','strength','pull','forearms-grip','bilateral','sagittal',1,'cable-bar,external-cable,flat-bench','low','medium','low'),
  ('alternate','0149','cable alternate triceps extension','fdd1e5c21f25425e639cd9889bec55c920dc64ee540afba94b209480abaa98ca',18,'main','strength','strength','strength','push','triceps,forearms-grip','alternating','sagittal',1,'cable-handle,external-cable','low','high','low'),
  ('brace','0152','cable concentration extension (on knee)','648932838639f6238b5cd0d7fdc75620130ca6ec20827baf52e10441f0a887fa',18,'main','strength','strength','strength','push','triceps,forearms-grip','unilateral','sagittal',1,'cable-handle,external-cable,flat-bench','low','high','low'),
  ('lean','0172','cable incline pushdown','373a96b3e55bb3742354cfd467f60a77ca13a403c9a3e6d8534d130c9a296370',18,'main','strength','strength','strength','push','triceps,forearms-grip','bilateral','sagittal',1,'cable-bar,external-cable','low','high','low'),
  ('lift','0173','cable incline triceps extension','dae5f3001907c9f1b16949fb5eae292e7b97c024d3d63415a243e4e160353e6d',18,'main','strength','strength','strength','push','triceps,forearms-grip','bilateral','sagittal',1,'cable-bar,external-cable','low','high','low'),
  ('kick','0860','cable kickback','da2a1523b4b53b37dcce65155064e8274a0d6914b1fb87f9f966580f9f87d7cd',16,'main','strength','strength','strength','push,hinge','triceps,core,rear-delts','unilateral','sagittal',1,'cable-handle,external-cable','low','medium','low'),
  ('kneel','0176','cable kneeling triceps extension','61b167f97fc709fc4abb661644a5ac419ec33cb1d34e35922478663d7ac2f927',18,'main','strength','strength','strength','push','triceps,forearms-grip','bilateral','sagittal',1,'cable-rope,external-cable,mat','low','high','low'),
  ('supine','0186','cable lying triceps extension v. 2','9ff3ae107da9949f6349830a4bd6416cde50baed4a0de4bcdce943eb8764192b',18,'main','strength','strength','strength','push','triceps,forearms-grip','bilateral','sagittal',1,'cable-rope,external-cable,flat-bench','low','high','low'),
  ('push','1723','cable one arm tricep pushdown','c77ee25f5f7308c9957c8176bcb109ae9c991fb129309a92d178a92b1818366f',16,'main','strength','strength','strength','push','triceps,forearms-grip','unilateral','sagittal',1,'cable-handle,external-cable','low','medium','low'),
  ('over','0194','cable overhead triceps extension (rope attachment)','764158a1cfaf00a89a25235461a9d584984e15e26994f1c595f9baef67d4d17b',18,'main','strength','strength','strength','push','triceps,forearms-grip','bilateral','sagittal',1,'cable-rope,external-cable','low','high','low'),
  ('press','0201','cable pushdown','10728e8c9b75c42db405975692d7d9a7a9a0d70152d6e1989c5f502452da3c74',16,'main','strength','strength','strength','push','triceps,forearms-grip','bilateral','sagittal',1,'cable-bar,external-cable','low','medium','low'),
  ('split','0200','cable pushdown (with rope attachment)','e3282821a794c46fcd42fc68fd77ce13c92b934c0acff568e5c7ae2260c95ea5',16,'main','strength','strength','strength','push','triceps,forearms-grip','bilateral','sagittal',1,'cable-rope,external-cable','low','medium','low'),
  ('under','0207','cable reverse-grip pushdown','898e3b915fffa66f6ea2673f24927643435686115052549b25a63d7a6ffe6e88',18,'main','strength','strength','strength','push','triceps,forearms-grip','bilateral','sagittal',1,'cable-bar,external-cable','low','high','low'),
  ('slant','1725','cable rope incline tricep extension','1e7b8fe5ab61643a45a3cb0cb571c038bdb54eee423bd3271085666593cf0135',18,'main','strength','strength','strength','push','triceps,forearms-grip','bilateral','sagittal',1,'cable-rope,external-cable,external-incline-bench','low','high','low'),
  ('floor','1726','cable rope lying on floor tricep extension','25be4d2b5a11cc1c47cb594fd22a6bc0c685e9caf7be7ea2c080618df69bb39a',18,'main','strength','strength','strength','push','triceps,forearms-grip','bilateral','sagittal',1,'cable-rope,external-cable,mat','low','high','low'),
  ('reach','0231','cable standing one arm triceps extension','f55e517307ea324b7e189e7fb0807c1a8804be23b9c3200bdb7a16e8399043e6',18,'main','strength','strength','strength','push','triceps,forearms-grip','unilateral','sagittal',1,'cable-handle,external-cable','low','high','low'),
  ('up','1727','cable standing reverse grip one arm overhead tricep extension','23cd1132ef6e878db9328b21421ab4da6c39bb83c7858f85f0398376591daadb',18,'main','strength','strength','strength','push','triceps,forearms-grip','unilateral','sagittal',1,'cable-handle,external-cable','low','high','low'),
  ('both','1728','cable two arm tricep kickback','d8762f8c0d8ed0c0a16f36210bf9234f5859d91911243332977cc08e3a3b81c2',18,'main','strength','strength','strength','push,hinge','triceps,core,rear-delts','bilateral','sagittal',1,'cable-handle,external-cable','low','high','low'),
  ('vee','0241','flexible cable triceps pushdown (v-bar)','78042cbfbd5803aefef10ce35a35fe7f9f8acb98de99e1d2abee0dd089e5becf',16,'main','strength','strength','strength','push','triceps,forearms-grip','bilateral','sagittal',1,'cable-v,external-cable','low','medium','low')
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
  ('focus','de','Konzentrationscurl am tiefen Kabel auf der Flachbank','Den Ellenbogen mit abgestütztem Oberarm beugen','Auf der Flachbank vor dem tiefen Kabel sitzen und den Oberarm innen am Oberschenkel abstützen während die Hand den Einzelgriff von unten hält.','Die Hand mit geradem Handgelenk zur Schulter führen und den Oberarm ruhig lassen.','Den Griff langsam zurückführen und erst nach Entlastung die Seite wechseln.','Die freie Hand bleibt am anderen Oberschenkel','Unter direkter Aufsicht mit sicherer Auflage üben und bei Ellenbogendruck stoppen','Die untere Armstreckung begrenzen','Die obere Position kurz halten'),
  ('focus','en','Flat bench low cable concentration curl','Bend the elbow with the upper arm braced','Sit on a flat bench facing the low cable and brace the upper arm on the inner thigh holding the grip palm up.','Curl the hand toward the shoulder with the wrist straight and upper arm still.','Return the handle slowly and change sides only after unloading.','Rest the free hand on the opposite thigh','Use direct supervision with firm support and stop for elbow pressure','Limit the bottom extension','Pause briefly at the top'),
  ('drag','de','Körpernaher Stangencurl am tiefen Kabel','Den Bizeps bei engem Stangenweg kräftigen','Vor der tiefen Rolle die gerade Stange schulterbreit im Untergriff vor den Oberschenkeln halten.','Die Stange dicht am Körper hochführen und die Ellenbogen dabei ein wenig hinter den Rumpf gleiten lassen.','Die Ellenbogen neben die Rippen zurückbringen und die Stange langsam senken.','Die Schultern bleiben tief','Nur unter direkter Aufsicht nach stabilem Grundcurl üben und bei Schulterziehen anhalten','Die Ellenbogen neben dem Körper lassen','Den Rückweg stärker bremsen'),
  ('drag','en','Close-path low cable drag curl','Strengthen the biceps with the bar close to the body','Face the low pulley holding a straight bar underhand at shoulder width in front of the thighs.','Curl the bar close to the body letting the elbows slide a little behind the trunk.','Bring the elbows back beside the ribs and lower the bar slowly.','Keep shoulders low','Use direct supervision after steady basic curls and stop for shoulder pulling','Keep elbows beside the trunk','Brake the descent more slowly'),
  ('hammer','de','Hammercurl im Stand mit Seil am Kabel','Die Armbeuger mit parallelen Händen kräftigen','Vor der tiefen Rolle je ein Seilende mit Daumen oben neben den Oberschenkeln halten.','Beide Ellenbogen beugen und die Seilenden mit ruhigen Oberarmen vor die Schultern bringen.','Die Hände parallel zu den Oberschenkeln zurückführen und den Gewichtsblock sanft absetzen.','Die Handgelenke bleiben gerade','Unter direkter Aufsicht mit trockenem Seilgriff üben und bei Rutschen abbrechen','Nur den mittleren Bogen beugen','Die Seilenden oben kurz halten'),
  ('hammer','en','Standing cable rope hammer curl','Strengthen the elbow flexors with parallel hands','Face the low pulley taking one rope end beside each thigh with thumbs up.','Bend both elbows bringing the rope ends toward the shoulders with upper arms still.','Return both hands in parallel to the thighs and settle the stack gently.','Keep wrists straight','Use direct supervision with a dry rope grip and stop if slipping occurs','Curl through the middle arc only','Pause with the rope ends high'),
  ('lie','de','Kabelcurl mit gerader Stange in Rückenlage auf der Flachbank','Den Bizeps mit aufliegendem Rücken belasten','Mit den Füßen zur tiefen Rolle auf der Flachbank liegen und die Stange im schulterbreiten Untergriff über den Oberschenkeln übernehmen.','Mit angelegten Oberarmen die Stange in Richtung Brust beugen.','Die Ellenbogen langsam öffnen und die Stange mit Unterstützung zurückgeben.','Das Kabel bleibt frei über den Beinen','Nur unter direkter Fachsicherung mit geübter Übergabe beginnen und bei Kontakt des Kabels stoppen','Den oberen Weg verkürzen','Die Stange langsamer absenken'),
  ('lie','en','Supine flat bench straight-bar cable curl','Load the biceps with the back supported','Lie on a flat bench with feet toward the low pulley receiving the bar above the thighs in a shoulder-width underhand grip.','Keep upper arms down and curl the bar toward the chest.','Open the elbows slowly and hand the bar back with assistance.','Keep the cable clear above the legs','Require direct expert spotting after a rehearsed handoff and stop if the cable touches the body','Shorten the top of the curl','Lower the bar more slowly'),
  ('one','de','Einarmiger Untergriffcurl im Stand am Kabel','Den Ellenbogen ohne Rumpfschwung beugen','Vor der tiefen Rolle aufrecht stehen und den Einzelgriff mit Handfläche nach vorne neben dem Oberschenkel halten.','Den Griff mit festem Oberarm zur gleichseitigen Schulter führen.','Den Arm langsam wieder öffnen und vor dem Handwechsel die Last absetzen.','Die freie Hand ruht an der Hüfte','Unter direkter Aufsicht mit stabilem Stand üben und bei seitlichem Ausweichen anhalten','Die Beugung verkleinern','Den Rückweg kurz unterbrechen'),
  ('one','en','Standing single-arm underhand cable curl','Bend one elbow without trunk momentum','Stand tall facing the low pulley holding the single grip beside the thigh with palm forward.','Curl the handle toward the same shoulder with the upper arm still.','Slowly open the arm again and settle the load before changing hands.','Rest the free hand on the hip','Use direct supervision with steady footing and stop for sideways sway','Use less elbow bend','Pause briefly on the return'),
  ('reverse','de','Einarmiger Obergriffcurl am Kabel mit Curlpult','Die Unterarmmuskulatur mit gestütztem Oberarm einsetzen','Am Curlpult den Oberarm vollständig auflegen und den tiefen Einzelgriff mit Handfläche nach unten fassen.','Den Ellenbogen beugen und den Handrücken bei geradem Handgelenk zur Schulter führen.','Den Griff langsam zur Rolle zurückbringen und vor dem Wechsel entlasten.','Der Daumen umschließt den Griff','Nur unter direkter Aufsicht nach Anpassung des Pults üben und bei Handgelenkknick aufhören','Mit geringerem Widerstand beginnen','Die Beugung in der Mitte kurz halten'),
  ('reverse','en','Single-arm overhand cable preacher curl','Engage the forearm muscles with upper arm support','Rest the upper arm fully on the preacher pad and take the low single grip palm down.','Bend the elbow bringing the back of the hand toward the shoulder with a straight wrist.','Guide the grip slowly toward the pulley and unload before switching sides.','Wrap the thumb around the grip','Require direct supervision with a fitted pad and stop if the wrist bends','Begin with less resistance','Pause halfway through the curl'),
  ('high','de','Hoher Kabelcurl im Stand mit Stange vor der Brust','Die Arme bei angehobenen Ellenbogen beugen','Vor der hohen Rolle die gerade Stange im Untergriff mit den Armen schräg nach vorne oben halten.','Mit ruhigen Oberarmen die Stange im Bogen zum oberen Brustkorb ziehen und Abstand zum Gesicht lassen.','Die Ellenbogen kontrolliert öffnen und die Stange zurück zur Rolle führen.','Der Kopf bleibt hinter der Stangenbahn','Nur unter direkter Aufsicht mit leichtem Zug und freier Bahn üben und bei Annäherung ans Gesicht stoppen','Die Oberarme etwas tiefer halten','Den Rückweg verlangsamen'),
  ('high','en','Standing high cable curl with bar in front of chest','Curl with elevated elbows','Face the high pulley holding a straight bar underhand with arms reaching diagonally forward and up.','Keep the upper arms steady curling the bar toward the upper chest well clear of the face.','Open the elbows under control and guide the bar back toward the pulley.','Keep the head behind the bar path','Require direct supervision with light tension and clear travel and stop if the bar nears the face','Lower the upper arms a little','Slow the return'),
  ('sit','de','Hoher Kabelcurl im aufrechten Sitz auf der Flachbank','Bei festem Sitz gegen den erhöhten Zug beugen','Auf der festen Flachbank vor der hohen Rolle sitzen und die Stange von unten mit leicht angehobenen Oberarmen nehmen.','Die Unterarme zur Brust beugen und die Stange deutlich vor dem Gesicht halten.','Die Arme langsam nach vorne oben öffnen und die Last gesichert ablegen.','Die Füße bleiben breit aufgestellt','Nur mit direkter Fachsicherung nach sicherer Stangenübernahme üben und bei Rücklage abbrechen','Die Griffhöhe reduzieren','Die gebeugte Position kurz halten'),
  ('sit','en','Upright seated high cable curl on a flat bench','Curl against a raised cable with a stable seat','Sit on a fixed flat bench facing the high pulley holding the bar from below with upper arms slightly raised.','Curl the forearms toward the chest keeping the bar well clear of the face.','Open the arms slowly forward and up and park the load securely.','Keep the feet planted wide','Require direct expert spotting after safe bar pickup and stop for backward lean','Lower the grip position','Pause with elbows bent'),
  ('preacher','de','Beidarmiger Kabelcurl im Untergriff am Curlpult','Beide Oberarme beim Beugen abstützen','Am angepassten Curlpult sitzen und mit aufgelegten Oberarmen die tiefe Stange schulterbreit von unten fassen.','Beide Hände gleichzeitig zu den Schultern bewegen und die Ellenbogen am Polster halten.','Die Stange gebremst zurückführen und vor vollständiger Ellenbogenstreckung stoppen.','Die Schultern bleiben entspannt','Nur unter direkter Aufsicht mit freier Stangenbahn vor dem Pult üben und bei Gelenkdruck aufhören','Den unteren Weg begrenzen','Das Absenken verlängern'),
  ('preacher','en','Two-arm underhand cable preacher curl','Support both upper arms during the curl','Sit at a fitted preacher bench with upper arms supported holding the low bar underhand at shoulder width.','Bring both hands toward the shoulders together keeping the elbows on the pad.','Brake the bar back stopping just before full elbow extension.','Keep shoulders relaxed','Use direct supervision with bar clearance in front of the pad and stop for joint pressure','Limit the lower range','Lengthen the descent'),
  ('pad','de','Beidarmiger Hammercurl am Curlpult mit Kabelseil','Die Unterarme bei aufgelegten Oberarmen in Neutralstellung belasten','Am Curlpult vor der tiefen Rolle beide Oberarme ablegen und je ein Seilende mit Daumen oben nehmen.','Die Hände parallel zu den Schultern bewegen und die Ellenbogen aufliegen lassen.','Die Seilenden langsam nach vorne führen und eine kleine Ellenbogenbeugung behalten.','Die Unterarme bleiben parallel','Nur unter direkter Aufsicht mit passender Pultkante üben und bei Abrutschen stoppen','Den oberen Weg verkürzen','Die Rückkehr in der Mitte kurz halten'),
  ('pad','en','Two-arm cable rope hammer preacher curl','Load the forearms in neutral with upper arms supported','Rest both upper arms on the preacher pad facing the low pulley and take one rope end per hand with thumbs up.','Curl the hands in parallel toward the shoulders with elbows supported.','Reach forward slowly with the rope ends retaining a slight elbow bend.','Keep the forearms parallel','Use direct supervision with the pad edge fitted and stop if slipping occurs','Shorten the top of the arc','Pause halfway through the return'),
  ('single','de','Einarmiger Hammercurl am Curlpult mit Seilgriff','Den Arm mit einem neutralen Seilgriff beugen','Am Curlpult einen Oberarm ablegen und den für Einhandzug geeigneten Seilgriff der tiefen Rolle mit Daumen oben nehmen.','Die Hand zur gleichen Schulter führen und die freie Hand am Pult abstützen.','Den Ellenbogen langsam öffnen und das Kabel vor dem Handwechsel entlasten.','Der Daumen bleibt oben','Nur unter direkter Aufsicht mit geprüftem Einhandseil beginnen und bei Griffverlust stoppen','Mit beiden Armen am geeigneten Seil üben','Am oberen Punkt kurz halten'),
  ('single','en','Single-arm rope cable hammer preacher curl','Bend one elbow with a neutral rope grip','Support one upper arm on the preacher pad taking a rope grip rated for one hand from the low pulley with thumb up.','Curl toward the same shoulder bracing the free hand on the pad.','Open the elbow slowly and unload the cable before changing hands.','Keep the thumb up','Require direct supervision with an inspected single-hand rope and stop for grip loss','Use both arms with a suitable rope','Pause at the top'),
  ('seat','de','Beidarmiger Stangencurl am Sitzkabel','Beide Ellenbogen im aufrechten Sitz beugen','Auf dem Sitz des tiefen Kabelzugs die Füße aufstellen und die Stange von unten über den Oberschenkeln fassen.','Die Ellenbogen neben den Rippen halten und die Stange in Richtung Brust beugen.','Die Hände kontrolliert bis knapp über die Beine zurückführen.','Der Rücken bleibt aufrecht','Unter direkter Aufsicht nur bei freiem Kabelweg über den Knien üben und bei Zurücklehnen anhalten','Mit kleinerem Bogen arbeiten','Den Rückweg stärker bremsen'),
  ('seat','en','Two-arm seated cable bar curl','Bend both elbows while sitting tall','Sit at the low cable station planting the feet and taking the bar from below above the thighs.','Keep the elbows by the ribs curling the bar toward the chest.','Guide the hands back under control to just above the legs.','Stay upright through the back','Use direct supervision with the cable clear of the knees and stop if leaning back','Use a smaller arc','Brake the return more slowly'),
  ('squat','de','Kabelcurl mit gehaltener flacher Kniebeuge','Die Beine stabil halten und die Arme beugen','Mit schulterbreitem Stand die tiefe Stange im Untergriff nehmen und eine flache Kniebeuge einnehmen.','Bei ruhigen Knien die Stange mit körpernahen Ellenbogen zur Brust beugen.','Die Arme kontrolliert öffnen und mit ganz aufgesetzten Füßen aufstehen.','Die Knie zeigen in Fußrichtung','Nur unter direkter Aufsicht nach stabilem Standcurl und freier Kniebeuge üben und bei Fersenhebung stoppen','Den Curl im Stand üben','Die flache Beuge etwas länger halten'),
  ('squat','en','Cable curl with a shallow squat hold','Keep the legs steady while curling the arms','Stand shoulder width taking the low bar underhand and settle into a shallow squat.','Keep knees steady and curl toward the chest with elbows close.','Open the arms under control and stand on both whole feet.','Align knees with the feet','Require direct supervision after steady standing curls and free squats and stop if heels lift','Curl from standing','Hold the shallow squat slightly longer'),
  ('inner','de','Doppelkabelcurl mit leichtem Zug zur Mitte','Beide Griffe mit den Armbeugern zur Mitte führen','Zwischen den tiefen Kabeln die Einzelgriffe im Untergriff seitlich neben den Hüften halten.','Die Griffe mit ruhigen Ellenbogen im Bogen etwas nach innen zu den Schultern führen.','Die Hände gleichmäßig nach unten außen zurückführen und getrennt halten.','Die Schultern bleiben tief','Unter direkter Aufsicht mit gleichen Zuggewichten beginnen und bei ungleicher Führung abbrechen','Nur gerade nach oben beugen','Die Hände oben kurz stabilisieren'),
  ('inner','en','Inward twin-cable curl','Draw both handles slightly inward using the elbow flexors','Stand between low cables holding the individual grips underhand beside the hips.','Curl slightly inward toward the shoulders with elbows steady.','Return the hands evenly down and out keeping them separate.','Keep shoulders low','Use direct supervision with equal loads and stop for uneven movement','Curl straight upward only','Steady the hands briefly at the top'),
  ('incline','de','Curl mit zwei Kabelgriffen auf der Schrägbank','Den Bizeps mit angelehntem Rücken einsetzen','Die Schrägbank zwischen den tiefen Kabeln sichern und mit angelehntem Rücken die Griffe neben dem Sitz von unten nehmen.','Beide Ellenbogen beugen und die Hände ohne Schultervorschub anheben.','Die Griffe langsam neben den Sitz senken und gesichert abgeben.','Die Oberarme bleiben neben dem Körper','Nur mit direkter Fachsicherung bei sicherer Übergabe üben und bei Schulterziehen stoppen','Die Lehne steiler einstellen lassen','Die Rückkehr verlangsamen'),
  ('incline','en','Incline bench curl with two cable handles','Work the biceps with the back supported','Secure the incline bench between low cables and support the back taking the handles underhand beside the seat.','Bend both elbows lifting the hands without rolling the shoulders forward.','Lower the grips slowly beside the seat and hand them off securely.','Keep the upper arms beside the body','Require direct expert spotting with a safe handoff and stop for shoulder pulling','Have the backrest set steeper','Slow the return'),
  ('wrist','de','Handgelenkstrecken im Sitz am tiefen Kabel','Die Handrücken mit aufgelegten Unterarmen anheben','Auf der Flachbank sitzen und die Unterarme mit der tiefen Stange im Obergriff so auf die Oberschenkel legen dass die Hände frei bleiben.','Die Handrücken durch einen kleinen Bogen anheben und die Finger geschlossen halten.','Die Stange langsam bis zur geraden Handstellung sinken lassen.','Die Unterarme behalten Kontakt','Unter direkter Aufsicht mit sehr leichter Last üben und bei Gelenkdruck aufhören','Nur die gerade Stellung halten','Die obere Position kurz stabilisieren'),
  ('wrist','en','Seated low cable wrist extension','Lift the backs of the hands with forearms supported','Sit on a flat bench holding the low bar overhand with forearms on the thighs and hands free of the knees.','Lift the backs of both hands in a small arc keeping the fingers closed.','Let the bar descend slowly to neutral wrists.','Keep forearms in contact','Use direct supervision with very light resistance and stop for joint pressure','Hold neutral only','Steady briefly at the top'),
  ('stand','de','Kurzes Handgelenkstrecken im Stand am Kabel','Die Unterarmstrecker im Stand ansteuern','Vor der tiefen Rolle die gerade Stange von oben greifen und die Ellenbogen neben den Rippen beugen.','Die Handrücken bei waagerechten Unterarmen ein kleines Stück nach oben führen.','Mit geschlossenem Griff bis zur neutralen Handstellung zurückkommen.','Die Ellenbogen bleiben ruhig','Unter direkter Aufsicht mit sehr geringem Zug üben und bei Zittern anhalten','Die Unterarme im Sitz abstützen','Den kleinen Rückweg verlangsamen'),
  ('stand','en','Short standing cable wrist extension','Engage the forearm extensors in standing','Stand facing the low pulley holding a straight bar overhand with elbows bent beside the ribs.','Raise the backs of the hands slightly with forearms horizontal.','Keep the grip closed as the wrists return to neutral.','Hold elbows still','Use direct supervision with very little resistance and stop for shaking','Support the forearms while seated','Slow the small return'),
  ('flex','de','Handgelenkbeugen mit Unterarmauflage am tiefen Kabel','Die Handflächen bei ruhigen Unterarmen anheben','An der Flachbank vor dem tiefen Kabel sitzen und beide Unterarme mit der Stange im Untergriff auf den Oberschenkeln ablegen.','Die Handflächen leicht nach oben beugen und die Stange vollständig umfassen.','Die Stange langsam bis zur neutralen Stellung absenken und die Spannung lösen.','Die Hände ragen frei über die Knie','Nur unter direkter Aufsicht mit sehr leichter Last beginnen und bei Unterarmziehen abbrechen','Die Handgelenke nur gerade halten','Oben kurz stabilisieren'),
  ('flex','en','Supported low cable wrist flexion','Lift the palms with forearms still','Sit on a flat bench facing the low pulley resting both forearms on the thighs with the bar in an underhand grip.','Curl the palms slightly upward maintaining a full grip on the bar.','Lower the bar slowly to neutral and release the tension.','Let hands extend freely beyond the knees','Use direct supervision with very light resistance and stop for forearm strain','Hold wrists straight only','Steady briefly at the top'),
  ('alternate','de','Abwechselndes Armstrecken nach hinten am Kabel','Die Ellenbogen im Wechsel bei ruhigem Oberarm strecken','Im kurzen Schrittstand vor dem tiefen Block leicht vorbeugen und den Einzelgriff bei gebeugtem Ellenbogen an der Seite halten.','Den Unterarm nach hinten strecken und dabei die freie Hand am vorderen Oberschenkel abstützen.','Den Ellenbogen wieder beugen und nach vollständiger Entlastung zur anderen Seite wechseln.','Den Oberarm in Rumpfnähe halten','Nur unter direkter Aufsicht mit geübtem Griffwechsel beginnen und bei Rumpfdrehung stoppen','Eine Seite pro Satz üben','Die Streckung kurz halten'),
  ('alternate','en','Alternating backward cable elbow extension','Alternate elbow extensions with a steady upper arm','Lean slightly forward in a short split stance at the low cable holding one grip beside the body with elbow bent.','Extend the forearm back bracing the free hand on the front thigh.','Bend the elbow again and change sides only after fully unloading.','Keep the upper arm close to the torso','Require direct supervision with a rehearsed hand change and stop if the trunk turns','Practice one side per set','Hold the extension briefly'),
  ('brace','de','Trizepsstrecken mit Oberarmstütze am Oberschenkel und Kabel','Den Unterarm gegen den hohen Zug strecken','Im Sitz auf der Flachbank vor der hohen Rolle einen Griff nehmen und den Oberarm innen am Oberschenkel abstützen.','Den Unterarm mit festem Ellenbogenpunkt Richtung Boden strecken und den Griff am Knie vorbeiführen.','Den Ellenbogen langsam beugen und vor dem Seitenwechsel den Griff sichern.','Das Gelenk bleibt frei von direktem Druck','Nur unter direkter Aufsicht mit freier Zugbahn neben dem Bein üben und bei Kniedruck anhalten','Den Streckweg verkürzen','Die Bewegung langsamer umkehren'),
  ('brace','en','Thigh-braced cable triceps extension','Straighten the forearm against a high cable','Sit on a flat bench facing the high pulley taking a single grip and bracing the upper arm against the inner thigh.','Extend the forearm toward the floor moving past the knee with the elbow steady.','Bend the elbow slowly and secure the grip before changing sides.','Keep direct pressure off the joint','Use direct supervision with clear travel beside the leg and stop for knee pressure','Shorten the extension','Reverse more slowly'),
  ('lean','de','Trizepsdruck mit breitem Obergriff in leichter Vorlage am Kabel','Die Arme bei leicht geneigtem Rumpf nach unten strecken','Vor der hohen Rolle etwas vorbeugen und die gerade Stange knapp außerhalb der Schulterbreite von oben nehmen.','Mit ruhigen Oberarmen die Stange zu den Oberschenkeln drücken und die Ellenbogen weich lassen.','Die Stange gebremst bis zur rechtwinkligen Ellenbogenbeugung steigen lassen.','Die Vorlage bleibt konstant','Unter direkter Aufsicht nach stabilem Standtest üben und bei Einsatz des Körpergewichts stoppen','Aufrechter und enger greifen','Den Rückweg verzögern'),
  ('lean','en','Wide overhand cable pushdown with slight lean','Extend the arms downward with a slight torso lean','Lean slightly forward facing the high pulley and take the straight bar from above just outside shoulder width.','Keep the upper arms still pressing the bar toward the thighs with elbows soft.','Allow the bar to rise slowly until the elbows form a right angle.','Maintain the same lean','Use direct supervision after testing balance and stop if body weight drives the bar','Stand more upright and narrow the grip','Slow the return'),
  ('lift','de','Überkopfstrecken mit Stange vom tiefen Kabel im Stand','Beide Ellenbogen gegen den tiefen Zug strecken','Im Schrittstand mit dem Rücken zur tiefen Rolle die Stange über Kopf mit leicht gebeugten Ellenbogen gesichert übernehmen.','Die Arme bei ruhigen Oberarmen nach oben strecken und die Stange frei über dem Kopf halten.','Die Ellenbogen nur wenig beugen und die Stange mit Unterstützung abgeben.','Der Rücken bleibt lang und die Rippen unten','Nur mit direkter Fachsicherung bei sicherer Übergabe und freiem Kabelweg üben und bei Nackenkontakt stoppen','Die Beugung weiter verkürzen','Den Rückweg stärker bremsen'),
  ('lift','en','Standing overhead straight-bar extension from a low cable','Extend both elbows against a low pull','Stand staggered facing away from the low pulley receiving the overhead bar safely with elbows slightly bent.','Straighten the elbows with upper arms steady keeping the bar clear above the head.','Bend the elbows just a little and hand off the bar with assistance.','Keep the spine long and ribs down','Require direct expert spotting with safe handoff and clear travel and stop for neck contact','Reduce the bend further','Brake the return more slowly'),
  ('kick','de','Einarmiger Kabel-Kickback in stabiler Vorlage','Den Ellenbogen neben dem Rumpf nach hinten strecken','Vor dem tiefen Block die Hüfte beugen und den Einzelgriff mit rechtwinkligem Ellenbogen unter der Schulter halten.','Mit angelegtem Oberarm die Hand hinter die Hüfte führen bis der Arm fast gestreckt ist.','Den Unterarm langsam unter den Ellenbogen zurückbringen und nach dem Satz wechseln.','Die freie Hand stützt am Oberschenkel','Unter direkter Aufsicht mit stabilem Hüftknick üben und bei Schulterausweichen anhalten','Den Endpunkt vor der Hüfte wählen','Die Hand hinten kurz halten'),
  ('kick','en','Single-arm hinged cable kickback','Straighten the elbow back beside the body','Hinge at the hips facing a low pulley holding the single grip below the shoulder with elbow at a right angle.','Keep the upper arm tucked bringing the hand behind the hip until the arm is nearly straight.','Return the forearm slowly below the elbow and switch after the set.','Brace the free hand on the thigh','Use direct supervision with a steady hinge and stop if the shoulder shifts','Finish short of the hip','Pause with the hand back'),
  ('kneel','de','Kniender Trizepsdruck mit Seil am hohen Kabel','Die Ellenbogen im hohen Kniestand strecken','Auf einer Matte vor der hohen Rolle aufrecht knien und die Seilenden mit gebeugten Ellenbogen vor der Brust halten.','Die Oberarme neben dem Körper lassen und beide Hände nach unten zu den Hüften drücken.','Das Seil kontrolliert bis vor den Brustkorb zurückkommen lassen.','Das Becken bleibt über den Knien','Nur unter direkter Aufsicht nach stabilem Kniestand üben und bei Vorwärtskippen stoppen','Den Druck im Stand üben','Die Endposition kurz halten'),
  ('kneel','en','Kneeling high cable rope pushdown','Extend the elbows in tall kneeling','Kneel upright on a mat facing the high pulley with elbows bent and rope ends in front of the chest.','Keep upper arms beside the body and press both hands down to the hips.','Let the rope return under control in front of the chest.','Keep the pelvis over the knees','Use direct supervision after stable kneeling and stop if tipping forward','Practice the press standing','Pause at the end'),
  ('supine','de','Trizepsstrecken in Rückenlage auf der Flachbank mit Kabelseil','Die Unterarme über der Brust strecken','Auf der Flachbank mit dem Kopf zur tiefen Rolle die Seilenden über der Brust mit fast langen Armen übernehmen.','Die Ellenbogen etwas beugen und die Hände mit Abstand über der Stirn halten.','Die Arme wieder über der Brust strecken und die Griffe gesichert zurückgeben.','Die Oberarme bleiben möglichst senkrecht','Nur mit direkter Fachsicherung bei geübter Übergabe beginnen und bei Annäherung ans Gesicht stoppen','Den Beugeweg verkürzen','Die Hände langsamer zurückführen'),
  ('supine','en','Flat bench lying cable rope triceps extension','Straighten the forearms above the chest','Lie on a flat bench with head toward the low pulley receiving the rope ends above the chest with arms nearly long.','Bend the elbows slightly keeping the hands well above the forehead.','Extend above the chest again and hand the grips back securely.','Keep the upper arms nearly vertical','Require direct expert spotting with a rehearsed handoff and stop if hands approach the face','Reduce the elbow bend','Return the hands more slowly'),
  ('push','de','Einarmiges Trizepsdrücken mit Einzelgriff am hohen Kabel','Einen Unterarm gegen den hohen Zug nach unten drücken','Im Stand vor der hohen Rolle den Einzelgriff von oben bei gebeugtem Ellenbogen vor der Taille halten.','Den Griff zur gleichseitigen Hüfte drücken und den Oberarm neben den Rippen halten.','Die Hand gebremst vor die Taille führen und vor dem Wechsel den Gewichtsblock absetzen.','Die freie Hand bleibt an der Hüfte','Unter direkter Aufsicht nur bei sicherer Griffhöhe üben und bei nach vorne wandernder Schulter stoppen','Den Druckweg verkürzen','Die Hand unten kurz stabilisieren'),
  ('push','en','Single-arm high cable handle pushdown','Press one forearm down against a high pull','Stand facing the high pulley holding a single handle from above in front of the waist with elbow bent.','Press the handle toward the same hip keeping the upper arm beside the ribs.','Guide the hand back in front of the waist settling the stack before changing sides.','Keep the free hand on the hip','Use direct supervision with safe grip height and stop if the shoulder rolls forward','Shorten the press','Steady the hand briefly at the bottom'),
  ('over','de','Überkopfstrecken mit Seil vom hohen Kabel im Schrittstand','Die Ellenbogen bei angehobenen Oberarmen strecken','Mit dem Rücken zur hohen Rolle im Schrittstand die Seilenden mit gebeugten Ellenbogen oberhalb des Kopfes übernehmen.','Die Unterarme schräg nach vorne oben strecken und den Oberkörper ruhig halten.','Die Hände nur so weit zurückführen dass Kopf und Seil frei bleiben und die Griffe gesichert abgeben.','Die Ellenbogen zeigen nach vorne','Nur mit direkter Fachsicherung nach sicherer Übergabe üben und bei Rückenüberstreckung anhalten','Die Arme weniger weit beugen','Die Streckrichtung kurz halten'),
  ('over','en','Split-stance overhead rope extension from a high cable','Extend the elbows with upper arms raised','Stand staggered facing away from the high pulley receiving the rope ends above the head with elbows bent.','Straighten the forearms diagonally forward and up holding the torso still.','Return only while the rope clears the head and hand off the grips securely.','Point the elbows forward','Require direct expert spotting after safe handoff and stop if the back arches','Use less elbow bend','Hold the extended direction briefly'),
  ('press','de','Gerades Trizepsdrücken im Obergriff am hohen Kabel','Die Ellenbogen im aufrechten Stand strecken','Vor der hohen Rolle die gerade Stange schulterbreit von oben mit rechtwinklig gebeugten Ellenbogen greifen.','Die Stange mit fest angelegten Oberarmen knapp vor die Oberschenkel drücken.','Die Ellenbogen langsam wieder bis zum rechten Winkel beugen und die Stange kontrollieren.','Die Handgelenke bleiben gerade','Unter direkter Aufsicht mit sicher erreichbarer Stange üben und bei Oberkörperschwung anhalten','Den Weg nach unten verkürzen','Die Stange langsamer steigen lassen'),
  ('press','en','Upright overhand straight-bar cable pushdown','Extend the elbows from an upright stance','Face the high pulley taking a straight bar overhand at shoulder width with elbows at right angles.','Keep upper arms tucked and press the bar just in front of the thighs.','Slowly bend the elbows to a right angle again keeping control of the bar.','Keep wrists straight','Use direct supervision with the bar in safe reach and stop for upper body sway','Shorten the downward path','Let the bar rise more slowly'),
  ('split','de','Trizepsdruck mit geteilten Seilenden am hohen Kabel','Die Seilenden beim Strecken der Ellenbogen trennen','Im aufrechten Stand vor der hohen Rolle je ein Seilende vor der Taille mit Handflächen zueinander halten.','Beide Ellenbogen strecken und das Seil neben den Hüften leicht auseinanderführen.','Die Hände zur Mitte zurückbringen und die Unterarme bis zur Waagerechten heben lassen.','Die Oberarme bleiben neben den Rippen','Unter direkter Aufsicht nur bei sicherem Seilgriff beginnen und bei Rutschen abbrechen','Die Enden enger zusammenlassen','Die untere Stellung kurz halten'),
  ('split','en','High cable split-rope triceps press','Separate the rope ends as the elbows straighten','Stand upright at the high pulley holding a rope end in each hand in front of the waist with palms inward.','Extend both elbows spreading the rope ends slightly beside the hips.','Return the hands toward center letting the forearms rise to horizontal.','Keep upper arms beside the ribs','Use direct supervision with secure rope contact and stop if slipping occurs','Keep the ends closer','Hold the bottom position briefly'),
  ('under','de','Trizepsdrücken mit gerader Stange im Untergriff am Kabel','Die Arme bei nach oben gerichteten Handflächen strecken','Vor dem hohen Block die Stange schulterbreit von unten mit eng angelegten Ellenbogen fassen.','Die Unterarme gegen den Seilzug bis knapp vor die Oberschenkel senken und die Handgelenke stabil halten.','Die Stange langsam bis vor den Bauch steigen lassen und die Last absetzen.','Beide Daumen umschließen die Stange','Nur unter direkter Aufsicht mit leichtem Zug und sicherem Untergriff üben und bei Handgelenkdruck stoppen','Zum Obergriff wechseln','Die gebremste Rückkehr verlängern'),
  ('under','en','Underhand straight-bar cable triceps pushdown','Straighten the arms with palms facing upward','Stand at the high pulley taking the bar from below at shoulder width with elbows tucked.','Lower the forearms against cable tension to just ahead of the thighs keeping the wrists steady.','Let the bar rise slowly in front of the abdomen and settle the load.','Wrap both thumbs around the bar','Use direct supervision with light tension and secure underhand grip and stop for wrist pressure','Change to an overhand grip','Lengthen the controlled return'),
  ('slant','de','Trizepsstrecken mit Kabelseil und fester Schräglehne','Die Ellenbogen mit abgestütztem Rücken strecken','Mit dem Rücken zur Rolle auf der gesicherten Schrägbank sitzen und die Seilenden mit gebeugten Ellenbogen über Kopf übernehmen.','Die Unterarme nach vorne oben verlängern und die Oberarme nahe am Kopf lassen.','Das Seil mit Abstand zum Kopf zurückführen und gesichert abgeben.','Der Rücken bleibt an der Lehne','Nur mit direkter Fachsicherung nach freier Seilprobe üben und bei Kontakt mit der Lehne stoppen','Den oberen Winkel reduzieren','Die Hände oben kurz stabilisieren'),
  ('slant','en','Supported incline bench cable rope triceps extension','Straighten the elbows with back support','Sit facing away from the pulley on a secured incline bench receiving the rope ends overhead with elbows bent.','Extend the forearms forward and up holding the upper arms close to the head.','Return the rope clear of the head and hand it off securely.','Maintain back contact with the support','Require direct expert spotting after a clear cable test and stop if the rope touches the bench','Reduce the top angle','Steady the hands briefly at the top'),
  ('floor','de','Trizepsstrecken am tiefen Kabel in Rückenlage auf der Matte','Die Unterarme bei aufliegendem Rumpf nach oben strecken','Mit aufgestellten Füßen auf einer Matte liegen und den Seilgriff vom tiefen Block hinter dem Kopf mit den Händen über der Brust übernehmen.','Beide Ellenbogen bei senkrechten Oberarmen leicht beugen und die Seilenden hoch über der Stirn halten.','Die Arme nach oben strecken und den Griff mit Unterstützung zurückgeben.','Der Kopf bleibt auf der Matte','Nur mit direkter Fachsicherung und freier Kabelführung üben und bei Annäherung ans Gesicht stoppen','Die Beugung weiter verkürzen','Das Strecken gleichmäßiger ausführen'),
  ('floor','en','Supine mat triceps extension from a low cable','Extend the forearms upward with the torso supported','Lie on a mat with feet planted receiving the rope from a low pulley behind the head with hands above the chest.','Bend both elbows slightly with upper arms vertical keeping the rope ends high over the forehead.','Straighten the arms upward and return the grip with assistance.','Rest the head on the mat','Require direct expert spotting with clear cable travel and stop if the rope approaches the face','Reduce the bend further','Extend more evenly'),
  ('reach','de','Einarmiges Trizepsstrecken am Kabel schräg nach vorn','Den Unterarm bei angehobenem Ellenbogen nach vorne strecken','Mit dem Rücken zur erhöhten Rolle im Schrittstand einen Einzelgriff seitlich über der Schulter übernehmen.','Den Unterarm schräg nach vorne strecken und den Oberarm in seiner angehobenen Position halten.','Den Ellenbogen langsam beugen und den Griff vor dem Wechsel gesichert abgeben.','Die freie Hand bleibt an der Hüfte','Nur unter direkter Aufsicht mit sicherer Griffübergabe und freiem Kopfbereich üben und bei Ausweichen stoppen','Den Arm weniger hoch ansetzen','Den Rückweg verlangsamen'),
  ('reach','en','Single-arm forward angled cable triceps extension','Straighten the forearm forward with the elbow raised','Stand staggered facing away from a raised pulley receiving one handle just above and outside the shoulder.','Extend the forearm diagonally forward keeping the upper arm in its raised position.','Bend the elbow slowly and hand off the grip securely before switching sides.','Keep the free hand on the hip','Use direct supervision with safe handoff and head clearance and stop for compensatory movement','Start with the arm lower','Slow the return'),
  ('up','de','Einarmiges Überkopfstrecken am Kabel im Untergriff','Den Ellenbogen mit hoch gehaltenem Oberarm strecken','Im Schrittstand mit dem Rücken zur Rolle den drehbaren Einzelgriff im Untergriff seitlich über Kopf übernehmen.','Die Hand bei festem Oberarm senkrecht anheben und den Ellenbogen fast strecken.','Die Hand kontrolliert oberhalb der Schulter absenken und den Griff gesichert abgeben bevor die Seite wechselt.','Der Griff bleibt seitlich frei vom Kopf','Nur mit direkter Fachsicherung nach freier Überkopfprobe üben und bei Griffunsicherheit stoppen','Mit neutralem Griff beginnen','Die obere Stellung kurz halten'),
  ('up','en','Single-arm underhand overhead cable extension','Straighten the elbow with the upper arm high','Stand staggered facing away from the pulley receiving a swiveling grip underhand above and beside the head.','Raise the hand vertically with a steady upper arm until the elbow is nearly straight.','Lower under control above the shoulder and hand off the grip securely before changing sides.','Keep the grip beside and clear of the head','Require direct expert spotting after a free overhead rehearsal and stop for an insecure grip','Start with a neutral grip','Hold briefly at the top'),
  ('both','de','Beidarmiger Kickback in Vorlage am Doppelkabel','Beide Arme gleichzeitig hinter der Hüfte strecken','Mit gebeugten Knien vor zwei tiefen Kabeln vorbeugen und die Griffe mit eng angelegten Oberarmen unter den Ellenbogen halten.','Beide Hände gleichzeitig hinter die Hüften führen und die Arme fast strecken.','Die Unterarme langsam bis unter die Ellenbogen zurückbringen und den Rücken lang lassen.','Die Oberarme bleiben parallel zum Rumpf','Nur unter direkter Aufsicht nach stabilem einarmigem Kickback beginnen und bei Rückenschwung stoppen','Eine Seite mit Handstütze üben','Die gestreckten Arme kurz halten'),
  ('both','en','Two-arm bent-over twin-cable kickback','Extend both arms behind the hips together','Hinge with bent knees facing two low cables holding the handles below the elbows with upper arms tucked.','Drive both hands behind the hips together until the arms are nearly straight.','Return the forearms slowly beneath the elbows keeping the back long.','Hold upper arms parallel to the trunk','Require direct supervision after steady one-arm kickbacks and stop if the back swings','Practice one arm with hand support','Pause with both arms extended'),
  ('vee','de','Trizepsdruck mit V-Griff am hohen Kabel','Die Ellenbogen am angewinkelten Griff strecken','Aufrecht vor der hohen Rolle beide Schenkel des V-Griffs mit gebeugten Ellenbogen vor dem Bauch fassen.','Den Griff mittig nach unten drücken und die Ellenbogen nahe an den Rippen lassen.','Die Unterarme gebremst bis zur Waagerechten steigen lassen und den Griff gesichert ablegen.','Die Handgelenke folgen der Griffneigung','Unter direkter Aufsicht mit passender Griffbreite üben und bei Ellenbogendruck stoppen','Mit kürzerem Druckweg beginnen','Den V-Griff unten kurz halten'),
  ('vee','en','High cable V-handle triceps press','Straighten the elbows on an angled grip','Stand upright at a high pulley taking both sides of the V handle in front of the abdomen with elbows bent.','Press the handle straight down the middle keeping the elbows near the ribs.','Let the forearms rise slowly to horizontal and park the grip securely.','Align wrists with the handle angle','Use direct supervision with suitable grip width and stop for elbow pressure','Start with a shorter press','Pause with the V handle down')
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
SELECT p.id,q.id,IF(q.seed_key='cable-handle' AND p.laterality='bilateral',2,1)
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
  ('named/poplar/focus-v1.png','4e347e90ee299d9cf1a30b3e7b237d31699717b85b434e6b450b9e55a429d6e3',2172,724,'cable concentration curl','1631','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 61f40630-ce58-4794-ad93-bf1756ad4049

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Konzentrationscurl am tiefen Kabel auf der Flachbank
Summary: Den Ellenbogen mit abgestütztem Oberarm beugen
Purpose: Den Ellenbogen mit abgestütztem Oberarm beugen
Setup: Auf der Flachbank vor dem tiefen Kabel sitzen und den Oberarm innen am Oberschenkel abstützen während die Hand den Einzelgriff von unten hält.
Starting position: Auf der Flachbank vor dem tiefen Kabel sitzen und den Oberarm innen am Oberschenkel abstützen während die Hand den Einzelgriff von unten hält.
Ordered execution: 1. Auf der Flachbank vor dem tiefen Kabel sitzen und den Oberarm innen am Oberschenkel abstützen während die Hand den Einzelgriff von unten hält.
2. Die Hand mit geradem Handgelenk zur Schulter führen und den Oberarm ruhig lassen.
3. Den Griff langsam zurückführen und erst nach Entlastung die Seite wechseln.
Finish and reset: Den Griff langsam zurückführen und erst nach Entlastung die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die freie Hand bleibt am anderen Oberschenkel; Unter direkter Aufsicht mit sicherer Auflage üben und bei Ellenbogendruck stoppen
Quality criteria: Die freie Hand bleibt am anderen Oberschenkel. Unter direkter Aufsicht mit sicherer Auflage üben und bei Ellenbogendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die freie Hand bleibt am anderen Oberschenkel. Die untere Armstreckung begrenzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit sicherer Auflage üben und bei Ellenbogendruck stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit sicherer Auflage üben und bei Ellenbogendruck stoppen.
Fallback: Die untere Armstreckung begrenzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Flat bench low cable concentration curl
Summary: Bend the elbow with the upper arm braced
Purpose: Bend the elbow with the upper arm braced
Setup: Sit on a flat bench facing the low cable and brace the upper arm on the inner thigh holding the grip palm up.
Starting position: Sit on a flat bench facing the low cable and brace the upper arm on the inner thigh holding the grip palm up.
Ordered execution: 1. Sit on a flat bench facing the low cable and brace the upper arm on the inner thigh holding the grip palm up.
2. Curl the hand toward the shoulder with the wrist straight and upper arm still.
3. Return the handle slowly and change sides only after unloading.
Finish and reset: Return the handle slowly and change sides only after unloading.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the free hand on the opposite thigh; Use direct supervision with firm support and stop for elbow pressure
Quality criteria: Rest the free hand on the opposite thigh. Use direct supervision with firm support and stop for elbow pressure.
Common mistakes and corrections: Control is lost. → Rest the free hand on the opposite thigh. Limit the bottom extension.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with firm support and stop for elbow pressure.
Prerequisites: Understand the stop signal. Use direct supervision with firm support and stop for elbow pressure.
Fallback: Limit the bottom extension
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on flat bench facing low cable. Left hand rests on thigh, right elbow braced on inner thigh throughout. Curl right handle up then lower.'),
  ('named/poplar/drag-v1.png','48293efa06c7fc78c50f94042f74735f69723c6b97542598b659fa56c7589850',1920,819,'cable drag curl','1632','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7e1585f1-c2fb-4ea6-a4fe-faba979b00cb

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Körpernaher Stangencurl am tiefen Kabel
Summary: Den Bizeps bei engem Stangenweg kräftigen
Purpose: Den Bizeps bei engem Stangenweg kräftigen
Setup: Vor der tiefen Rolle die gerade Stange schulterbreit im Untergriff vor den Oberschenkeln halten.
Starting position: Vor der tiefen Rolle die gerade Stange schulterbreit im Untergriff vor den Oberschenkeln halten.
Ordered execution: 1. Vor der tiefen Rolle die gerade Stange schulterbreit im Untergriff vor den Oberschenkeln halten.
2. Die Stange dicht am Körper hochführen und die Ellenbogen dabei ein wenig hinter den Rumpf gleiten lassen.
3. Die Ellenbogen neben die Rippen zurückbringen und die Stange langsam senken.
Finish and reset: Die Ellenbogen neben die Rippen zurückbringen und die Stange langsam senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben tief; Nur unter direkter Aufsicht nach stabilem Grundcurl üben und bei Schulterziehen anhalten
Quality criteria: Die Schultern bleiben tief. Nur unter direkter Aufsicht nach stabilem Grundcurl üben und bei Schulterziehen anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben tief. Die Ellenbogen neben dem Körper lassen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Grundcurl üben und bei Schulterziehen anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Grundcurl üben und bei Schulterziehen anhalten.
Fallback: Die Ellenbogen neben dem Körper lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close-path low cable drag curl
Summary: Strengthen the biceps with the bar close to the body
Purpose: Strengthen the biceps with the bar close to the body
Setup: Face the low pulley holding a straight bar underhand at shoulder width in front of the thighs.
Starting position: Face the low pulley holding a straight bar underhand at shoulder width in front of the thighs.
Ordered execution: 1. Face the low pulley holding a straight bar underhand at shoulder width in front of the thighs.
2. Curl the bar close to the body letting the elbows slide a little behind the trunk.
3. Bring the elbows back beside the ribs and lower the bar slowly.
Finish and reset: Bring the elbows back beside the ribs and lower the bar slowly.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders low; Use direct supervision after steady basic curls and stop for shoulder pulling
Quality criteria: Keep shoulders low. Use direct supervision after steady basic curls and stop for shoulder pulling.
Common mistakes and corrections: Control is lost. → Keep shoulders low. Keep elbows beside the trunk.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision after steady basic curls and stop for shoulder pulling.
Prerequisites: Understand the stop signal. Use direct supervision after steady basic curls and stop for shoulder pulling.
Fallback: Keep elbows beside the trunk
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing underhand bar on low cable. Bar slides up close to body elbows travel slightly back then lower.'),
  ('named/poplar/hammer-v1.png','bae6dc8b0b3e4eba7c70c3a3d706d3ea35d98483ea29065fa4b07842b2cbbce5',2172,724,'cable hammer curl (with rope)','0165','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 51c941c1-01b0-4268-8e57-b344b878ac8e

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Bizeps / Biceps, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Hammercurl im Stand mit Seil am Kabel
Summary: Die Armbeuger mit parallelen Händen kräftigen
Purpose: Die Armbeuger mit parallelen Händen kräftigen
Setup: Vor der tiefen Rolle je ein Seilende mit Daumen oben neben den Oberschenkeln halten.
Starting position: Vor der tiefen Rolle je ein Seilende mit Daumen oben neben den Oberschenkeln halten.
Ordered execution: 1. Vor der tiefen Rolle je ein Seilende mit Daumen oben neben den Oberschenkeln halten.
2. Beide Ellenbogen beugen und die Seilenden mit ruhigen Oberarmen vor die Schultern bringen.
3. Die Hände parallel zu den Oberschenkeln zurückführen und den Gewichtsblock sanft absetzen.
Finish and reset: Die Hände parallel zu den Oberschenkeln zurückführen und den Gewichtsblock sanft absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Unter direkter Aufsicht mit trockenem Seilgriff üben und bei Rutschen abbrechen
Quality criteria: Die Handgelenke bleiben gerade. Unter direkter Aufsicht mit trockenem Seilgriff üben und bei Rutschen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Nur den mittleren Bogen beugen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit trockenem Seilgriff üben und bei Rutschen abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit trockenem Seilgriff üben und bei Rutschen abbrechen.
Fallback: Nur den mittleren Bogen beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing cable rope hammer curl
Summary: Strengthen the elbow flexors with parallel hands
Purpose: Strengthen the elbow flexors with parallel hands
Setup: Face the low pulley taking one rope end beside each thigh with thumbs up.
Starting position: Face the low pulley taking one rope end beside each thigh with thumbs up.
Ordered execution: 1. Face the low pulley taking one rope end beside each thigh with thumbs up.
2. Bend both elbows bringing the rope ends toward the shoulders with upper arms still.
3. Return both hands in parallel to the thighs and settle the stack gently.
Finish and reset: Return both hands in parallel to the thighs and settle the stack gently.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Use direct supervision with a dry rope grip and stop if slipping occurs
Quality criteria: Keep wrists straight. Use direct supervision with a dry rope grip and stop if slipping occurs.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Curl through the middle arc only.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with a dry rope grip and stop if slipping occurs.
Prerequisites: Understand the stop signal. Use direct supervision with a dry rope grip and stop if slipping occurs.
Fallback: Curl through the middle arc only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing low pulley, two ends of short rope with thumbs up. Flex elbows toward shoulders then lower.'),
  ('named/poplar/lie-v2.png','4400d6d8b9d74051f36dd3ee4b1640e74bdfde8700c693833469c9fd51dac7fe',2172,724,'cable lying bicep curl','1634','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7a3afe2e-f520-4366-8ace-6e9235be063b

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Kabelcurl mit gerader Stange in Rückenlage auf der Flachbank
Summary: Den Bizeps mit aufliegendem Rücken belasten
Purpose: Den Bizeps mit aufliegendem Rücken belasten
Setup: Mit den Füßen zur tiefen Rolle auf der Flachbank liegen und die Stange im schulterbreiten Untergriff über den Oberschenkeln übernehmen.
Starting position: Mit den Füßen zur tiefen Rolle auf der Flachbank liegen und die Stange im schulterbreiten Untergriff über den Oberschenkeln übernehmen.
Ordered execution: 1. Mit den Füßen zur tiefen Rolle auf der Flachbank liegen und die Stange im schulterbreiten Untergriff über den Oberschenkeln übernehmen.
2. Mit angelegten Oberarmen die Stange in Richtung Brust beugen.
3. Die Ellenbogen langsam öffnen und die Stange mit Unterstützung zurückgeben.
Finish and reset: Die Ellenbogen langsam öffnen und die Stange mit Unterstützung zurückgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Kabel bleibt frei über den Beinen; Nur unter direkter Fachsicherung mit geübter Übergabe beginnen und bei Kontakt des Kabels stoppen
Quality criteria: Das Kabel bleibt frei über den Beinen. Nur unter direkter Fachsicherung mit geübter Übergabe beginnen und bei Kontakt des Kabels stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Kabel bleibt frei über den Beinen. Den oberen Weg verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Fachsicherung mit geübter Übergabe beginnen und bei Kontakt des Kabels stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Fachsicherung mit geübter Übergabe beginnen und bei Kontakt des Kabels stoppen.
Fallback: Den oberen Weg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine flat bench straight-bar cable curl
Summary: Load the biceps with the back supported
Purpose: Load the biceps with the back supported
Setup: Lie on a flat bench with feet toward the low pulley receiving the bar above the thighs in a shoulder-width underhand grip.
Starting position: Lie on a flat bench with feet toward the low pulley receiving the bar above the thighs in a shoulder-width underhand grip.
Ordered execution: 1. Lie on a flat bench with feet toward the low pulley receiving the bar above the thighs in a shoulder-width underhand grip.
2. Keep upper arms down and curl the bar toward the chest.
3. Open the elbows slowly and hand the bar back with assistance.
Finish and reset: Open the elbows slowly and hand the bar back with assistance.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the cable clear above the legs; Require direct expert spotting after a rehearsed handoff and stop if the cable touches the body
Quality criteria: Keep the cable clear above the legs. Require direct expert spotting after a rehearsed handoff and stop if the cable touches the body.
Common mistakes and corrections: Control is lost. → Keep the cable clear above the legs. Shorten the top of the curl.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct expert spotting after a rehearsed handoff and stop if the cable touches the body.
Prerequisites: Understand the stop signal. Require direct expert spotting after a rehearsed handoff and stop if the cable touches the body.
Fallback: Shorten the top of the curl
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lie face up on flat bench, feet toward low pulley. Supinated bar above thighs, curl to chest with upper arms down and return. Crucial: Entire head and neck REST ON THE LONG BENCH CUSHION with support. Spine flat on the bench top from hips to head. All three views. Elbows by ribs. Both hands hold a short bar.'),
  ('named/poplar/one-v1.png','a7a4959583574d3f6163f3d6a8797c744c6269b3c0598be76bd3f0223da0a577',2046,768,'cable one arm curl','0190','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 988fb2c1-f362-4535-9948-146714008d37

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einarmiger Untergriffcurl im Stand am Kabel
Summary: Den Ellenbogen ohne Rumpfschwung beugen
Purpose: Den Ellenbogen ohne Rumpfschwung beugen
Setup: Vor der tiefen Rolle aufrecht stehen und den Einzelgriff mit Handfläche nach vorne neben dem Oberschenkel halten.
Starting position: Vor der tiefen Rolle aufrecht stehen und den Einzelgriff mit Handfläche nach vorne neben dem Oberschenkel halten.
Ordered execution: 1. Vor der tiefen Rolle aufrecht stehen und den Einzelgriff mit Handfläche nach vorne neben dem Oberschenkel halten.
2. Den Griff mit festem Oberarm zur gleichseitigen Schulter führen.
3. Den Arm langsam wieder öffnen und vor dem Handwechsel die Last absetzen.
Finish and reset: Den Arm langsam wieder öffnen und vor dem Handwechsel die Last absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die freie Hand ruht an der Hüfte; Unter direkter Aufsicht mit stabilem Stand üben und bei seitlichem Ausweichen anhalten
Quality criteria: Die freie Hand ruht an der Hüfte. Unter direkter Aufsicht mit stabilem Stand üben und bei seitlichem Ausweichen anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die freie Hand ruht an der Hüfte. Die Beugung verkleinern.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit stabilem Stand üben und bei seitlichem Ausweichen anhalten.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit stabilem Stand üben und bei seitlichem Ausweichen anhalten.
Fallback: Die Beugung verkleinern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing single-arm underhand cable curl
Summary: Bend one elbow without trunk momentum
Purpose: Bend one elbow without trunk momentum
Setup: Stand tall facing the low pulley holding the single grip beside the thigh with palm forward.
Starting position: Stand tall facing the low pulley holding the single grip beside the thigh with palm forward.
Ordered execution: 1. Stand tall facing the low pulley holding the single grip beside the thigh with palm forward.
2. Curl the handle toward the same shoulder with the upper arm still.
3. Slowly open the arm again and settle the load before changing hands.
Finish and reset: Slowly open the arm again and settle the load before changing hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the free hand on the hip; Use direct supervision with steady footing and stop for sideways sway
Quality criteria: Rest the free hand on the hip. Use direct supervision with steady footing and stop for sideways sway.
Common mistakes and corrections: Control is lost. → Rest the free hand on the hip. Use less elbow bend.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with steady footing and stop for sideways sway.
Prerequisites: Understand the stop signal. Use direct supervision with steady footing and stop for sideways sway.
Fallback: Use less elbow bend
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing facing viewer. Left hand on hip throughout, right hand holding low cable grip palm up. Curl then lower.'),
  ('named/poplar/reverse-v2.png','66bdeb7f4d276435300621ab3c875ecb42f659d7af15a8f87d1efc0d30ab4e35',2172,724,'cable one arm reverse preacher curl','1413','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7b4f776d-9510-44ff-8656-9818bb68216d

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1), Curlpult / Preacher bench (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Bizeps / Biceps, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einarmiger Obergriffcurl am Kabel mit Curlpult
Summary: Die Unterarmmuskulatur mit gestütztem Oberarm einsetzen
Purpose: Die Unterarmmuskulatur mit gestütztem Oberarm einsetzen
Setup: Am Curlpult den Oberarm vollständig auflegen und den tiefen Einzelgriff mit Handfläche nach unten fassen.
Starting position: Am Curlpult den Oberarm vollständig auflegen und den tiefen Einzelgriff mit Handfläche nach unten fassen.
Ordered execution: 1. Am Curlpult den Oberarm vollständig auflegen und den tiefen Einzelgriff mit Handfläche nach unten fassen.
2. Den Ellenbogen beugen und den Handrücken bei geradem Handgelenk zur Schulter führen.
3. Den Griff langsam zur Rolle zurückbringen und vor dem Wechsel entlasten.
Finish and reset: Den Griff langsam zur Rolle zurückbringen und vor dem Wechsel entlasten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Daumen umschließt den Griff; Nur unter direkter Aufsicht nach Anpassung des Pults üben und bei Handgelenkknick aufhören
Quality criteria: Der Daumen umschließt den Griff. Nur unter direkter Aufsicht nach Anpassung des Pults üben und bei Handgelenkknick aufhören.
Common mistakes and corrections: Kontrolle geht verloren. → Der Daumen umschließt den Griff. Mit geringerem Widerstand beginnen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach Anpassung des Pults üben und bei Handgelenkknick aufhören.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach Anpassung des Pults üben und bei Handgelenkknick aufhören.
Fallback: Mit geringerem Widerstand beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm overhand cable preacher curl
Summary: Engage the forearm muscles with upper arm support
Purpose: Engage the forearm muscles with upper arm support
Setup: Rest the upper arm fully on the preacher pad and take the low single grip palm down.
Starting position: Rest the upper arm fully on the preacher pad and take the low single grip palm down.
Ordered execution: 1. Rest the upper arm fully on the preacher pad and take the low single grip palm down.
2. Bend the elbow bringing the back of the hand toward the shoulder with a straight wrist.
3. Guide the grip slowly toward the pulley and unload before switching sides.
Finish and reset: Guide the grip slowly toward the pulley and unload before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Wrap the thumb around the grip; Require direct supervision with a fitted pad and stop if the wrist bends
Quality criteria: Wrap the thumb around the grip. Require direct supervision with a fitted pad and stop if the wrist bends.
Common mistakes and corrections: Control is lost. → Wrap the thumb around the grip. Begin with less resistance.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with a fitted pad and stop if the wrist bends.
Prerequisites: Understand the stop signal. Require direct supervision with a fitted pad and stop if the wrist bends.
Fallback: Begin with less resistance
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One right arm fully supported on sloping preacher pad. Palm down on low cable handle, curl then return. Right UPPER ARM MUST REMAIN IN CONTACT with sloped preacher pad during all phases, only forearm curls. Left hand resting on thigh in every panel. Palm down.'),
  ('named/poplar/high-v2.png','dfe0120f499be83b136959c33405f96baf9aac441847f1bce8ab1b2ea93520c6',2149,732,'cable overhead curl','1636','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6d05d2aa-ec5d-46fe-9514-6c510f885e00

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Hoher Kabelcurl im Stand mit Stange vor der Brust
Summary: Die Arme bei angehobenen Ellenbogen beugen
Purpose: Die Arme bei angehobenen Ellenbogen beugen
Setup: Vor der hohen Rolle die gerade Stange im Untergriff mit den Armen schräg nach vorne oben halten.
Starting position: Vor der hohen Rolle die gerade Stange im Untergriff mit den Armen schräg nach vorne oben halten.
Ordered execution: 1. Vor der hohen Rolle die gerade Stange im Untergriff mit den Armen schräg nach vorne oben halten.
2. Mit ruhigen Oberarmen die Stange im Bogen zum oberen Brustkorb ziehen und Abstand zum Gesicht lassen.
3. Die Ellenbogen kontrolliert öffnen und die Stange zurück zur Rolle führen.
Finish and reset: Die Ellenbogen kontrolliert öffnen und die Stange zurück zur Rolle führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Kopf bleibt hinter der Stangenbahn; Nur unter direkter Aufsicht mit leichtem Zug und freier Bahn üben und bei Annäherung ans Gesicht stoppen
Quality criteria: Der Kopf bleibt hinter der Stangenbahn. Nur unter direkter Aufsicht mit leichtem Zug und freier Bahn üben und bei Annäherung ans Gesicht stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Kopf bleibt hinter der Stangenbahn. Die Oberarme etwas tiefer halten.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit leichtem Zug und freier Bahn üben und bei Annäherung ans Gesicht stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit leichtem Zug und freier Bahn üben und bei Annäherung ans Gesicht stoppen.
Fallback: Die Oberarme etwas tiefer halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing high cable curl with bar in front of chest
Summary: Curl with elevated elbows
Purpose: Curl with elevated elbows
Setup: Face the high pulley holding a straight bar underhand with arms reaching diagonally forward and up.
Starting position: Face the high pulley holding a straight bar underhand with arms reaching diagonally forward and up.
Ordered execution: 1. Face the high pulley holding a straight bar underhand with arms reaching diagonally forward and up.
2. Keep the upper arms steady curling the bar toward the upper chest well clear of the face.
3. Open the elbows under control and guide the bar back toward the pulley.
Finish and reset: Open the elbows under control and guide the bar back toward the pulley.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head behind the bar path; Require direct supervision with light tension and clear travel and stop if the bar nears the face
Quality criteria: Keep the head behind the bar path. Require direct supervision with light tension and clear travel and stop if the bar nears the face.
Common mistakes and corrections: Control is lost. → Keep the head behind the bar path. Lower the upper arms a little.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with light tension and clear travel and stop if the bar nears the face.
Prerequisites: Understand the stop signal. Require direct supervision with light tension and clear travel and stop if the bar nears the face.
Fallback: Lower the upper arms a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing facing high cable. Arms forward raised, underhand bar at reach then curl to upper chest keeping head clear and reach forward again. Side view. Upper arms point forward horizontally at shoulder height and remain there. Elbows must stay directly in front of shoulders at all times. Only forearms flex to curl straight horizontal bar in toward upper chest with palms facing UP from high pulley. No high row.'),
  ('named/poplar/sit-v1.png','d96c9f60c11ff4676bfec57d41ba1290282ae4581e135e8291b8349b25efb787',2172,724,'cable overhead curl on exercise ball','1637','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6c320f1b-7d60-4787-9d13-89788b1d4a4e

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Hoher Kabelcurl im aufrechten Sitz auf der Flachbank
Summary: Bei festem Sitz gegen den erhöhten Zug beugen
Purpose: Bei festem Sitz gegen den erhöhten Zug beugen
Setup: Auf der festen Flachbank vor der hohen Rolle sitzen und die Stange von unten mit leicht angehobenen Oberarmen nehmen.
Starting position: Auf der festen Flachbank vor der hohen Rolle sitzen und die Stange von unten mit leicht angehobenen Oberarmen nehmen.
Ordered execution: 1. Auf der festen Flachbank vor der hohen Rolle sitzen und die Stange von unten mit leicht angehobenen Oberarmen nehmen.
2. Die Unterarme zur Brust beugen und die Stange deutlich vor dem Gesicht halten.
3. Die Arme langsam nach vorne oben öffnen und die Last gesichert ablegen.
Finish and reset: Die Arme langsam nach vorne oben öffnen und die Last gesichert ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße bleiben breit aufgestellt; Nur mit direkter Fachsicherung nach sicherer Stangenübernahme üben und bei Rücklage abbrechen
Quality criteria: Die Füße bleiben breit aufgestellt. Nur mit direkter Fachsicherung nach sicherer Stangenübernahme üben und bei Rücklage abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße bleiben breit aufgestellt. Die Griffhöhe reduzieren.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Fachsicherung nach sicherer Stangenübernahme üben und bei Rücklage abbrechen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Fachsicherung nach sicherer Stangenübernahme üben und bei Rücklage abbrechen.
Fallback: Die Griffhöhe reduzieren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Upright seated high cable curl on a flat bench
Summary: Curl against a raised cable with a stable seat
Purpose: Curl against a raised cable with a stable seat
Setup: Sit on a fixed flat bench facing the high pulley holding the bar from below with upper arms slightly raised.
Starting position: Sit on a fixed flat bench facing the high pulley holding the bar from below with upper arms slightly raised.
Ordered execution: 1. Sit on a fixed flat bench facing the high pulley holding the bar from below with upper arms slightly raised.
2. Curl the forearms toward the chest keeping the bar well clear of the face.
3. Open the arms slowly forward and up and park the load securely.
Finish and reset: Open the arms slowly forward and up and park the load securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the feet planted wide; Require direct expert spotting after safe bar pickup and stop for backward lean
Quality criteria: Keep the feet planted wide. Require direct expert spotting after safe bar pickup and stop for backward lean.
Common mistakes and corrections: Control is lost. → Keep the feet planted wide. Lower the grip position.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct expert spotting after safe bar pickup and stop for backward lean.
Prerequisites: Understand the stop signal. Require direct expert spotting after safe bar pickup and stop for backward lean.
Fallback: Lower the grip position
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated upright on flat bench facing elevated cable. Arms reaching up forward with palms up, curl toward chest then reach.'),
  ('named/poplar/preacher-v2.png','c201aa4daea4eb85c55801b780c6428608b523f50ebcd4279594b6062c67bfcb',2172,724,'cable preacher curl','0195','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 305e8472-31c4-4917-8174-8740b4434d4e

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1), Curlpult / Preacher bench (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Kabelcurl im Untergriff am Curlpult
Summary: Beide Oberarme beim Beugen abstützen
Purpose: Beide Oberarme beim Beugen abstützen
Setup: Am angepassten Curlpult sitzen und mit aufgelegten Oberarmen die tiefe Stange schulterbreit von unten fassen.
Starting position: Am angepassten Curlpult sitzen und mit aufgelegten Oberarmen die tiefe Stange schulterbreit von unten fassen.
Ordered execution: 1. Am angepassten Curlpult sitzen und mit aufgelegten Oberarmen die tiefe Stange schulterbreit von unten fassen.
2. Beide Hände gleichzeitig zu den Schultern bewegen und die Ellenbogen am Polster halten.
3. Die Stange gebremst zurückführen und vor vollständiger Ellenbogenstreckung stoppen.
Finish and reset: Die Stange gebremst zurückführen und vor vollständiger Ellenbogenstreckung stoppen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben entspannt; Nur unter direkter Aufsicht mit freier Stangenbahn vor dem Pult üben und bei Gelenkdruck aufhören
Quality criteria: Die Schultern bleiben entspannt. Nur unter direkter Aufsicht mit freier Stangenbahn vor dem Pult üben und bei Gelenkdruck aufhören.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben entspannt. Den unteren Weg begrenzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit freier Stangenbahn vor dem Pult üben und bei Gelenkdruck aufhören.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit freier Stangenbahn vor dem Pult üben und bei Gelenkdruck aufhören.
Fallback: Den unteren Weg begrenzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm underhand cable preacher curl
Summary: Support both upper arms during the curl
Purpose: Support both upper arms during the curl
Setup: Sit at a fitted preacher bench with upper arms supported holding the low bar underhand at shoulder width.
Starting position: Sit at a fitted preacher bench with upper arms supported holding the low bar underhand at shoulder width.
Ordered execution: 1. Sit at a fitted preacher bench with upper arms supported holding the low bar underhand at shoulder width.
2. Bring both hands toward the shoulders together keeping the elbows on the pad.
3. Brake the bar back stopping just before full elbow extension.
Finish and reset: Brake the bar back stopping just before full elbow extension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders relaxed; Use direct supervision with bar clearance in front of the pad and stop for joint pressure
Quality criteria: Keep shoulders relaxed. Use direct supervision with bar clearance in front of the pad and stop for joint pressure.
Common mistakes and corrections: Control is lost. → Keep shoulders relaxed. Limit the lower range.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with bar clearance in front of the pad and stop for joint pressure.
Prerequisites: Understand the stop signal. Use direct supervision with bar clearance in front of the pad and stop for joint pressure.
Fallback: Limit the lower range
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit arms on slanted preacher pad. Both palms up underneath straight bar from low cable. Flex elbows and return slowly. Side three quarter view, elbows in full contact on top of sloped pad in ALL frames; forearms clearly visible above pad, palms facing ceiling, elbows flex up then extend, no hyperextension.'),
  ('named/poplar/pad-v1.png','7195520cae446e7b23b194b2aac8380b659efb9f81089a22a53e0fe71a41c3a0',2172,724,'cable rope hammer preacher curl','1639','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c47fb48f-ad33-48cc-b24f-071a6578dbb2

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1), Curlpult / Preacher bench (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Bizeps / Biceps, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Hammercurl am Curlpult mit Kabelseil
Summary: Die Unterarme bei aufgelegten Oberarmen in Neutralstellung belasten
Purpose: Die Unterarme bei aufgelegten Oberarmen in Neutralstellung belasten
Setup: Am Curlpult vor der tiefen Rolle beide Oberarme ablegen und je ein Seilende mit Daumen oben nehmen.
Starting position: Am Curlpult vor der tiefen Rolle beide Oberarme ablegen und je ein Seilende mit Daumen oben nehmen.
Ordered execution: 1. Am Curlpult vor der tiefen Rolle beide Oberarme ablegen und je ein Seilende mit Daumen oben nehmen.
2. Die Hände parallel zu den Schultern bewegen und die Ellenbogen aufliegen lassen.
3. Die Seilenden langsam nach vorne führen und eine kleine Ellenbogenbeugung behalten.
Finish and reset: Die Seilenden langsam nach vorne führen und eine kleine Ellenbogenbeugung behalten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben parallel; Nur unter direkter Aufsicht mit passender Pultkante üben und bei Abrutschen stoppen
Quality criteria: Die Unterarme bleiben parallel. Nur unter direkter Aufsicht mit passender Pultkante üben und bei Abrutschen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben parallel. Den oberen Weg verkürzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit passender Pultkante üben und bei Abrutschen stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit passender Pultkante üben und bei Abrutschen stoppen.
Fallback: Den oberen Weg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm cable rope hammer preacher curl
Summary: Load the forearms in neutral with upper arms supported
Purpose: Load the forearms in neutral with upper arms supported
Setup: Rest both upper arms on the preacher pad facing the low pulley and take one rope end per hand with thumbs up.
Starting position: Rest both upper arms on the preacher pad facing the low pulley and take one rope end per hand with thumbs up.
Ordered execution: 1. Rest both upper arms on the preacher pad facing the low pulley and take one rope end per hand with thumbs up.
2. Curl the hands in parallel toward the shoulders with elbows supported.
3. Reach forward slowly with the rope ends retaining a slight elbow bend.
Finish and reset: Reach forward slowly with the rope ends retaining a slight elbow bend.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the forearms parallel; Use direct supervision with the pad edge fitted and stop if slipping occurs
Quality criteria: Keep the forearms parallel. Use direct supervision with the pad edge fitted and stop if slipping occurs.
Common mistakes and corrections: Control is lost. → Keep the forearms parallel. Shorten the top of the arc.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with the pad edge fitted and stop if slipping occurs.
Prerequisites: Understand the stop signal. Use direct supervision with the pad edge fitted and stop if slipping occurs.
Fallback: Shorten the top of the arc
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Arms supported on sloped pad, hands each take one end of rope attached to low pulley. Thumbs up curl then release.'),
  ('named/poplar/single-v1.png','d4304259592ef3e93c6e09429cf88131d0d6d43a89b19b7eaa5758030b4273b9',2172,724,'cable rope one arm hammer preacher curl','1640','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cb4a1444-b792-4778-af3e-6c21af39ebdb

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1), Curlpult / Preacher bench (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Bizeps / Biceps, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einarmiger Hammercurl am Curlpult mit Seilgriff
Summary: Den Arm mit einem neutralen Seilgriff beugen
Purpose: Den Arm mit einem neutralen Seilgriff beugen
Setup: Am Curlpult einen Oberarm ablegen und den für Einhandzug geeigneten Seilgriff der tiefen Rolle mit Daumen oben nehmen.
Starting position: Am Curlpult einen Oberarm ablegen und den für Einhandzug geeigneten Seilgriff der tiefen Rolle mit Daumen oben nehmen.
Ordered execution: 1. Am Curlpult einen Oberarm ablegen und den für Einhandzug geeigneten Seilgriff der tiefen Rolle mit Daumen oben nehmen.
2. Die Hand zur gleichen Schulter führen und die freie Hand am Pult abstützen.
3. Den Ellenbogen langsam öffnen und das Kabel vor dem Handwechsel entlasten.
Finish and reset: Den Ellenbogen langsam öffnen und das Kabel vor dem Handwechsel entlasten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Daumen bleibt oben; Nur unter direkter Aufsicht mit geprüftem Einhandseil beginnen und bei Griffverlust stoppen
Quality criteria: Der Daumen bleibt oben. Nur unter direkter Aufsicht mit geprüftem Einhandseil beginnen und bei Griffverlust stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Daumen bleibt oben. Mit beiden Armen am geeigneten Seil üben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit geprüftem Einhandseil beginnen und bei Griffverlust stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit geprüftem Einhandseil beginnen und bei Griffverlust stoppen.
Fallback: Mit beiden Armen am geeigneten Seil üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm rope cable hammer preacher curl
Summary: Bend one elbow with a neutral rope grip
Purpose: Bend one elbow with a neutral rope grip
Setup: Support one upper arm on the preacher pad taking a rope grip rated for one hand from the low pulley with thumb up.
Starting position: Support one upper arm on the preacher pad taking a rope grip rated for one hand from the low pulley with thumb up.
Ordered execution: 1. Support one upper arm on the preacher pad taking a rope grip rated for one hand from the low pulley with thumb up.
2. Curl toward the same shoulder bracing the free hand on the pad.
3. Open the elbow slowly and unload the cable before changing hands.
Finish and reset: Open the elbow slowly and unload the cable before changing hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the thumb up; Require direct supervision with an inspected single-hand rope and stop for grip loss
Quality criteria: Keep the thumb up. Require direct supervision with an inspected single-hand rope and stop for grip loss.
Common mistakes and corrections: Control is lost. → Keep the thumb up. Use both arms with a suitable rope.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with an inspected single-hand rope and stop for grip loss.
Prerequisites: Understand the stop signal. Require direct supervision with an inspected single-hand rope and stop for grip loss.
Fallback: Use both arms with a suitable rope
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Left palm rests on pad throughout. Right upper arm on preacher pad, hand holds single rope on low cable thumb up, curls and lowers.'),
  ('named/poplar/seat-v1.png','9e42900a241dccca91545bf2723373b6d1c30a13fc8c2dd3da34703c9b043eb2',2172,724,'cable seated curl','1641','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 37805e9a-bdff-4346-813c-e0ba7620c0e1

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Stangencurl am Sitzkabel
Summary: Beide Ellenbogen im aufrechten Sitz beugen
Purpose: Beide Ellenbogen im aufrechten Sitz beugen
Setup: Auf dem Sitz des tiefen Kabelzugs die Füße aufstellen und die Stange von unten über den Oberschenkeln fassen.
Starting position: Auf dem Sitz des tiefen Kabelzugs die Füße aufstellen und die Stange von unten über den Oberschenkeln fassen.
Ordered execution: 1. Auf dem Sitz des tiefen Kabelzugs die Füße aufstellen und die Stange von unten über den Oberschenkeln fassen.
2. Die Ellenbogen neben den Rippen halten und die Stange in Richtung Brust beugen.
3. Die Hände kontrolliert bis knapp über die Beine zurückführen.
Finish and reset: Die Hände kontrolliert bis knapp über die Beine zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Rücken bleibt aufrecht; Unter direkter Aufsicht nur bei freiem Kabelweg über den Knien üben und bei Zurücklehnen anhalten
Quality criteria: Der Rücken bleibt aufrecht. Unter direkter Aufsicht nur bei freiem Kabelweg über den Knien üben und bei Zurücklehnen anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Der Rücken bleibt aufrecht. Mit kleinerem Bogen arbeiten.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nur bei freiem Kabelweg über den Knien üben und bei Zurücklehnen anhalten.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nur bei freiem Kabelweg über den Knien üben und bei Zurücklehnen anhalten.
Fallback: Mit kleinerem Bogen arbeiten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm seated cable bar curl
Summary: Bend both elbows while sitting tall
Purpose: Bend both elbows while sitting tall
Setup: Sit at the low cable station planting the feet and taking the bar from below above the thighs.
Starting position: Sit at the low cable station planting the feet and taking the bar from below above the thighs.
Ordered execution: 1. Sit at the low cable station planting the feet and taking the bar from below above the thighs.
2. Keep the elbows by the ribs curling the bar toward the chest.
3. Guide the hands back under control to just above the legs.
Finish and reset: Guide the hands back under control to just above the legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stay upright through the back; Use direct supervision with the cable clear of the knees and stop if leaning back
Quality criteria: Stay upright through the back. Use direct supervision with the cable clear of the knees and stop if leaning back.
Common mistakes and corrections: Control is lost. → Stay upright through the back. Use a smaller arc.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with the cable clear of the knees and stop if leaning back.
Prerequisites: Understand the stop signal. Use direct supervision with the cable clear of the knees and stop if leaning back.
Fallback: Use a smaller arc
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated built-in cable seat. Bar from low cable over thighs, curl both palms up then lower.'),
  ('named/poplar/squat-v1.png','0c05f1bb587169ba16a026ae06685230fbe8a120c51d8ff4833545818f0c4832',2172,724,'cable squatting curl','1644','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 22794000-88c7-45b5-bee6-4aee3e627634

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Ziehen / Pull, Kniebeuge / Squat

German exercise reference
Name: Kabelcurl mit gehaltener flacher Kniebeuge
Summary: Die Beine stabil halten und die Arme beugen
Purpose: Die Beine stabil halten und die Arme beugen
Setup: Mit schulterbreitem Stand die tiefe Stange im Untergriff nehmen und eine flache Kniebeuge einnehmen.
Starting position: Mit schulterbreitem Stand die tiefe Stange im Untergriff nehmen und eine flache Kniebeuge einnehmen.
Ordered execution: 1. Mit schulterbreitem Stand die tiefe Stange im Untergriff nehmen und eine flache Kniebeuge einnehmen.
2. Bei ruhigen Knien die Stange mit körpernahen Ellenbogen zur Brust beugen.
3. Die Arme kontrolliert öffnen und mit ganz aufgesetzten Füßen aufstehen.
Finish and reset: Die Arme kontrolliert öffnen und mit ganz aufgesetzten Füßen aufstehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie zeigen in Fußrichtung; Nur unter direkter Aufsicht nach stabilem Standcurl und freier Kniebeuge üben und bei Fersenhebung stoppen
Quality criteria: Die Knie zeigen in Fußrichtung. Nur unter direkter Aufsicht nach stabilem Standcurl und freier Kniebeuge üben und bei Fersenhebung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie zeigen in Fußrichtung. Den Curl im Stand üben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Standcurl und freier Kniebeuge üben und bei Fersenhebung stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Standcurl und freier Kniebeuge üben und bei Fersenhebung stoppen.
Fallback: Den Curl im Stand üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Cable curl with a shallow squat hold
Summary: Keep the legs steady while curling the arms
Purpose: Keep the legs steady while curling the arms
Setup: Stand shoulder width taking the low bar underhand and settle into a shallow squat.
Starting position: Stand shoulder width taking the low bar underhand and settle into a shallow squat.
Ordered execution: 1. Stand shoulder width taking the low bar underhand and settle into a shallow squat.
2. Keep knees steady and curl toward the chest with elbows close.
3. Open the arms under control and stand on both whole feet.
Finish and reset: Open the arms under control and stand on both whole feet.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Align knees with the feet; Require direct supervision after steady standing curls and free squats and stop if heels lift
Quality criteria: Align knees with the feet. Require direct supervision after steady standing curls and free squats and stop if heels lift.
Common mistakes and corrections: Control is lost. → Align knees with the feet. Curl from standing.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision after steady standing curls and free squats and stop if heels lift.
Prerequisites: Understand the stop signal. Require direct supervision after steady standing curls and free squats and stop if heels lift.
Fallback: Curl from standing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Shallow squat in front of low pulley, underhand bar. Maintain squat while curling bar then straighten arms and stand.'),
  ('named/poplar/inner-v1.png','0a02bff9acc7f8156ca5323482bed8b963e2c15e9c6c9ba3c11540c8db5da165',2172,724,'cable standing inner curl','0229','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6e4b7ac0-adfd-4f29-8b97-bc9aeca0e30b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Doppelkabelcurl mit leichtem Zug zur Mitte
Summary: Beide Griffe mit den Armbeugern zur Mitte führen
Purpose: Beide Griffe mit den Armbeugern zur Mitte führen
Setup: Zwischen den tiefen Kabeln die Einzelgriffe im Untergriff seitlich neben den Hüften halten.
Starting position: Zwischen den tiefen Kabeln die Einzelgriffe im Untergriff seitlich neben den Hüften halten.
Ordered execution: 1. Zwischen den tiefen Kabeln die Einzelgriffe im Untergriff seitlich neben den Hüften halten.
2. Die Griffe mit ruhigen Ellenbogen im Bogen etwas nach innen zu den Schultern führen.
3. Die Hände gleichmäßig nach unten außen zurückführen und getrennt halten.
Finish and reset: Die Hände gleichmäßig nach unten außen zurückführen und getrennt halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben tief; Unter direkter Aufsicht mit gleichen Zuggewichten beginnen und bei ungleicher Führung abbrechen
Quality criteria: Die Schultern bleiben tief. Unter direkter Aufsicht mit gleichen Zuggewichten beginnen und bei ungleicher Führung abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben tief. Nur gerade nach oben beugen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit gleichen Zuggewichten beginnen und bei ungleicher Führung abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit gleichen Zuggewichten beginnen und bei ungleicher Führung abbrechen.
Fallback: Nur gerade nach oben beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Inward twin-cable curl
Summary: Draw both handles slightly inward using the elbow flexors
Purpose: Draw both handles slightly inward using the elbow flexors
Setup: Stand between low cables holding the individual grips underhand beside the hips.
Starting position: Stand between low cables holding the individual grips underhand beside the hips.
Ordered execution: 1. Stand between low cables holding the individual grips underhand beside the hips.
2. Curl slightly inward toward the shoulders with elbows steady.
3. Return the hands evenly down and out keeping them separate.
Finish and reset: Return the hands evenly down and out keeping them separate.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders low; Use direct supervision with equal loads and stop for uneven movement
Quality criteria: Keep shoulders low. Use direct supervision with equal loads and stop for uneven movement.
Common mistakes and corrections: Control is lost. → Keep shoulders low. Curl straight upward only.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with equal loads and stop for uneven movement.
Prerequisites: Understand the stop signal. Use direct supervision with equal loads and stop for uneven movement.
Fallback: Curl straight upward only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing with low cables either side. Both palms up curl in slightly toward shoulders then lower.'),
  ('named/poplar/incline-v1.png','50f98b31b0f74f17b7e207286875460ef0aff9a19fcb628b05e8c1b5251ecaaa',2146,732,'cable two arm curl on incline bench','1645','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 894761da-4986-4860-8731-6079cbce36fa

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Curl mit zwei Kabelgriffen auf der Schrägbank
Summary: Den Bizeps mit angelehntem Rücken einsetzen
Purpose: Den Bizeps mit angelehntem Rücken einsetzen
Setup: Die Schrägbank zwischen den tiefen Kabeln sichern und mit angelehntem Rücken die Griffe neben dem Sitz von unten nehmen.
Starting position: Die Schrägbank zwischen den tiefen Kabeln sichern und mit angelehntem Rücken die Griffe neben dem Sitz von unten nehmen.
Ordered execution: 1. Die Schrägbank zwischen den tiefen Kabeln sichern und mit angelehntem Rücken die Griffe neben dem Sitz von unten nehmen.
2. Beide Ellenbogen beugen und die Hände ohne Schultervorschub anheben.
3. Die Griffe langsam neben den Sitz senken und gesichert abgeben.
Finish and reset: Die Griffe langsam neben den Sitz senken und gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben neben dem Körper; Nur mit direkter Fachsicherung bei sicherer Übergabe üben und bei Schulterziehen stoppen
Quality criteria: Die Oberarme bleiben neben dem Körper. Nur mit direkter Fachsicherung bei sicherer Übergabe üben und bei Schulterziehen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben neben dem Körper. Die Lehne steiler einstellen lassen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Fachsicherung bei sicherer Übergabe üben und bei Schulterziehen stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Fachsicherung bei sicherer Übergabe üben und bei Schulterziehen stoppen.
Fallback: Die Lehne steiler einstellen lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Incline bench curl with two cable handles
Summary: Work the biceps with the back supported
Purpose: Work the biceps with the back supported
Setup: Secure the incline bench between low cables and support the back taking the handles underhand beside the seat.
Starting position: Secure the incline bench between low cables and support the back taking the handles underhand beside the seat.
Ordered execution: 1. Secure the incline bench between low cables and support the back taking the handles underhand beside the seat.
2. Bend both elbows lifting the hands without rolling the shoulders forward.
3. Lower the grips slowly beside the seat and hand them off securely.
Finish and reset: Lower the grips slowly beside the seat and hand them off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arms beside the body; Require direct expert spotting with a safe handoff and stop for shoulder pulling
Quality criteria: Keep the upper arms beside the body. Require direct expert spotting with a safe handoff and stop for shoulder pulling.
Common mistakes and corrections: Control is lost. → Keep the upper arms beside the body. Have the backrest set steeper.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct expert spotting with a safe handoff and stop for shoulder pulling.
Prerequisites: Understand the stop signal. Require direct expert spotting with a safe handoff and stop for shoulder pulling.
Fallback: Have the backrest set steeper
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Back against incline bench arms hang with cable grip in each hand. Both hands curl palm up then lower.'),
  ('named/poplar/wrist-v1.png','e6890dd2521ddfa12cb8b98baf5ad82ce303cfd0a7b3793b1ec015e01e35d1ee',2172,724,'cable reverse wrist curl','0210','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d40ac692-2095-4ad2-87ab-ab3266c87948

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Handgelenkstrecken im Sitz am tiefen Kabel
Summary: Die Handrücken mit aufgelegten Unterarmen anheben
Purpose: Die Handrücken mit aufgelegten Unterarmen anheben
Setup: Auf der Flachbank sitzen und die Unterarme mit der tiefen Stange im Obergriff so auf die Oberschenkel legen dass die Hände frei bleiben.
Starting position: Auf der Flachbank sitzen und die Unterarme mit der tiefen Stange im Obergriff so auf die Oberschenkel legen dass die Hände frei bleiben.
Ordered execution: 1. Auf der Flachbank sitzen und die Unterarme mit der tiefen Stange im Obergriff so auf die Oberschenkel legen dass die Hände frei bleiben.
2. Die Handrücken durch einen kleinen Bogen anheben und die Finger geschlossen halten.
3. Die Stange langsam bis zur geraden Handstellung sinken lassen.
Finish and reset: Die Stange langsam bis zur geraden Handstellung sinken lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme behalten Kontakt; Unter direkter Aufsicht mit sehr leichter Last üben und bei Gelenkdruck aufhören
Quality criteria: Die Unterarme behalten Kontakt. Unter direkter Aufsicht mit sehr leichter Last üben und bei Gelenkdruck aufhören.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme behalten Kontakt. Nur die gerade Stellung halten.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit sehr leichter Last üben und bei Gelenkdruck aufhören.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit sehr leichter Last üben und bei Gelenkdruck aufhören.
Fallback: Nur die gerade Stellung halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated low cable wrist extension
Summary: Lift the backs of the hands with forearms supported
Purpose: Lift the backs of the hands with forearms supported
Setup: Sit on a flat bench holding the low bar overhand with forearms on the thighs and hands free of the knees.
Starting position: Sit on a flat bench holding the low bar overhand with forearms on the thighs and hands free of the knees.
Ordered execution: 1. Sit on a flat bench holding the low bar overhand with forearms on the thighs and hands free of the knees.
2. Lift the backs of both hands in a small arc keeping the fingers closed.
3. Let the bar descend slowly to neutral wrists.
Finish and reset: Let the bar descend slowly to neutral wrists.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep forearms in contact; Use direct supervision with very light resistance and stop for joint pressure
Quality criteria: Keep forearms in contact. Use direct supervision with very light resistance and stop for joint pressure.
Common mistakes and corrections: Control is lost. → Keep forearms in contact. Hold neutral only.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with very light resistance and stop for joint pressure.
Prerequisites: Understand the stop signal. Use direct supervision with very light resistance and stop for joint pressure.
Fallback: Hold neutral only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sitting, forearms on thighs palms down holding straight bar from low cable over knees. Small wrist extension then neutral. Forearms never lift.'),
  ('named/poplar/stand-v1.png','23028cdbcb3ad8e199d2524a89424dd0bd80de4a650775ae84a1a91375d47b63',2172,724,'cable standing back wrist curl','0224','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 720800c0-6a76-4891-bb97-aec6af0fa024

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Kurzes Handgelenkstrecken im Stand am Kabel
Summary: Die Unterarmstrecker im Stand ansteuern
Purpose: Die Unterarmstrecker im Stand ansteuern
Setup: Vor der tiefen Rolle die gerade Stange von oben greifen und die Ellenbogen neben den Rippen beugen.
Starting position: Vor der tiefen Rolle die gerade Stange von oben greifen und die Ellenbogen neben den Rippen beugen.
Ordered execution: 1. Vor der tiefen Rolle die gerade Stange von oben greifen und die Ellenbogen neben den Rippen beugen.
2. Die Handrücken bei waagerechten Unterarmen ein kleines Stück nach oben führen.
3. Mit geschlossenem Griff bis zur neutralen Handstellung zurückkommen.
Finish and reset: Mit geschlossenem Griff bis zur neutralen Handstellung zurückkommen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben ruhig; Unter direkter Aufsicht mit sehr geringem Zug üben und bei Zittern anhalten
Quality criteria: Die Ellenbogen bleiben ruhig. Unter direkter Aufsicht mit sehr geringem Zug üben und bei Zittern anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben ruhig. Die Unterarme im Sitz abstützen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit sehr geringem Zug üben und bei Zittern anhalten.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit sehr geringem Zug üben und bei Zittern anhalten.
Fallback: Die Unterarme im Sitz abstützen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short standing cable wrist extension
Summary: Engage the forearm extensors in standing
Purpose: Engage the forearm extensors in standing
Setup: Stand facing the low pulley holding a straight bar overhand with elbows bent beside the ribs.
Starting position: Stand facing the low pulley holding a straight bar overhand with elbows bent beside the ribs.
Ordered execution: 1. Stand facing the low pulley holding a straight bar overhand with elbows bent beside the ribs.
2. Raise the backs of the hands slightly with forearms horizontal.
3. Keep the grip closed as the wrists return to neutral.
Finish and reset: Keep the grip closed as the wrists return to neutral.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Hold elbows still; Use direct supervision with very little resistance and stop for shaking
Quality criteria: Hold elbows still. Use direct supervision with very little resistance and stop for shaking.
Common mistakes and corrections: Control is lost. → Hold elbows still. Support the forearms while seated.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with very little resistance and stop for shaking.
Prerequisites: Understand the stop signal. Use direct supervision with very little resistance and stop for shaking.
Fallback: Support the forearms while seated
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing elbows tucked bent 90 degrees forearms horizontal overhand low cable bar. Extend wrists only then neutral.'),
  ('named/poplar/flex-v1.png','d35f430be65d18ab903cad47dff6c4aca8b824364eb4ff3f93dc4f3db9e4988c',2172,724,'cable wrist curl','0247','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 40410973-0700-4b1c-8727-57096722b5b8

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Handgelenkbeugen mit Unterarmauflage am tiefen Kabel
Summary: Die Handflächen bei ruhigen Unterarmen anheben
Purpose: Die Handflächen bei ruhigen Unterarmen anheben
Setup: An der Flachbank vor dem tiefen Kabel sitzen und beide Unterarme mit der Stange im Untergriff auf den Oberschenkeln ablegen.
Starting position: An der Flachbank vor dem tiefen Kabel sitzen und beide Unterarme mit der Stange im Untergriff auf den Oberschenkeln ablegen.
Ordered execution: 1. An der Flachbank vor dem tiefen Kabel sitzen und beide Unterarme mit der Stange im Untergriff auf den Oberschenkeln ablegen.
2. Die Handflächen leicht nach oben beugen und die Stange vollständig umfassen.
3. Die Stange langsam bis zur neutralen Stellung absenken und die Spannung lösen.
Finish and reset: Die Stange langsam bis zur neutralen Stellung absenken und die Spannung lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände ragen frei über die Knie; Nur unter direkter Aufsicht mit sehr leichter Last beginnen und bei Unterarmziehen abbrechen
Quality criteria: Die Hände ragen frei über die Knie. Nur unter direkter Aufsicht mit sehr leichter Last beginnen und bei Unterarmziehen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände ragen frei über die Knie. Die Handgelenke nur gerade halten.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit sehr leichter Last beginnen und bei Unterarmziehen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit sehr leichter Last beginnen und bei Unterarmziehen abbrechen.
Fallback: Die Handgelenke nur gerade halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported low cable wrist flexion
Summary: Lift the palms with forearms still
Purpose: Lift the palms with forearms still
Setup: Sit on a flat bench facing the low pulley resting both forearms on the thighs with the bar in an underhand grip.
Starting position: Sit on a flat bench facing the low pulley resting both forearms on the thighs with the bar in an underhand grip.
Ordered execution: 1. Sit on a flat bench facing the low pulley resting both forearms on the thighs with the bar in an underhand grip.
2. Curl the palms slightly upward maintaining a full grip on the bar.
3. Lower the bar slowly to neutral and release the tension.
Finish and reset: Lower the bar slowly to neutral and release the tension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Let hands extend freely beyond the knees; Use direct supervision with very light resistance and stop for forearm strain
Quality criteria: Let hands extend freely beyond the knees. Use direct supervision with very light resistance and stop for forearm strain.
Common mistakes and corrections: Control is lost. → Let hands extend freely beyond the knees. Hold wrists straight only.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with very light resistance and stop for forearm strain.
Prerequisites: Understand the stop signal. Use direct supervision with very light resistance and stop for forearm strain.
Fallback: Hold wrists straight only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated forearms resting on thighs holding low cable bar palms UP. Curl wrists only then neutral.'),
  ('named/poplar/alternate-v2.png','c29179cc4f298f6008c7467dc487eac108567ec75a9a9bc95c0e75461903e343',2172,724,'cable alternate triceps extension','0149','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 66e46a5a-bd81-4d48-92e5-18b13184e6af

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Abwechselndes Armstrecken nach hinten am Kabel
Summary: Die Ellenbogen im Wechsel bei ruhigem Oberarm strecken
Purpose: Die Ellenbogen im Wechsel bei ruhigem Oberarm strecken
Setup: Im kurzen Schrittstand vor dem tiefen Block leicht vorbeugen und den Einzelgriff bei gebeugtem Ellenbogen an der Seite halten.
Starting position: Im kurzen Schrittstand vor dem tiefen Block leicht vorbeugen und den Einzelgriff bei gebeugtem Ellenbogen an der Seite halten.
Ordered execution: 1. Im kurzen Schrittstand vor dem tiefen Block leicht vorbeugen und den Einzelgriff bei gebeugtem Ellenbogen an der Seite halten.
2. Den Unterarm nach hinten strecken und dabei die freie Hand am vorderen Oberschenkel abstützen.
3. Den Ellenbogen wieder beugen und nach vollständiger Entlastung zur anderen Seite wechseln.
Finish and reset: Den Ellenbogen wieder beugen und nach vollständiger Entlastung zur anderen Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberarm in Rumpfnähe halten; Nur unter direkter Aufsicht mit geübtem Griffwechsel beginnen und bei Rumpfdrehung stoppen
Quality criteria: Den Oberarm in Rumpfnähe halten. Nur unter direkter Aufsicht mit geübtem Griffwechsel beginnen und bei Rumpfdrehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberarm in Rumpfnähe halten. Eine Seite pro Satz üben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit geübtem Griffwechsel beginnen und bei Rumpfdrehung stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit geübtem Griffwechsel beginnen und bei Rumpfdrehung stoppen.
Fallback: Eine Seite pro Satz üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating backward cable elbow extension
Summary: Alternate elbow extensions with a steady upper arm
Purpose: Alternate elbow extensions with a steady upper arm
Setup: Lean slightly forward in a short split stance at the low cable holding one grip beside the body with elbow bent.
Starting position: Lean slightly forward in a short split stance at the low cable holding one grip beside the body with elbow bent.
Ordered execution: 1. Lean slightly forward in a short split stance at the low cable holding one grip beside the body with elbow bent.
2. Extend the forearm back bracing the free hand on the front thigh.
3. Bend the elbow again and change sides only after fully unloading.
Finish and reset: Bend the elbow again and change sides only after fully unloading.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arm close to the torso; Require direct supervision with a rehearsed hand change and stop if the trunk turns
Quality criteria: Keep the upper arm close to the torso. Require direct supervision with a rehearsed hand change and stop if the trunk turns.
Common mistakes and corrections: Control is lost. → Keep the upper arm close to the torso. Practice one side per set.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with a rehearsed hand change and stop if the trunk turns.
Prerequisites: Understand the stop signal. Require direct supervision with a rehearsed hand change and stop if the trunk turns.
Fallback: Practice one side per set
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Staggered slight lean, left hand stays on thigh. Right arm on low cable elbow bent then straightens behind hip then bends. Correct the pulley location! Athlete faces to the RIGHT, the cable machine stands at the RIGHT edge of each panel, IN FRONT of the athlete. Cable runs from floor pulley in FRONT to hand. No equipment behind the athlete.'),
  ('named/poplar/brace-v2.png','dd909eadc06c877459fd55c44b3c1756940a6cf292222ab8595fac8ab5591cba',2172,724,'cable concentration extension (on knee)','0152','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ddfcf5ac-5628-47c6-a3be-8eaae97407c8

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsstrecken mit Oberarmstütze am Oberschenkel und Kabel
Summary: Den Unterarm gegen den hohen Zug strecken
Purpose: Den Unterarm gegen den hohen Zug strecken
Setup: Im Sitz auf der Flachbank vor der hohen Rolle einen Griff nehmen und den Oberarm innen am Oberschenkel abstützen.
Starting position: Im Sitz auf der Flachbank vor der hohen Rolle einen Griff nehmen und den Oberarm innen am Oberschenkel abstützen.
Ordered execution: 1. Im Sitz auf der Flachbank vor der hohen Rolle einen Griff nehmen und den Oberarm innen am Oberschenkel abstützen.
2. Den Unterarm mit festem Ellenbogenpunkt Richtung Boden strecken und den Griff am Knie vorbeiführen.
3. Den Ellenbogen langsam beugen und vor dem Seitenwechsel den Griff sichern.
Finish and reset: Den Ellenbogen langsam beugen und vor dem Seitenwechsel den Griff sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Gelenk bleibt frei von direktem Druck; Nur unter direkter Aufsicht mit freier Zugbahn neben dem Bein üben und bei Kniedruck anhalten
Quality criteria: Das Gelenk bleibt frei von direktem Druck. Nur unter direkter Aufsicht mit freier Zugbahn neben dem Bein üben und bei Kniedruck anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Das Gelenk bleibt frei von direktem Druck. Den Streckweg verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit freier Zugbahn neben dem Bein üben und bei Kniedruck anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit freier Zugbahn neben dem Bein üben und bei Kniedruck anhalten.
Fallback: Den Streckweg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Thigh-braced cable triceps extension
Summary: Straighten the forearm against a high cable
Purpose: Straighten the forearm against a high cable
Setup: Sit on a flat bench facing the high pulley taking a single grip and bracing the upper arm against the inner thigh.
Starting position: Sit on a flat bench facing the high pulley taking a single grip and bracing the upper arm against the inner thigh.
Ordered execution: 1. Sit on a flat bench facing the high pulley taking a single grip and bracing the upper arm against the inner thigh.
2. Extend the forearm toward the floor moving past the knee with the elbow steady.
3. Bend the elbow slowly and secure the grip before changing sides.
Finish and reset: Bend the elbow slowly and secure the grip before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep direct pressure off the joint; Use direct supervision with clear travel beside the leg and stop for knee pressure
Quality criteria: Keep direct pressure off the joint. Use direct supervision with clear travel beside the leg and stop for knee pressure.
Common mistakes and corrections: Control is lost. → Keep direct pressure off the joint. Shorten the extension.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with clear travel beside the leg and stop for knee pressure.
Prerequisites: Understand the stop signal. Use direct supervision with clear travel beside the leg and stop for knee pressure.
Fallback: Shorten the extension
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit on flat bench facing high cable. Right elbow braced on inner thigh. Right hand lowers by extending elbow toward floor then returns, left hand on left thigh. Side view showing a single taut cable line from HIGH pulley in front of seated athlete to RIGHT hand only. RIGHT elbow braced on inner right thigh. Left hand remains on outer left thigh. Extend hand down to the floor then bend elbow to return.'),
  ('named/poplar/lean-v1.png','572e55a02e58ff7ab7910bc53825056d11c4b080c96b0c0bb7de6eee3cb30e46',2172,724,'cable incline pushdown','0172','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7b20e8a6-536c-4351-ba23-9628fc67e631

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsdruck mit breitem Obergriff in leichter Vorlage am Kabel
Summary: Die Arme bei leicht geneigtem Rumpf nach unten strecken
Purpose: Die Arme bei leicht geneigtem Rumpf nach unten strecken
Setup: Vor der hohen Rolle etwas vorbeugen und die gerade Stange knapp außerhalb der Schulterbreite von oben nehmen.
Starting position: Vor der hohen Rolle etwas vorbeugen und die gerade Stange knapp außerhalb der Schulterbreite von oben nehmen.
Ordered execution: 1. Vor der hohen Rolle etwas vorbeugen und die gerade Stange knapp außerhalb der Schulterbreite von oben nehmen.
2. Mit ruhigen Oberarmen die Stange zu den Oberschenkeln drücken und die Ellenbogen weich lassen.
3. Die Stange gebremst bis zur rechtwinkligen Ellenbogenbeugung steigen lassen.
Finish and reset: Die Stange gebremst bis zur rechtwinkligen Ellenbogenbeugung steigen lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Vorlage bleibt konstant; Unter direkter Aufsicht nach stabilem Standtest üben und bei Einsatz des Körpergewichts stoppen
Quality criteria: Die Vorlage bleibt konstant. Unter direkter Aufsicht nach stabilem Standtest üben und bei Einsatz des Körpergewichts stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Vorlage bleibt konstant. Aufrechter und enger greifen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nach stabilem Standtest üben und bei Einsatz des Körpergewichts stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nach stabilem Standtest üben und bei Einsatz des Körpergewichts stoppen.
Fallback: Aufrechter und enger greifen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide overhand cable pushdown with slight lean
Summary: Extend the arms downward with a slight torso lean
Purpose: Extend the arms downward with a slight torso lean
Setup: Lean slightly forward facing the high pulley and take the straight bar from above just outside shoulder width.
Starting position: Lean slightly forward facing the high pulley and take the straight bar from above just outside shoulder width.
Ordered execution: 1. Lean slightly forward facing the high pulley and take the straight bar from above just outside shoulder width.
2. Keep the upper arms still pressing the bar toward the thighs with elbows soft.
3. Allow the bar to rise slowly until the elbows form a right angle.
Finish and reset: Allow the bar to rise slowly until the elbows form a right angle.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain the same lean; Use direct supervision after testing balance and stop if body weight drives the bar
Quality criteria: Maintain the same lean. Use direct supervision after testing balance and stop if body weight drives the bar.
Common mistakes and corrections: Control is lost. → Maintain the same lean. Stand more upright and narrow the grip.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision after testing balance and stop if body weight drives the bar.
Prerequisites: Understand the stop signal. Use direct supervision after testing balance and stop if body weight drives the bar.
Fallback: Stand more upright and narrow the grip
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Slight forward lean. Wide hands over straight bar on high cable, extend elbows pressing down to thighs then return.'),
  ('named/poplar/lift-v1.png','3f4d12d43f310747d299eb355f4c16c4dc2a759fab70a14365ec0f6c84777c4a',2172,724,'cable incline triceps extension','0173','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3b2bd45e-ad9c-4a05-8f6b-12fe3c6eeef1

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Überkopfstrecken mit Stange vom tiefen Kabel im Stand
Summary: Beide Ellenbogen gegen den tiefen Zug strecken
Purpose: Beide Ellenbogen gegen den tiefen Zug strecken
Setup: Im Schrittstand mit dem Rücken zur tiefen Rolle die Stange über Kopf mit leicht gebeugten Ellenbogen gesichert übernehmen.
Starting position: Im Schrittstand mit dem Rücken zur tiefen Rolle die Stange über Kopf mit leicht gebeugten Ellenbogen gesichert übernehmen.
Ordered execution: 1. Im Schrittstand mit dem Rücken zur tiefen Rolle die Stange über Kopf mit leicht gebeugten Ellenbogen gesichert übernehmen.
2. Die Arme bei ruhigen Oberarmen nach oben strecken und die Stange frei über dem Kopf halten.
3. Die Ellenbogen nur wenig beugen und die Stange mit Unterstützung abgeben.
Finish and reset: Die Ellenbogen nur wenig beugen und die Stange mit Unterstützung abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Rücken bleibt lang und die Rippen unten; Nur mit direkter Fachsicherung bei sicherer Übergabe und freiem Kabelweg üben und bei Nackenkontakt stoppen
Quality criteria: Der Rücken bleibt lang und die Rippen unten. Nur mit direkter Fachsicherung bei sicherer Übergabe und freiem Kabelweg üben und bei Nackenkontakt stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Rücken bleibt lang und die Rippen unten. Die Beugung weiter verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Fachsicherung bei sicherer Übergabe und freiem Kabelweg üben und bei Nackenkontakt stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Fachsicherung bei sicherer Übergabe und freiem Kabelweg üben und bei Nackenkontakt stoppen.
Fallback: Die Beugung weiter verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing overhead straight-bar extension from a low cable
Summary: Extend both elbows against a low pull
Purpose: Extend both elbows against a low pull
Setup: Stand staggered facing away from the low pulley receiving the overhead bar safely with elbows slightly bent.
Starting position: Stand staggered facing away from the low pulley receiving the overhead bar safely with elbows slightly bent.
Ordered execution: 1. Stand staggered facing away from the low pulley receiving the overhead bar safely with elbows slightly bent.
2. Straighten the elbows with upper arms steady keeping the bar clear above the head.
3. Bend the elbows just a little and hand off the bar with assistance.
Finish and reset: Bend the elbows just a little and hand off the bar with assistance.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the spine long and ribs down; Require direct expert spotting with safe handoff and clear travel and stop for neck contact
Quality criteria: Keep the spine long and ribs down. Require direct expert spotting with safe handoff and clear travel and stop for neck contact.
Common mistakes and corrections: Control is lost. → Keep the spine long and ribs down. Reduce the bend further.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct expert spotting with safe handoff and clear travel and stop for neck contact.
Prerequisites: Understand the stop signal. Require direct expert spotting with safe handoff and clear travel and stop for neck contact.
Fallback: Reduce the bend further
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Staggered stance cable from behind. High upper arms, straight bar safely overhead with elbows bent slightly, extend then slightly bend.'),
  ('named/poplar/kick-v1.png','99535fd949f344df2d98df05d1bf695a52c468dbda907ceff4256408abb218e5',2172,724,'cable kickback','0860','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b03c39b6-2eac-44df-9953-5644b9c0884e

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Hintere Schulter / Rear Deltoids

Movement patterns: Hüftbeuge / Hinge, Drücken / Push

German exercise reference
Name: Einarmiger Kabel-Kickback in stabiler Vorlage
Summary: Den Ellenbogen neben dem Rumpf nach hinten strecken
Purpose: Den Ellenbogen neben dem Rumpf nach hinten strecken
Setup: Vor dem tiefen Block die Hüfte beugen und den Einzelgriff mit rechtwinkligem Ellenbogen unter der Schulter halten.
Starting position: Vor dem tiefen Block die Hüfte beugen und den Einzelgriff mit rechtwinkligem Ellenbogen unter der Schulter halten.
Ordered execution: 1. Vor dem tiefen Block die Hüfte beugen und den Einzelgriff mit rechtwinkligem Ellenbogen unter der Schulter halten.
2. Mit angelegtem Oberarm die Hand hinter die Hüfte führen bis der Arm fast gestreckt ist.
3. Den Unterarm langsam unter den Ellenbogen zurückbringen und nach dem Satz wechseln.
Finish and reset: Den Unterarm langsam unter den Ellenbogen zurückbringen und nach dem Satz wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die freie Hand stützt am Oberschenkel; Unter direkter Aufsicht mit stabilem Hüftknick üben und bei Schulterausweichen anhalten
Quality criteria: Die freie Hand stützt am Oberschenkel. Unter direkter Aufsicht mit stabilem Hüftknick üben und bei Schulterausweichen anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die freie Hand stützt am Oberschenkel. Den Endpunkt vor der Hüfte wählen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit stabilem Hüftknick üben und bei Schulterausweichen anhalten.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit stabilem Hüftknick üben und bei Schulterausweichen anhalten.
Fallback: Den Endpunkt vor der Hüfte wählen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm hinged cable kickback
Summary: Straighten the elbow back beside the body
Purpose: Straighten the elbow back beside the body
Setup: Hinge at the hips facing a low pulley holding the single grip below the shoulder with elbow at a right angle.
Starting position: Hinge at the hips facing a low pulley holding the single grip below the shoulder with elbow at a right angle.
Ordered execution: 1. Hinge at the hips facing a low pulley holding the single grip below the shoulder with elbow at a right angle.
2. Keep the upper arm tucked bringing the hand behind the hip until the arm is nearly straight.
3. Return the forearm slowly below the elbow and switch after the set.
Finish and reset: Return the forearm slowly below the elbow and switch after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Brace the free hand on the thigh; Use direct supervision with a steady hinge and stop if the shoulder shifts
Quality criteria: Brace the free hand on the thigh. Use direct supervision with a steady hinge and stop if the shoulder shifts.
Common mistakes and corrections: Control is lost. → Brace the free hand on the thigh. Finish short of the hip.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with a steady hinge and stop if the shoulder shifts.
Prerequisites: Understand the stop signal. Use direct supervision with a steady hinge and stop if the shoulder shifts.
Fallback: Finish short of the hip
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Left hand rests on thigh, hip hinge. Right arm holding low cable grip with elbow tucked, forearm below elbow, extends back then returns.'),
  ('named/poplar/kneel-v1.png','9571d3b084f2b717b6cc93b49217db1a6f2e720f28b717608b4f8b4f49e20bc5',2148,732,'cable kneeling triceps extension','0176','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 674beba7-f406-4deb-b779-723f39aceb51

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Kniender Trizepsdruck mit Seil am hohen Kabel
Summary: Die Ellenbogen im hohen Kniestand strecken
Purpose: Die Ellenbogen im hohen Kniestand strecken
Setup: Auf einer Matte vor der hohen Rolle aufrecht knien und die Seilenden mit gebeugten Ellenbogen vor der Brust halten.
Starting position: Auf einer Matte vor der hohen Rolle aufrecht knien und die Seilenden mit gebeugten Ellenbogen vor der Brust halten.
Ordered execution: 1. Auf einer Matte vor der hohen Rolle aufrecht knien und die Seilenden mit gebeugten Ellenbogen vor der Brust halten.
2. Die Oberarme neben dem Körper lassen und beide Hände nach unten zu den Hüften drücken.
3. Das Seil kontrolliert bis vor den Brustkorb zurückkommen lassen.
Finish and reset: Das Seil kontrolliert bis vor den Brustkorb zurückkommen lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt über den Knien; Nur unter direkter Aufsicht nach stabilem Kniestand üben und bei Vorwärtskippen stoppen
Quality criteria: Das Becken bleibt über den Knien. Nur unter direkter Aufsicht nach stabilem Kniestand üben und bei Vorwärtskippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt über den Knien. Den Druck im Stand üben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Kniestand üben und bei Vorwärtskippen stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Kniestand üben und bei Vorwärtskippen stoppen.
Fallback: Den Druck im Stand üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Kneeling high cable rope pushdown
Summary: Extend the elbows in tall kneeling
Purpose: Extend the elbows in tall kneeling
Setup: Kneel upright on a mat facing the high pulley with elbows bent and rope ends in front of the chest.
Starting position: Kneel upright on a mat facing the high pulley with elbows bent and rope ends in front of the chest.
Ordered execution: 1. Kneel upright on a mat facing the high pulley with elbows bent and rope ends in front of the chest.
2. Keep upper arms beside the body and press both hands down to the hips.
3. Let the rope return under control in front of the chest.
Finish and reset: Let the rope return under control in front of the chest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis over the knees; Use direct supervision after stable kneeling and stop if tipping forward
Quality criteria: Keep the pelvis over the knees. Use direct supervision after stable kneeling and stop if tipping forward.
Common mistakes and corrections: Control is lost. → Keep the pelvis over the knees. Practice the press standing.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision after stable kneeling and stop if tipping forward.
Prerequisites: Understand the stop signal. Use direct supervision after stable kneeling and stop if tipping forward.
Fallback: Practice the press standing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Tall kneeling on mat facing high cable holding rope with elbows tucked. Press down from chest to hips then return.'),
  ('named/poplar/supine-v1.png','c3bbad2890bce40d10dd3e80d79a499cc9a0dfd87e0f61d710f6cf23d9606d2f',2172,724,'cable lying triceps extension v. 2','0186','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 67e56dc8-e969-4e61-bdd6-380005b7571b

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsstrecken in Rückenlage auf der Flachbank mit Kabelseil
Summary: Die Unterarme über der Brust strecken
Purpose: Die Unterarme über der Brust strecken
Setup: Auf der Flachbank mit dem Kopf zur tiefen Rolle die Seilenden über der Brust mit fast langen Armen übernehmen.
Starting position: Auf der Flachbank mit dem Kopf zur tiefen Rolle die Seilenden über der Brust mit fast langen Armen übernehmen.
Ordered execution: 1. Auf der Flachbank mit dem Kopf zur tiefen Rolle die Seilenden über der Brust mit fast langen Armen übernehmen.
2. Die Ellenbogen etwas beugen und die Hände mit Abstand über der Stirn halten.
3. Die Arme wieder über der Brust strecken und die Griffe gesichert zurückgeben.
Finish and reset: Die Arme wieder über der Brust strecken und die Griffe gesichert zurückgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben möglichst senkrecht; Nur mit direkter Fachsicherung bei geübter Übergabe beginnen und bei Annäherung ans Gesicht stoppen
Quality criteria: Die Oberarme bleiben möglichst senkrecht. Nur mit direkter Fachsicherung bei geübter Übergabe beginnen und bei Annäherung ans Gesicht stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben möglichst senkrecht. Den Beugeweg verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Fachsicherung bei geübter Übergabe beginnen und bei Annäherung ans Gesicht stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Fachsicherung bei geübter Übergabe beginnen und bei Annäherung ans Gesicht stoppen.
Fallback: Den Beugeweg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Flat bench lying cable rope triceps extension
Summary: Straighten the forearms above the chest
Purpose: Straighten the forearms above the chest
Setup: Lie on a flat bench with head toward the low pulley receiving the rope ends above the chest with arms nearly long.
Starting position: Lie on a flat bench with head toward the low pulley receiving the rope ends above the chest with arms nearly long.
Ordered execution: 1. Lie on a flat bench with head toward the low pulley receiving the rope ends above the chest with arms nearly long.
2. Bend the elbows slightly keeping the hands well above the forehead.
3. Extend above the chest again and hand the grips back securely.
Finish and reset: Extend above the chest again and hand the grips back securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arms nearly vertical; Require direct expert spotting with a rehearsed handoff and stop if hands approach the face
Quality criteria: Keep the upper arms nearly vertical. Require direct expert spotting with a rehearsed handoff and stop if hands approach the face.
Common mistakes and corrections: Control is lost. → Keep the upper arms nearly vertical. Reduce the elbow bend.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct expert spotting with a rehearsed handoff and stop if hands approach the face.
Prerequisites: Understand the stop signal. Require direct expert spotting with a rehearsed handoff and stop if hands approach the face.
Fallback: Reduce the elbow bend
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. On flat bench face up, cable from behind head. Upper arms vertical. Hands with rope over chest, bend elbows a little then extend.'),
  ('named/poplar/push-v1.png','b4f7099bd23c885a8dc2cfb810b42a2ad1cf4f2608a7074a475a0c4f440b6c88',2149,732,'cable one arm tricep pushdown','1723','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a53562c8-5ec1-4947-88bb-9d61ceab30d1

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Einarmiges Trizepsdrücken mit Einzelgriff am hohen Kabel
Summary: Einen Unterarm gegen den hohen Zug nach unten drücken
Purpose: Einen Unterarm gegen den hohen Zug nach unten drücken
Setup: Im Stand vor der hohen Rolle den Einzelgriff von oben bei gebeugtem Ellenbogen vor der Taille halten.
Starting position: Im Stand vor der hohen Rolle den Einzelgriff von oben bei gebeugtem Ellenbogen vor der Taille halten.
Ordered execution: 1. Im Stand vor der hohen Rolle den Einzelgriff von oben bei gebeugtem Ellenbogen vor der Taille halten.
2. Den Griff zur gleichseitigen Hüfte drücken und den Oberarm neben den Rippen halten.
3. Die Hand gebremst vor die Taille führen und vor dem Wechsel den Gewichtsblock absetzen.
Finish and reset: Die Hand gebremst vor die Taille führen und vor dem Wechsel den Gewichtsblock absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die freie Hand bleibt an der Hüfte; Unter direkter Aufsicht nur bei sicherer Griffhöhe üben und bei nach vorne wandernder Schulter stoppen
Quality criteria: Die freie Hand bleibt an der Hüfte. Unter direkter Aufsicht nur bei sicherer Griffhöhe üben und bei nach vorne wandernder Schulter stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die freie Hand bleibt an der Hüfte. Den Druckweg verkürzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nur bei sicherer Griffhöhe üben und bei nach vorne wandernder Schulter stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nur bei sicherer Griffhöhe üben und bei nach vorne wandernder Schulter stoppen.
Fallback: Den Druckweg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm high cable handle pushdown
Summary: Press one forearm down against a high pull
Purpose: Press one forearm down against a high pull
Setup: Stand facing the high pulley holding a single handle from above in front of the waist with elbow bent.
Starting position: Stand facing the high pulley holding a single handle from above in front of the waist with elbow bent.
Ordered execution: 1. Stand facing the high pulley holding a single handle from above in front of the waist with elbow bent.
2. Press the handle toward the same hip keeping the upper arm beside the ribs.
3. Guide the hand back in front of the waist settling the stack before changing sides.
Finish and reset: Guide the hand back in front of the waist settling the stack before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the free hand on the hip; Use direct supervision with safe grip height and stop if the shoulder rolls forward
Quality criteria: Keep the free hand on the hip. Use direct supervision with safe grip height and stop if the shoulder rolls forward.
Common mistakes and corrections: Control is lost. → Keep the free hand on the hip. Shorten the press.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with safe grip height and stop if the shoulder rolls forward.
Prerequisites: Understand the stop signal. Use direct supervision with safe grip height and stop if the shoulder rolls forward.
Fallback: Shorten the press
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Facing high pulley. Left hand stationary on hip throughout, right hand pushes single handle from waist down to hip then returns.'),
  ('named/poplar/over-v1.png','2ef0610976310e2e796c512314b73ea4d7c2f7c4b645ff675066699eed199d4f',2172,724,'cable overhead triceps extension (rope attachment)','0194','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8552bb74-ecf1-4d24-a4d1-293d1dc71e75

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Überkopfstrecken mit Seil vom hohen Kabel im Schrittstand
Summary: Die Ellenbogen bei angehobenen Oberarmen strecken
Purpose: Die Ellenbogen bei angehobenen Oberarmen strecken
Setup: Mit dem Rücken zur hohen Rolle im Schrittstand die Seilenden mit gebeugten Ellenbogen oberhalb des Kopfes übernehmen.
Starting position: Mit dem Rücken zur hohen Rolle im Schrittstand die Seilenden mit gebeugten Ellenbogen oberhalb des Kopfes übernehmen.
Ordered execution: 1. Mit dem Rücken zur hohen Rolle im Schrittstand die Seilenden mit gebeugten Ellenbogen oberhalb des Kopfes übernehmen.
2. Die Unterarme schräg nach vorne oben strecken und den Oberkörper ruhig halten.
3. Die Hände nur so weit zurückführen dass Kopf und Seil frei bleiben und die Griffe gesichert abgeben.
Finish and reset: Die Hände nur so weit zurückführen dass Kopf und Seil frei bleiben und die Griffe gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen zeigen nach vorne; Nur mit direkter Fachsicherung nach sicherer Übergabe üben und bei Rückenüberstreckung anhalten
Quality criteria: Die Ellenbogen zeigen nach vorne. Nur mit direkter Fachsicherung nach sicherer Übergabe üben und bei Rückenüberstreckung anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen zeigen nach vorne. Die Arme weniger weit beugen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Fachsicherung nach sicherer Übergabe üben und bei Rückenüberstreckung anhalten.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Fachsicherung nach sicherer Übergabe üben und bei Rückenüberstreckung anhalten.
Fallback: Die Arme weniger weit beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Split-stance overhead rope extension from a high cable
Summary: Extend the elbows with upper arms raised
Purpose: Extend the elbows with upper arms raised
Setup: Stand staggered facing away from the high pulley receiving the rope ends above the head with elbows bent.
Starting position: Stand staggered facing away from the high pulley receiving the rope ends above the head with elbows bent.
Ordered execution: 1. Stand staggered facing away from the high pulley receiving the rope ends above the head with elbows bent.
2. Straighten the forearms diagonally forward and up holding the torso still.
3. Return only while the rope clears the head and hand off the grips securely.
Finish and reset: Return only while the rope clears the head and hand off the grips securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Point the elbows forward; Require direct expert spotting after safe handoff and stop if the back arches
Quality criteria: Point the elbows forward. Require direct expert spotting after safe handoff and stop if the back arches.
Common mistakes and corrections: Control is lost. → Point the elbows forward. Use less elbow bend.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct expert spotting after safe handoff and stop if the back arches.
Prerequisites: Understand the stop signal. Require direct expert spotting after safe handoff and stop if the back arches.
Fallback: Use less elbow bend
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing facing away from high cable behind, rope overhead. Elbows high bent, extend arms diagonally up then bend above head.'),
  ('named/poplar/press-v1.png','271274c3cc93c9c91134ed5ece8c60ca6adaaa52b61452e162fb0b7ca4c15c31',2172,724,'cable pushdown','0201','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: aba38e21-4137-4b41-9961-9fc52a19463b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Gerades Trizepsdrücken im Obergriff am hohen Kabel
Summary: Die Ellenbogen im aufrechten Stand strecken
Purpose: Die Ellenbogen im aufrechten Stand strecken
Setup: Vor der hohen Rolle die gerade Stange schulterbreit von oben mit rechtwinklig gebeugten Ellenbogen greifen.
Starting position: Vor der hohen Rolle die gerade Stange schulterbreit von oben mit rechtwinklig gebeugten Ellenbogen greifen.
Ordered execution: 1. Vor der hohen Rolle die gerade Stange schulterbreit von oben mit rechtwinklig gebeugten Ellenbogen greifen.
2. Die Stange mit fest angelegten Oberarmen knapp vor die Oberschenkel drücken.
3. Die Ellenbogen langsam wieder bis zum rechten Winkel beugen und die Stange kontrollieren.
Finish and reset: Die Ellenbogen langsam wieder bis zum rechten Winkel beugen und die Stange kontrollieren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Unter direkter Aufsicht mit sicher erreichbarer Stange üben und bei Oberkörperschwung anhalten
Quality criteria: Die Handgelenke bleiben gerade. Unter direkter Aufsicht mit sicher erreichbarer Stange üben und bei Oberkörperschwung anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Den Weg nach unten verkürzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit sicher erreichbarer Stange üben und bei Oberkörperschwung anhalten.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit sicher erreichbarer Stange üben und bei Oberkörperschwung anhalten.
Fallback: Den Weg nach unten verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Upright overhand straight-bar cable pushdown
Summary: Extend the elbows from an upright stance
Purpose: Extend the elbows from an upright stance
Setup: Face the high pulley taking a straight bar overhand at shoulder width with elbows at right angles.
Starting position: Face the high pulley taking a straight bar overhand at shoulder width with elbows at right angles.
Ordered execution: 1. Face the high pulley taking a straight bar overhand at shoulder width with elbows at right angles.
2. Keep upper arms tucked and press the bar just in front of the thighs.
3. Slowly bend the elbows to a right angle again keeping control of the bar.
Finish and reset: Slowly bend the elbows to a right angle again keeping control of the bar.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Use direct supervision with the bar in safe reach and stop for upper body sway
Quality criteria: Keep wrists straight. Use direct supervision with the bar in safe reach and stop for upper body sway.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Shorten the downward path.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with the bar in safe reach and stop for upper body sway.
Prerequisites: Understand the stop signal. Use direct supervision with the bar in safe reach and stop for upper body sway.
Fallback: Shorten the downward path
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing facing high cable. Overhand straight bar elbows bent, press down to thighs then return.'),
  ('named/poplar/split-v1.png','71ecb7876b1454803e5abe25b91d7affd5c1b162c60bec19952dd9f9be289797',2149,732,'cable pushdown (with rope attachment)','0200','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 34591c21-2d95-4588-9ffc-7f3c88f56afd

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsdruck mit geteilten Seilenden am hohen Kabel
Summary: Die Seilenden beim Strecken der Ellenbogen trennen
Purpose: Die Seilenden beim Strecken der Ellenbogen trennen
Setup: Im aufrechten Stand vor der hohen Rolle je ein Seilende vor der Taille mit Handflächen zueinander halten.
Starting position: Im aufrechten Stand vor der hohen Rolle je ein Seilende vor der Taille mit Handflächen zueinander halten.
Ordered execution: 1. Im aufrechten Stand vor der hohen Rolle je ein Seilende vor der Taille mit Handflächen zueinander halten.
2. Beide Ellenbogen strecken und das Seil neben den Hüften leicht auseinanderführen.
3. Die Hände zur Mitte zurückbringen und die Unterarme bis zur Waagerechten heben lassen.
Finish and reset: Die Hände zur Mitte zurückbringen und die Unterarme bis zur Waagerechten heben lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben neben den Rippen; Unter direkter Aufsicht nur bei sicherem Seilgriff beginnen und bei Rutschen abbrechen
Quality criteria: Die Oberarme bleiben neben den Rippen. Unter direkter Aufsicht nur bei sicherem Seilgriff beginnen und bei Rutschen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben neben den Rippen. Die Enden enger zusammenlassen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nur bei sicherem Seilgriff beginnen und bei Rutschen abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nur bei sicherem Seilgriff beginnen und bei Rutschen abbrechen.
Fallback: Die Enden enger zusammenlassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: High cable split-rope triceps press
Summary: Separate the rope ends as the elbows straighten
Purpose: Separate the rope ends as the elbows straighten
Setup: Stand upright at the high pulley holding a rope end in each hand in front of the waist with palms inward.
Starting position: Stand upright at the high pulley holding a rope end in each hand in front of the waist with palms inward.
Ordered execution: 1. Stand upright at the high pulley holding a rope end in each hand in front of the waist with palms inward.
2. Extend both elbows spreading the rope ends slightly beside the hips.
3. Return the hands toward center letting the forearms rise to horizontal.
Finish and reset: Return the hands toward center letting the forearms rise to horizontal.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep upper arms beside the ribs; Use direct supervision with secure rope contact and stop if slipping occurs
Quality criteria: Keep upper arms beside the ribs. Use direct supervision with secure rope contact and stop if slipping occurs.
Common mistakes and corrections: Control is lost. → Keep upper arms beside the ribs. Keep the ends closer.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with secure rope contact and stop if slipping occurs.
Prerequisites: Understand the stop signal. Use direct supervision with secure rope contact and stop if slipping occurs.
Fallback: Keep the ends closer
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Facing high pulley holding short rope. Bent elbows, press down spreading rope ends slightly by hips, return.'),
  ('named/poplar/under-v1.png','499a08037bb03ddbba0ebfde84bba540a0d5cbca030caaf9997de6994acc84fb',2172,724,'cable reverse-grip pushdown','0207','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: be61da62-5955-48c8-80bc-28d3e8f948e5

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsdrücken mit gerader Stange im Untergriff am Kabel
Summary: Die Arme bei nach oben gerichteten Handflächen strecken
Purpose: Die Arme bei nach oben gerichteten Handflächen strecken
Setup: Vor dem hohen Block die Stange schulterbreit von unten mit eng angelegten Ellenbogen fassen.
Starting position: Vor dem hohen Block die Stange schulterbreit von unten mit eng angelegten Ellenbogen fassen.
Ordered execution: 1. Vor dem hohen Block die Stange schulterbreit von unten mit eng angelegten Ellenbogen fassen.
2. Die Unterarme gegen den Seilzug bis knapp vor die Oberschenkel senken und die Handgelenke stabil halten.
3. Die Stange langsam bis vor den Bauch steigen lassen und die Last absetzen.
Finish and reset: Die Stange langsam bis vor den Bauch steigen lassen und die Last absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Daumen umschließen die Stange; Nur unter direkter Aufsicht mit leichtem Zug und sicherem Untergriff üben und bei Handgelenkdruck stoppen
Quality criteria: Beide Daumen umschließen die Stange. Nur unter direkter Aufsicht mit leichtem Zug und sicherem Untergriff üben und bei Handgelenkdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Daumen umschließen die Stange. Zum Obergriff wechseln.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit leichtem Zug und sicherem Untergriff üben und bei Handgelenkdruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit leichtem Zug und sicherem Untergriff üben und bei Handgelenkdruck stoppen.
Fallback: Zum Obergriff wechseln
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Underhand straight-bar cable triceps pushdown
Summary: Straighten the arms with palms facing upward
Purpose: Straighten the arms with palms facing upward
Setup: Stand at the high pulley taking the bar from below at shoulder width with elbows tucked.
Starting position: Stand at the high pulley taking the bar from below at shoulder width with elbows tucked.
Ordered execution: 1. Stand at the high pulley taking the bar from below at shoulder width with elbows tucked.
2. Lower the forearms against cable tension to just ahead of the thighs keeping the wrists steady.
3. Let the bar rise slowly in front of the abdomen and settle the load.
Finish and reset: Let the bar rise slowly in front of the abdomen and settle the load.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Wrap both thumbs around the bar; Use direct supervision with light tension and secure underhand grip and stop for wrist pressure
Quality criteria: Wrap both thumbs around the bar. Use direct supervision with light tension and secure underhand grip and stop for wrist pressure.
Common mistakes and corrections: Control is lost. → Wrap both thumbs around the bar. Change to an overhand grip.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with light tension and secure underhand grip and stop for wrist pressure.
Prerequisites: Understand the stop signal. Use direct supervision with light tension and secure underhand grip and stop for wrist pressure.
Fallback: Change to an overhand grip
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing facing high cable. Palms facing UP under a straight bar. Extend elbows to bring bar down to thighs then return.'),
  ('named/poplar/slant-v1.png','acc8e800de548d3e453f64b275a17fe3a2c3d77efa9a2396b05000fcd7ca5091',2172,724,'cable rope incline tricep extension','1725','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 77839167-a9e9-4ae5-b8f0-cd7332286768

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsstrecken mit Kabelseil und fester Schräglehne
Summary: Die Ellenbogen mit abgestütztem Rücken strecken
Purpose: Die Ellenbogen mit abgestütztem Rücken strecken
Setup: Mit dem Rücken zur Rolle auf der gesicherten Schrägbank sitzen und die Seilenden mit gebeugten Ellenbogen über Kopf übernehmen.
Starting position: Mit dem Rücken zur Rolle auf der gesicherten Schrägbank sitzen und die Seilenden mit gebeugten Ellenbogen über Kopf übernehmen.
Ordered execution: 1. Mit dem Rücken zur Rolle auf der gesicherten Schrägbank sitzen und die Seilenden mit gebeugten Ellenbogen über Kopf übernehmen.
2. Die Unterarme nach vorne oben verlängern und die Oberarme nahe am Kopf lassen.
3. Das Seil mit Abstand zum Kopf zurückführen und gesichert abgeben.
Finish and reset: Das Seil mit Abstand zum Kopf zurückführen und gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Rücken bleibt an der Lehne; Nur mit direkter Fachsicherung nach freier Seilprobe üben und bei Kontakt mit der Lehne stoppen
Quality criteria: Der Rücken bleibt an der Lehne. Nur mit direkter Fachsicherung nach freier Seilprobe üben und bei Kontakt mit der Lehne stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Rücken bleibt an der Lehne. Den oberen Winkel reduzieren.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Fachsicherung nach freier Seilprobe üben und bei Kontakt mit der Lehne stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Fachsicherung nach freier Seilprobe üben und bei Kontakt mit der Lehne stoppen.
Fallback: Den oberen Winkel reduzieren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported incline bench cable rope triceps extension
Summary: Straighten the elbows with back support
Purpose: Straighten the elbows with back support
Setup: Sit facing away from the pulley on a secured incline bench receiving the rope ends overhead with elbows bent.
Starting position: Sit facing away from the pulley on a secured incline bench receiving the rope ends overhead with elbows bent.
Ordered execution: 1. Sit facing away from the pulley on a secured incline bench receiving the rope ends overhead with elbows bent.
2. Extend the forearms forward and up holding the upper arms close to the head.
3. Return the rope clear of the head and hand it off securely.
Finish and reset: Return the rope clear of the head and hand it off securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain back contact with the support; Require direct expert spotting after a clear cable test and stop if the rope touches the bench
Quality criteria: Maintain back contact with the support. Require direct expert spotting after a clear cable test and stop if the rope touches the bench.
Common mistakes and corrections: Control is lost. → Maintain back contact with the support. Reduce the top angle.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct expert spotting after a clear cable test and stop if the rope touches the bench.
Prerequisites: Understand the stop signal. Require direct expert spotting after a clear cable test and stop if the rope touches the bench.
Fallback: Reduce the top angle
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. On incline bench with cable behind and head clear. Rope above head, elbows bent then extend diagonally up then bend.'),
  ('named/poplar/floor-v1.png','31a6aa3e1975b4967182dc6476d915d855f86c0e921877c9235a5151193eb3b3',2172,724,'cable rope lying on floor tricep extension','1726','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e9265337-0c25-4e09-9417-945baec4c95f

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsstrecken am tiefen Kabel in Rückenlage auf der Matte
Summary: Die Unterarme bei aufliegendem Rumpf nach oben strecken
Purpose: Die Unterarme bei aufliegendem Rumpf nach oben strecken
Setup: Mit aufgestellten Füßen auf einer Matte liegen und den Seilgriff vom tiefen Block hinter dem Kopf mit den Händen über der Brust übernehmen.
Starting position: Mit aufgestellten Füßen auf einer Matte liegen und den Seilgriff vom tiefen Block hinter dem Kopf mit den Händen über der Brust übernehmen.
Ordered execution: 1. Mit aufgestellten Füßen auf einer Matte liegen und den Seilgriff vom tiefen Block hinter dem Kopf mit den Händen über der Brust übernehmen.
2. Beide Ellenbogen bei senkrechten Oberarmen leicht beugen und die Seilenden hoch über der Stirn halten.
3. Die Arme nach oben strecken und den Griff mit Unterstützung zurückgeben.
Finish and reset: Die Arme nach oben strecken und den Griff mit Unterstützung zurückgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Kopf bleibt auf der Matte; Nur mit direkter Fachsicherung und freier Kabelführung üben und bei Annäherung ans Gesicht stoppen
Quality criteria: Der Kopf bleibt auf der Matte. Nur mit direkter Fachsicherung und freier Kabelführung üben und bei Annäherung ans Gesicht stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Kopf bleibt auf der Matte. Die Beugung weiter verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Fachsicherung und freier Kabelführung üben und bei Annäherung ans Gesicht stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Fachsicherung und freier Kabelführung üben und bei Annäherung ans Gesicht stoppen.
Fallback: Die Beugung weiter verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine mat triceps extension from a low cable
Summary: Extend the forearms upward with the torso supported
Purpose: Extend the forearms upward with the torso supported
Setup: Lie on a mat with feet planted receiving the rope from a low pulley behind the head with hands above the chest.
Starting position: Lie on a mat with feet planted receiving the rope from a low pulley behind the head with hands above the chest.
Ordered execution: 1. Lie on a mat with feet planted receiving the rope from a low pulley behind the head with hands above the chest.
2. Bend both elbows slightly with upper arms vertical keeping the rope ends high over the forehead.
3. Straighten the arms upward and return the grip with assistance.
Finish and reset: Straighten the arms upward and return the grip with assistance.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the head on the mat; Require direct expert spotting with clear cable travel and stop if the rope approaches the face
Quality criteria: Rest the head on the mat. Require direct expert spotting with clear cable travel and stop if the rope approaches the face.
Common mistakes and corrections: Control is lost. → Rest the head on the mat. Reduce the bend further.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct expert spotting with clear cable travel and stop if the rope approaches the face.
Prerequisites: Understand the stop signal. Require direct expert spotting with clear cable travel and stop if the rope approaches the face.
Fallback: Reduce the bend further
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lie on floor mat feet planted, rope on low cable behind, arms vertical, bend elbows slightly keeping hands high over forehead then straighten.'),
  ('named/poplar/reach-v1.png','c3e78140f7a758fe53d4ada327e13cdfb6f2a9ad38d4da0bceee8cdbe7d8cf81',2172,724,'cable standing one arm triceps extension','0231','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 099f8ffd-c61a-42fa-ad39-974fb1242644

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Einarmiges Trizepsstrecken am Kabel schräg nach vorn
Summary: Den Unterarm bei angehobenem Ellenbogen nach vorne strecken
Purpose: Den Unterarm bei angehobenem Ellenbogen nach vorne strecken
Setup: Mit dem Rücken zur erhöhten Rolle im Schrittstand einen Einzelgriff seitlich über der Schulter übernehmen.
Starting position: Mit dem Rücken zur erhöhten Rolle im Schrittstand einen Einzelgriff seitlich über der Schulter übernehmen.
Ordered execution: 1. Mit dem Rücken zur erhöhten Rolle im Schrittstand einen Einzelgriff seitlich über der Schulter übernehmen.
2. Den Unterarm schräg nach vorne strecken und den Oberarm in seiner angehobenen Position halten.
3. Den Ellenbogen langsam beugen und den Griff vor dem Wechsel gesichert abgeben.
Finish and reset: Den Ellenbogen langsam beugen und den Griff vor dem Wechsel gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die freie Hand bleibt an der Hüfte; Nur unter direkter Aufsicht mit sicherer Griffübergabe und freiem Kopfbereich üben und bei Ausweichen stoppen
Quality criteria: Die freie Hand bleibt an der Hüfte. Nur unter direkter Aufsicht mit sicherer Griffübergabe und freiem Kopfbereich üben und bei Ausweichen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die freie Hand bleibt an der Hüfte. Den Arm weniger hoch ansetzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit sicherer Griffübergabe und freiem Kopfbereich üben und bei Ausweichen stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit sicherer Griffübergabe und freiem Kopfbereich üben und bei Ausweichen stoppen.
Fallback: Den Arm weniger hoch ansetzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm forward angled cable triceps extension
Summary: Straighten the forearm forward with the elbow raised
Purpose: Straighten the forearm forward with the elbow raised
Setup: Stand staggered facing away from a raised pulley receiving one handle just above and outside the shoulder.
Starting position: Stand staggered facing away from a raised pulley receiving one handle just above and outside the shoulder.
Ordered execution: 1. Stand staggered facing away from a raised pulley receiving one handle just above and outside the shoulder.
2. Extend the forearm diagonally forward keeping the upper arm in its raised position.
3. Bend the elbow slowly and hand off the grip securely before switching sides.
Finish and reset: Bend the elbow slowly and hand off the grip securely before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the free hand on the hip; Use direct supervision with safe handoff and head clearance and stop for compensatory movement
Quality criteria: Keep the free hand on the hip. Use direct supervision with safe handoff and head clearance and stop for compensatory movement.
Common mistakes and corrections: Control is lost. → Keep the free hand on the hip. Start with the arm lower.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with safe handoff and head clearance and stop for compensatory movement.
Prerequisites: Understand the stop signal. Use direct supervision with safe handoff and head clearance and stop for compensatory movement.
Fallback: Start with the arm lower
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Left hand rests on hip, right arm holds high cable grip beside shoulder, extends diagonally forward and returns.'),
  ('named/poplar/up-v1.png','6f91c6b83d3c34255be5f6512efbefc96d370a1a961883627812bc276116b0b3',1920,819,'cable standing reverse grip one arm overhead tricep extension','1727','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0ad101af-0b61-4369-824f-b1710d534d5d

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Einarmiges Überkopfstrecken am Kabel im Untergriff
Summary: Den Ellenbogen mit hoch gehaltenem Oberarm strecken
Purpose: Den Ellenbogen mit hoch gehaltenem Oberarm strecken
Setup: Im Schrittstand mit dem Rücken zur Rolle den drehbaren Einzelgriff im Untergriff seitlich über Kopf übernehmen.
Starting position: Im Schrittstand mit dem Rücken zur Rolle den drehbaren Einzelgriff im Untergriff seitlich über Kopf übernehmen.
Ordered execution: 1. Im Schrittstand mit dem Rücken zur Rolle den drehbaren Einzelgriff im Untergriff seitlich über Kopf übernehmen.
2. Die Hand bei festem Oberarm senkrecht anheben und den Ellenbogen fast strecken.
3. Die Hand kontrolliert oberhalb der Schulter absenken und den Griff gesichert abgeben bevor die Seite wechselt.
Finish and reset: Die Hand kontrolliert oberhalb der Schulter absenken und den Griff gesichert abgeben bevor die Seite wechselt.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Griff bleibt seitlich frei vom Kopf; Nur mit direkter Fachsicherung nach freier Überkopfprobe üben und bei Griffunsicherheit stoppen
Quality criteria: Der Griff bleibt seitlich frei vom Kopf. Nur mit direkter Fachsicherung nach freier Überkopfprobe üben und bei Griffunsicherheit stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Griff bleibt seitlich frei vom Kopf. Mit neutralem Griff beginnen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit direkter Fachsicherung nach freier Überkopfprobe üben und bei Griffunsicherheit stoppen.
Prerequisites: Stoppsignal verstehen. Nur mit direkter Fachsicherung nach freier Überkopfprobe üben und bei Griffunsicherheit stoppen.
Fallback: Mit neutralem Griff beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm underhand overhead cable extension
Summary: Straighten the elbow with the upper arm high
Purpose: Straighten the elbow with the upper arm high
Setup: Stand staggered facing away from the pulley receiving a swiveling grip underhand above and beside the head.
Starting position: Stand staggered facing away from the pulley receiving a swiveling grip underhand above and beside the head.
Ordered execution: 1. Stand staggered facing away from the pulley receiving a swiveling grip underhand above and beside the head.
2. Raise the hand vertically with a steady upper arm until the elbow is nearly straight.
3. Lower under control above the shoulder and hand off the grip securely before changing sides.
Finish and reset: Lower under control above the shoulder and hand off the grip securely before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the grip beside and clear of the head; Require direct expert spotting after a free overhead rehearsal and stop for an insecure grip
Quality criteria: Keep the grip beside and clear of the head. Require direct expert spotting after a free overhead rehearsal and stop for an insecure grip.
Common mistakes and corrections: Control is lost. → Keep the grip beside and clear of the head. Start with a neutral grip.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct expert spotting after a free overhead rehearsal and stop for an insecure grip.
Prerequisites: Understand the stop signal. Require direct expert spotting after a free overhead rehearsal and stop for an insecure grip.
Fallback: Start with a neutral grip
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Left hand stays on hip. Right hand with single cable handle just above shoulder, right elbow high, straighten arm vertically overhead, bend slightly.'),
  ('named/poplar/both-v1.png','ff77e3283377441f6d1b0ae861cccb77e3029cf5623fb0f96c985593e3dfd1d4',2172,724,'cable two arm tricep kickback','1728','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b5a8b367-c30c-4f92-961a-40943e55c325

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Core / Core, secondary: Hintere Schulter / Rear Deltoids

Movement patterns: Hüftbeuge / Hinge, Drücken / Push

German exercise reference
Name: Beidarmiger Kickback in Vorlage am Doppelkabel
Summary: Beide Arme gleichzeitig hinter der Hüfte strecken
Purpose: Beide Arme gleichzeitig hinter der Hüfte strecken
Setup: Mit gebeugten Knien vor zwei tiefen Kabeln vorbeugen und die Griffe mit eng angelegten Oberarmen unter den Ellenbogen halten.
Starting position: Mit gebeugten Knien vor zwei tiefen Kabeln vorbeugen und die Griffe mit eng angelegten Oberarmen unter den Ellenbogen halten.
Ordered execution: 1. Mit gebeugten Knien vor zwei tiefen Kabeln vorbeugen und die Griffe mit eng angelegten Oberarmen unter den Ellenbogen halten.
2. Beide Hände gleichzeitig hinter die Hüften führen und die Arme fast strecken.
3. Die Unterarme langsam bis unter die Ellenbogen zurückbringen und den Rücken lang lassen.
Finish and reset: Die Unterarme langsam bis unter die Ellenbogen zurückbringen und den Rücken lang lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben parallel zum Rumpf; Nur unter direkter Aufsicht nach stabilem einarmigem Kickback beginnen und bei Rückenschwung stoppen
Quality criteria: Die Oberarme bleiben parallel zum Rumpf. Nur unter direkter Aufsicht nach stabilem einarmigem Kickback beginnen und bei Rückenschwung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben parallel zum Rumpf. Eine Seite mit Handstütze üben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem einarmigem Kickback beginnen und bei Rückenschwung stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem einarmigem Kickback beginnen und bei Rückenschwung stoppen.
Fallback: Eine Seite mit Handstütze üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm bent-over twin-cable kickback
Summary: Extend both arms behind the hips together
Purpose: Extend both arms behind the hips together
Setup: Hinge with bent knees facing two low cables holding the handles below the elbows with upper arms tucked.
Starting position: Hinge with bent knees facing two low cables holding the handles below the elbows with upper arms tucked.
Ordered execution: 1. Hinge with bent knees facing two low cables holding the handles below the elbows with upper arms tucked.
2. Drive both hands behind the hips together until the arms are nearly straight.
3. Return the forearms slowly beneath the elbows keeping the back long.
Finish and reset: Return the forearms slowly beneath the elbows keeping the back long.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Hold upper arms parallel to the trunk; Require direct supervision after steady one-arm kickbacks and stop if the back swings
Quality criteria: Hold upper arms parallel to the trunk. Require direct supervision after steady one-arm kickbacks and stop if the back swings.
Common mistakes and corrections: Control is lost. → Hold upper arms parallel to the trunk. Practice one arm with hand support.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision after steady one-arm kickbacks and stop if the back swings.
Prerequisites: Understand the stop signal. Require direct supervision after steady one-arm kickbacks and stop if the back swings.
Fallback: Practice one arm with hand support
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing hinged forward facing two low cables. Elbows close at ribs, forearms pointing down then extend backward then down.'),
  ('named/poplar/vee-v1.png','c40f731041f6ae2e906f73a2888c90218c6283a117d7ab07477e32bc34660d28',2172,724,'flexible cable triceps pushdown (v-bar)','0241','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 096d6066-0495-46e4-a9ec-681e9abfb939

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: V-Griff für Kabelzug / Cable V handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsdruck mit V-Griff am hohen Kabel
Summary: Die Ellenbogen am angewinkelten Griff strecken
Purpose: Die Ellenbogen am angewinkelten Griff strecken
Setup: Aufrecht vor der hohen Rolle beide Schenkel des V-Griffs mit gebeugten Ellenbogen vor dem Bauch fassen.
Starting position: Aufrecht vor der hohen Rolle beide Schenkel des V-Griffs mit gebeugten Ellenbogen vor dem Bauch fassen.
Ordered execution: 1. Aufrecht vor der hohen Rolle beide Schenkel des V-Griffs mit gebeugten Ellenbogen vor dem Bauch fassen.
2. Den Griff mittig nach unten drücken und die Ellenbogen nahe an den Rippen lassen.
3. Die Unterarme gebremst bis zur Waagerechten steigen lassen und den Griff gesichert ablegen.
Finish and reset: Die Unterarme gebremst bis zur Waagerechten steigen lassen und den Griff gesichert ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke folgen der Griffneigung; Unter direkter Aufsicht mit passender Griffbreite üben und bei Ellenbogendruck stoppen
Quality criteria: Die Handgelenke folgen der Griffneigung. Unter direkter Aufsicht mit passender Griffbreite üben und bei Ellenbogendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke folgen der Griffneigung. Mit kürzerem Druckweg beginnen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit passender Griffbreite üben und bei Ellenbogendruck stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit passender Griffbreite üben und bei Ellenbogendruck stoppen.
Fallback: Mit kürzerem Druckweg beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: High cable V-handle triceps press
Summary: Straighten the elbows on an angled grip
Purpose: Straighten the elbows on an angled grip
Setup: Stand upright at a high pulley taking both sides of the V handle in front of the abdomen with elbows bent.
Starting position: Stand upright at a high pulley taking both sides of the V handle in front of the abdomen with elbows bent.
Ordered execution: 1. Stand upright at a high pulley taking both sides of the V handle in front of the abdomen with elbows bent.
2. Press the handle straight down the middle keeping the elbows near the ribs.
3. Let the forearms rise slowly to horizontal and park the grip securely.
Finish and reset: Let the forearms rise slowly to horizontal and park the grip securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Align wrists with the handle angle; Use direct supervision with suitable grip width and stop for elbow pressure
Quality criteria: Align wrists with the handle angle. Use direct supervision with suitable grip width and stop for elbow pressure.
Common mistakes and corrections: Control is lost. → Align wrists with the handle angle. Start with a shorter press.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with suitable grip width and stop for elbow pressure.
Prerequisites: Understand the stop signal. Use direct supervision with suitable grip width and stop for elbow pressure.
Fallback: Start with a shorter press
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing facing high cable with V-shaped handle, press from bent elbows down to thighs and return.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN import_proposals e ON e.original=m.import_name AND e.source_id=m.source_id
WHERE NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.storage_key=m.file_name);

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
INSERT INTO schema_migrations(version,name) VALUES (137,'gym_cable_arms');

COMMIT;
