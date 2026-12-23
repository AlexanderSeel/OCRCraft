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
  ('assisted chest dip (kneeling)','dbf80f137bad29ad74cf78dc88ca9ec9524639192ae0e4d04274743dd81816a8','0009','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('assisted parallel close grip pull-up','2d808a40698a715b1e1648226319dea4a7db76faee556ef4a44c9d742278cd79','0015','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('assisted pull-up inclined','0f396ab484c100da55d2177ff2aab19896a5130f67421c223a45a18b82ca02d6','5ipN0iE','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('assisted standing chin-up','485590066df18dc3d6577a184302a60b3e8062784ba357eb6054d85e3a7307ba','1431','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('assisted standing chin-up with focused','c499bb039586e95d3e4bc8ef75ea2c0760391528312dc9be061c6263c9989e97','LlSe9IK','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('assisted triceps dip (kneeling)','3170fc3fc608fab4b9527e73b0d3ce78e9f5641a4aa334c5ae10f7cbbb754f29','0019','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('assisted wide-grip chest dip (kneeling)','57533c033ec76d327b85e1d36bb7b4c30f03b3700e689a236121e217b4a01957','2364','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever alternate leg press','29ac7190b94153d693f486a7b5ecd80cf15c24148984ce99763fb2829a44cc94','2287','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever assisted chin-up','3700ab137cedb1ffd612e17f2a2255dd136158d638711a7ba3361a16c9ceebee','0572','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever assisted chin-up with twisted','93bd28a77ed8a5e0d9aa4233cece721871caab2cffa3b34ab8eb096f9aa7b74f','N3EirIW','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever back extension','cf9a29ed4a543a7d718e95f5314b9559c2e88c0792f38b49f518534dd0820548','0573','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever bicep curl','03414207c6c85edad2334d1d91f751e4f4b5f35678b70615b364de21da45143b','0575','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever deadlift','7bcb60d8f721545ff82490deed9f8c07159fbb9f24c844a60c3e2ee57d544e82','0578','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever decline chest press','311c99634eeef9ddcac0f44828e55f47f734897cbb65b7591c3e46b7caaa088f','0576','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever donkey calf raise','98c72334591e6d1a867be02658ea249dd559bb5d55eea69688eafae8af57ec7c','1253','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever front pulldown','d120eaa7c53911c8d8b177533e8dec70e526fd9d782a87d20390815132ef2fcc','0579','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever gripless shrug','d531628fd723fcc389e8618b21f2b996d3112cfa7aa8749aeafadd25015e192f','0580','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever gripper hands','b765654f86c26ed643a035e7195794e27ea0b3b34423e5582ebff69cc858c1d8','2288','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever hammer grip preacher curl','773aa399654fb6af415bba812d0cd1b9ec334df99817e6023d791131f7e0fe26','1615','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever high row','18b27e8a8fac8d26feacaca36cf91e4212e860b4b4acffda97fab75e9c1a08a1','0581','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever hip extension v. 2','dc3c7a1d7972577e3b072c08d44987f8bd2e0f16075929f7d3297ee3d50cec58','2286','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever horizontal one leg press','1407196476b13a26a4cadf3ec6100e9ef4c6d5039d49d2fab0c3cf4f53382eb5','2611','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever incline chest press v. 2','fc8ad242e7dfc1b507b4bd22ed34a4cde1d2b0cab6190a2524bfcba171f91e46','1479','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever kneeling leg curl','580c49cee5b979e776b6de6c6c132d8a7fcc95f1b74a09b92ee47cea731186c1','0582','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever kneeling twist','5540ea49e2b76490baacc6ccc370ebd819029b47d767e91459402be7dcc63c30','0583','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever lateral raise','2907c83f9c4dbd850c57fc19cebdd5bfc3afb35692dab29934960e7a3981402f','0584','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever leg extension','2653596eefda0f4ddee2793753619c9af2b39f1805972d15c17076aba71e6aee','0585','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever lying leg curl','0644f94eec44c3a03ec7114c54633fd79ad154d274783522923aaf5b477560dd','0586','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever lying two-one leg curl','2e937cbd24216a5c9e3d0f886ab5b7d50f7b1168216ff216ee6cbb6913064c2e','3195','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever military press','cff8d124cea3748433e636749996618f3b5cadd3620b8674a50abc220806b805','0587','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever military press with strength','e91402946e463c090f8f715e08503f7ea9f060890d3bb58a759759ea90c25ce6','V7rWsT5','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever narrow grip seated row','a8ae1d8958e92885f0ee254cb6506217cc6c8ba8c2ea104ab20bad8f50293238','0571','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever one arm lateral high row','53aebc74a65ecd92da4870a1d86484e13fab713a4ae5314434ce508037dde244','1356','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever one arm lateral wide pulldown','bcb259561a95da9cc565ee7388c7a69bb6b350d620fc2743cdc1c760ec492b64','1347','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever one arm shoulder press','7dddc646710a0db023d0e31a47144f01960eb771cd3a78290311ff29714f8723','0590','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever overhand triceps dip','2c563b84d2c33d15eb0c2b652a9dc55d76842bf814b1e1fb478519beb75f3903','0591','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever preacher curl v. 2','13746c6b29d8f831395df904611b5a82097f6a9d921fda879417891c016b2ff7','1614','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever pullover','70c8ff2db2453467a3f64b1874290a10044f1dd0b2cc4fe27cbe58c468bc78e6','2285','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever reverse grip lateral pulldown','29884266cb76189a348d949305fde38058b279384e11e87fe0d212cc2eefdcbe','2736','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever reverse grip preacher curl','6950e8b9df0cc192621696c97ba31c5078d2c9e8a8c65f602aff4af71fc7fd90','1616','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever reverse grip vertical row','014e3d79dd21b93db278363a710d8bf6f528fef349a6eb2e237d67e87b28ab1c','1348','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever reverse hyperextension','73b15b64591bbcfbb3ccf5c4a6e59c08c222bca07153e84c0072410903ccee27','0593','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever rotary calf','6db9d276695a50ab328a3422a105e1f2c1efba15823bdeb700e4c71d4447d6d3','2315','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever seated calf press','85cb8dd11a4ce04912e36ea8225330f41bc4b12856ea87ba8871c2dbfa5eb501','2335','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever seated calf raise','2a91699ee9f6cda899b093db1598c5081599d1be582968a6c83f57ff02d5602b','0594','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever seated crunch (chest pad)','88cfc6b9c9ff142b69852389f840aa898e2091aaf18db251d4272f80f029fc1f','0595','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever seated crunch v. 2','33c0c638ac673ad29955c19685ee89fc8daadc29233de90616c1266b584a1b98','3760','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever seated dip','e2908001ff58a658a0c7c652c2197713707540479d24383e908cfd52e9baf3a5','1451','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever seated fly','8569fee080122e3402841188462125a96a72f7f4af06deb6235a1658d14120b3','0596','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever seated good morning','0678f36b185a84adddd1ec52796cfd1866277fc33f2d9f4e91dd0efd8452bcf5','3759','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever seated hip abduction','623cd66ddd6780ab33955f6e033b6cb341b95af145523f1d996b2f9f4528ec0b','0597','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever seated hip adduction','df354c35c2d1a04fd9bf80d8be131581bd7637f0e19edbdd2bc7399af4f3d052','0598','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever seated leg curl','2fff89a9cade7676d1dbb2b0cd7c4f6188aeaa5af8861849a7790e4045c1cb56','0599','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever seated leg raise crunch','589433415ad5b8bf5fdf68a9fb450eaba820802f02655bd1663c6c6be388dabc','0600','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever seated reverse fly','5ad8014361b827b90c36c56ce71b25db148162553d060efb4a94e84f6f6e317d','0602','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever seated reverse fly (parallel grip)','a6c6eb7c56a4ffb20b6e4691cacaf299be14ede4a5107b6d9d5f6d2dff4b6026','0601','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever seated row','d3ebcc11ec90056b1ed165ac9b419a7289ab0cc970ce3bcc32d48679a9e46036','1350','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever seated squat calf raise on leg press machine','0457a7d82880c03629e52cb18c88946b6a176922dfb87ea57b476009ac0f5251','1385','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever shoulder press v. 2','c009b19558b61855cdadf51df19598d41263ee8cc324a0b92747a562e964f65f','0869','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever shrug','328d0f186d673909f59e4309c8ba5921c46bfb41fed02b4fad52f7dd67a5d699','0604','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever standing calf raise','8f224829f145c4423aba946436f89b2ec2729fb4ec44df89018af47dc11b4ac1','0605','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever t bar row','8ff0b7e3382127119888fa388a46988a901037e03102ab88c34966d4efffaf92','0606','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever t-bar reverse grip row','416405680487564aecc29323faf29fead55b6fbc63141ed7a243966ae0181ae7','1349','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever triceps extension','98a91a212a4efa72ad3017c6ca5ecc10f13980d2f022c2f9714e8b5542fcd17f','0607','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('lever unilateral row','008d77cca3a41e990fe5181d53cc12173e01adbb8199bdbcdeaf98612c6c119b','1313','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('light lever standing chest press','c4dc3ab3f1bb2e00e4ef8b4c778ba052398103135750a7b3622044c3d3b8b4c6','3758','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('machine inner chest press','11496c95539fe0949b1c1da29bdbbf8a8d3de355eaacc15083608d608ad8d463','1301','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('precision style lever bent-over row with v-bar','fa67cd2127e8012a7ac908cd078cece240486502c3eb8ce9cdb92525832672ac','3200','external-leverage-machine',NULL,'catalog','resistance-band','low'),
  ('squared reverse grip machine lat pulldown','e7275ed9eb425956daba2ed63a155956d6ef5580ff92f3bac05c7e895a072b91','0673','external-leverage-machine',NULL,'catalog','resistance-band','low')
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
  ('assisted standing chin-up','assisted standing chin-up with focused','Gleicher Obergriff auf der mitfahrenden Standfläche. Der Fokuszusatz enthält keinen eigenen Technikschritt.'),
  ('assisted standing chin-up','lever assisted chin-up','Beide Anleitungen beschreiben einen beidarmigen Klimmzug im Obergriff mit Unterstützung an den Füßen.'),
  ('assisted standing chin-up','lever assisted chin-up with twisted','Der Text nennt eine Drehung nur als Zusatz und verlangt durchgehend eine gerade Ausrichtung auf der Standhilfe.'),
  ('lever military press','lever military press with strength','Gleicher Druckweg und gleicher Obergriff. Allein der Kraftzusatz ändert die Bewegung nicht.'),
  ('lever front pulldown','lever reverse grip lateral pulldown','Trotz abweichendem Originaltitel verlangen beide Anleitungen Obergriff und Zug vor die Brust.'),
  ('lever preacher curl v. 2','lever reverse grip preacher curl','Gleicher Curl mit fixierten Oberarmen und Handflächen nach oben. Der zweite Titel weicht vom beschriebenen Griff ab.'),
  ('lever seated leg curl','lever lying two-one leg curl','Die Quelle nennt Bauchlage und einen Seitenwechsel im Titel. Beide Anleitungen beschreiben durchgehend beidbeiniges Beugen im Sitz.'),
  ('lever seated calf raise','lever seated calf press','Beide beschreiben Fersenheben im Sitz mit gebeugten Knien gegen einen Hebel. Die Polsterführung der Druckvariante wurde korrigiert.'),
  ('lever t bar row','lever t-bar reverse grip row','Der angekündigte Untergriff steht im Widerspruch zu den beiden nahezu gleichen Anleitungen mit Obergriff und Brustpolster.'),
  ('lever seated dip','lever overhand triceps dip','Die Quellen beschreiben denselben beidarmigen Dip am Hebel im Obergriff. Das Körpergewicht bleibt im Sitz, die Griffe bewegen sich.')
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
  ('chestdip','0009','assisted chest dip (kneeling)','dbf80f137bad29ad74cf78dc88ca9ec9524639192ae0e4d04274743dd81816a8',18,'main','strength','strength','strength','push,brace','chest,triceps,shoulders','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('dip','0019','assisted triceps dip (kneeling)','3170fc3fc608fab4b9527e73b0d3ce78e9f5641a4aa334c5ae10f7cbbb754f29',18,'main','strength','strength','strength','push,brace','triceps,chest,shoulders','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('broad','2364','assisted wide-grip chest dip (kneeling)','57533c033ec76d327b85e1d36bb7b4c30f03b3700e689a236121e217b4a01957',18,'main','strength','strength','strength','push,brace','chest,shoulders,triceps','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('neutral','0015','assisted parallel close grip pull-up','2d808a40698a715b1e1648226319dea4a7db76faee556ef4a44c9d742278cd79',16,'main','strength','grip-rig','grip,strength','pull,hang','lats,biceps,forearms-grip,upper-back','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('lean','5ipN0iE','assisted pull-up inclined','0f396ab484c100da55d2177ff2aab19896a5130f67421c223a45a18b82ca02d6',18,'main','strength','grip-rig','grip,strength','pull,hang','lats,upper-back,biceps,core,forearms-grip','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('stand','1431','assisted standing chin-up','485590066df18dc3d6577a184302a60b3e8062784ba357eb6054d85e3a7307ba',16,'main','strength','grip-rig','grip,strength','pull,hang','lats,biceps,upper-back,forearms-grip','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('alternate','2287','lever alternate leg press','29ac7190b94153d693f486a7b5ecd80cf15c24148984ce99763fb2829a44cc94',18,'main','strength','strength','strength','push,squat','quadriceps,glutes,hamstrings','alternating','sagittal',1,'external-leverage-machine','low','high','low'),
  ('press','0578','lever deadlift','7bcb60d8f721545ff82490deed9f8c07159fbb9f24c844a60c3e2ee57d544e82',16,'main','strength','strength','strength','push,squat','glutes,quadriceps,hamstrings','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('single','2611','lever horizontal one leg press','1407196476b13a26a4cadf3ec6100e9ef4c6d5039d49d2fab0c3cf4f53382eb5',18,'main','strength','strength','strength','push,squat','quadriceps,glutes,hamstrings','unilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('kneel','0582','lever kneeling leg curl','580c49cee5b979e776b6de6c6c132d8a7fcc95f1b74a09b92ee47cea731186c1',18,'main','strength','strength','strength','pull','hamstrings,calves','unilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('extend','0585','lever leg extension','2653596eefda0f4ddee2793753619c9af2b39f1805972d15c17076aba71e6aee',16,'main','strength','strength','strength','push','quadriceps','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('prone','0586','lever lying leg curl','0644f94eec44c3a03ec7114c54633fd79ad154d274783522923aaf5b477560dd',16,'main','strength','strength','strength','pull','hamstrings,calves','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('curl','0599','lever seated leg curl','2fff89a9cade7676d1dbb2b0cd7c4f6188aeaa5af8861849a7790e4045c1cb56',16,'main','strength','strength','strength','pull','hamstrings,calves','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('out','0597','lever seated hip abduction','623cd66ddd6780ab33955f6e033b6cb341b95af145523f1d996b2f9f4528ec0b',16,'main','strength','strength','strength','push','glutes,hips','bilateral','frontal',1,'external-leverage-machine','low','medium','low'),
  ('in','0598','lever seated hip adduction','df354c35c2d1a04fd9bf80d8be131581bd7637f0e19edbdd2bc7399af4f3d052',16,'main','strength','strength','strength','pull','adductors,hips','bilateral','frontal',1,'external-leverage-machine','low','medium','low'),
  ('kick','2286','lever hip extension v. 2','dc3c7a1d7972577e3b072c08d44987f8bd2e0f16075929f7d3297ee3d50cec58',18,'main','strength','strength','strength','hinge,push','glutes,hamstrings,core','unilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('reverse','0593','lever reverse hyperextension','73b15b64591bbcfbb3ccf5c4a6e59c08c222bca07153e84c0072410903ccee27',18,'main','strength','strength','strength','hinge,brace','glutes,hamstrings,lower-back','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('back','0573','lever back extension','cf9a29ed4a543a7d718e95f5314b9559c2e88c0792f38b49f518534dd0820548',18,'main','strength','core','strength_endurance,strength','hinge,brace','lower-back,glutes,core','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('hinge','3759','lever seated good morning','0678f36b185a84adddd1ec52796cfd1866277fc33f2d9f4e91dd0efd8452bcf5',18,'main','strength','strength','strength','hinge','glutes,lower-back,hamstrings','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('turn','0583','lever kneeling twist','5540ea49e2b76490baacc6ccc370ebd819029b47d767e91459402be7dcc63c30',18,'main','strength','core','strength_endurance,strength','rotate,brace','obliques,core','alternating','transverse',1,'external-leverage-machine','low','high','low'),
  ('pad','0595','lever seated crunch (chest pad)','88cfc6b9c9ff142b69852389f840aa898e2091aaf18db251d4272f80f029fc1f',18,'main','strength','core','strength_endurance,strength','brace','abs,obliques','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('crunch','3760','lever seated crunch v. 2','33c0c638ac673ad29955c19685ee89fc8daadc29233de90616c1266b584a1b98',18,'main','strength','core','strength_endurance,strength','brace','abs,obliques','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('double','0600','lever seated leg raise crunch','589433415ad5b8bf5fdf68a9fb450eaba820802f02655bd1663c6c6be388dabc',18,'main','strength','core','strength_endurance,strength','brace,pull','abs,hip-flexors,obliques','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('leaning','1253','lever donkey calf raise','98c72334591e6d1a867be02658ea249dd559bb5d55eea69688eafae8af57ec7c',18,'main','strength','strength','strength','push','calves,ankles-feet','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('rotary','2315','lever rotary calf','6db9d276695a50ab328a3422a105e1f2c1efba15823bdeb700e4c71d4447d6d3',16,'main','strength','strength','strength','push','calves,ankles-feet','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('seat','0594','lever seated calf raise','2a91699ee9f6cda899b093db1598c5081599d1be582968a6c83f57ff02d5602b',16,'main','strength','strength','strength','push','calves,ankles-feet','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('calf','1385','lever seated squat calf raise on leg press machine','0457a7d82880c03629e52cb18c88946b6a176922dfb87ea57b476009ac0f5251',18,'main','strength','strength','strength','push','calves,ankles-feet','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('rise','0605','lever standing calf raise','8f224829f145c4423aba946436f89b2ec2729fb4ec44df89018af47dc11b4ac1',18,'main','strength','strength','strength','push','calves,ankles-feet','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('biceps','0575','lever bicep curl','03414207c6c85edad2334d1d91f751e4f4b5f35678b70615b364de21da45143b',16,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('hammer','1615','lever hammer grip preacher curl','773aa399654fb6af415bba812d0cd1b9ec334df99817e6023d791131f7e0fe26',16,'main','strength','strength','strength','pull','forearms-grip,biceps,upper-arms','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('preacher','1614','lever preacher curl v. 2','13746c6b29d8f831395df904611b5a82097f6a9d921fda879417891c016b2ff7',16,'main','strength','strength','strength','pull','biceps,forearms-grip','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('grip','2288','lever gripper hands','b765654f86c26ed643a035e7195794e27ea0b3b34423e5582ebff69cc858c1d8',16,'main','strength','grip-rig','grip,strength','brace','forearms-grip','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('pushdown','1451','lever seated dip','e2908001ff58a658a0c7c652c2197713707540479d24383e908cfd52e9baf3a5',18,'main','strength','strength','strength','push','triceps,chest,shoulders','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('elbows','0607','lever triceps extension','98a91a212a4efa72ad3017c6ca5ecc10f13980d2f022c2f9714e8b5542fcd17f',16,'main','strength','strength','strength','push','triceps','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('decline','0576','lever decline chest press','311c99634eeef9ddcac0f44828e55f47f734897cbb65b7591c3e46b7caaa088f',18,'main','strength','strength','strength','push','chest,triceps,shoulders','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('incline','1479','lever incline chest press v. 2','fc8ad242e7dfc1b507b4bd22ed34a4cde1d2b0cab6190a2524bfcba171f91e46',18,'main','strength','strength','strength','push','chest,shoulders,triceps','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('standing','3758','light lever standing chest press','c4dc3ab3f1bb2e00e4ef8b4c778ba052398103135750a7b3622044c3d3b8b4c6',18,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('chest','1301','machine inner chest press','11496c95539fe0949b1c1da29bdbbf8a8d3de355eaacc15083608d608ad8d463',16,'main','strength','strength','strength','push','chest,shoulders,triceps','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('fly','0596','lever seated fly','8569fee080122e3402841188462125a96a72f7f4af06deb6235a1658d14120b3',16,'main','strength','strength','strength','push','chest,shoulders','bilateral','transverse',1,'external-leverage-machine','low','medium','low'),
  ('side','0584','lever lateral raise','2907c83f9c4dbd850c57fc19cebdd5bfc3afb35692dab29934960e7a3981402f',16,'main','strength','strength','strength','push','shoulders,traps','bilateral','frontal',1,'external-leverage-machine','low','medium','low'),
  ('overhead','0587','lever military press','cff8d124cea3748433e636749996618f3b5cadd3620b8674a50abc220806b805',18,'main','strength','strength','strength','push','shoulders,triceps,traps','bilateral','frontal',1,'external-leverage-machine','low','high','low'),
  ('one','0590','lever one arm shoulder press','7dddc646710a0db023d0e31a47144f01960eb771cd3a78290311ff29714f8723',18,'main','strength','strength','strength','push,brace','shoulders,triceps,core','unilateral','frontal',1,'external-leverage-machine','low','high','low'),
  ('diagonal','0869','lever shoulder press v. 2','c009b19558b61855cdadf51df19598d41263ee8cc324a0b92747a562e964f65f',18,'main','strength','strength','strength','push','shoulders,chest,triceps','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('shrug','0580','lever gripless shrug','d531628fd723fcc389e8618b21f2b996d3112cfa7aa8749aeafadd25015e192f',16,'main','strength','strength','strength','pull','traps,upper-back,forearms-grip','bilateral','frontal',1,'external-leverage-machine','low','medium','low'),
  ('front','0604','lever shrug','328d0f186d673909f59e4309c8ba5921c46bfb41fed02b4fad52f7dd67a5d699',16,'main','strength','strength','strength','pull','traps,upper-back,forearms-grip','bilateral','frontal',1,'external-leverage-machine','low','medium','low'),
  ('open','0602','lever seated reverse fly','5ad8014361b827b90c36c56ce71b25db148162553d060efb4a94e84f6f6e317d',16,'main','strength','strength','strength','pull','rear-delts,upper-back,traps','bilateral','transverse',1,'external-leverage-machine','low','medium','low'),
  ('parallel','0601','lever seated reverse fly (parallel grip)','a6c6eb7c56a4ffb20b6e4691cacaf299be14ede4a5107b6d9d5f6d2dff4b6026',16,'main','strength','strength','strength','pull','rear-delts,upper-back,traps','bilateral','transverse',1,'external-leverage-machine','low','medium','low'),
  ('lat','0579','lever front pulldown','d120eaa7c53911c8d8b177533e8dec70e526fd9d782a87d20390815132ef2fcc',16,'main','strength','strength','strength','pull','lats,biceps,upper-back','bilateral','frontal',1,'external-leverage-machine','low','medium','low'),
  ('across','1347','lever one arm lateral wide pulldown','bcb259561a95da9cc565ee7388c7a69bb6b350d620fc2743cdc1c760ec492b64',18,'main','strength','strength','strength','pull,brace','lats,biceps,core','unilateral','multiplanar',1,'external-leverage-machine','low','high','low'),
  ('under','0673','squared reverse grip machine lat pulldown','e7275ed9eb425956daba2ed63a155956d6ef5580ff92f3bac05c7e895a072b91',16,'main','strength','strength','strength','pull','lats,biceps,upper-back','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('pullover','2285','lever pullover','70c8ff2db2453467a3f64b1874290a10044f1dd0b2cc4fe27cbe58c468bc78e6',18,'main','strength','strength','strength','pull','lats,chest,triceps,core','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('high','0581','lever high row','18b27e8a8fac8d26feacaca36cf91e4212e860b4b4acffda97fab75e9c1a08a1',16,'main','strength','strength','strength','pull','upper-back,rear-delts,lats,biceps','bilateral','transverse',1,'external-leverage-machine','low','medium','low'),
  ('close','0571','lever narrow grip seated row','a8ae1d8958e92885f0ee254cb6506217cc6c8ba8c2ea104ab20bad8f50293238',16,'main','strength','strength','strength','pull','lats,biceps,upper-back','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('lateral','1356','lever one arm lateral high row','53aebc74a65ecd92da4870a1d86484e13fab713a4ae5314434ce508037dde244',18,'main','strength','strength','strength','pull','lats,upper-back,biceps','unilateral','multiplanar',1,'external-leverage-machine','low','high','low'),
  ('low','1348','lever reverse grip vertical row','014e3d79dd21b93db278363a710d8bf6f528fef349a6eb2e237d67e87b28ab1c',16,'main','strength','strength','strength','pull','lats,biceps,upper-back','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('row','1350','lever seated row','d3ebcc11ec90056b1ed165ac9b419a7289ab0cc970ce3bcc32d48679a9e46036',16,'main','strength','strength','strength','pull','upper-back,lats,biceps,rear-delts','bilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('tbar','0606','lever t bar row','8ff0b7e3382127119888fa388a46988a901037e03102ab88c34966d4efffaf92',18,'main','strength','strength','strength','pull','upper-back,lats,rear-delts,biceps','bilateral','sagittal',1,'external-leverage-machine','low','high','low'),
  ('arm','1313','lever unilateral row','008d77cca3a41e990fe5181d53cc12173e01adbb8199bdbcdeaf98612c6c119b',16,'main','strength','strength','strength','pull,brace','lats,upper-back,biceps,core','unilateral','sagittal',1,'external-leverage-machine','low','medium','low'),
  ('vee','3200','precision style lever bent-over row with v-bar','fa67cd2127e8012a7ac908cd078cece240486502c3eb8ce9cdb92525832672ac',18,'main','strength','strength','strength','pull,hinge','lats,upper-back,biceps,lower-back,core','bilateral','sagittal',1,'external-leverage-machine','low','high','low')
) p(code,source_id,original,digest,age,phase,kind,category,goals,patterns,regions,laterality,plane,capacity,material,impact,risk,original_risk)
JOIN selected_imports e ON p.original=e.original AND p.digest=e.digest AND p.source_id=e.source_id
WHERE NOT EXISTS (SELECT 1 FROM unnest(string_split(p.material,',')) k(key)
    WHERE k.key<>'' AND NOT EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key=k.key AND NOT eq.archived))
QUALIFY count(*) OVER (PARTITION BY p.code)=1;

CREATE TEMP TABLE import_coaching AS
SELECT p.*,t.* EXCLUDE(code),
  IF(age>=18,IF(locale='de','Nur für Erwachsene. ','Adults only. '),'')||
  IF(locale='de','Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. ',
    'Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. ')||cue2||'.' AS safety,
  IF(risk='high',IF(locale='de','Nur Einzelversuche mit voller Erholung und direkter Aufsicht.','Single attempts with full recovery and direct supervision only.'),
    IF(locale='de','Kurze Versuche im eigenen Tempo. Vor dem Wechsel vollständig erholen.',
    'Use short attempts at your own pace. Recover fully before rotating.')) AS rest
FROM import_proposals p JOIN (VALUES
  ('chestdip','de','Brustdip mit Kniehilfe am Gerät','Die Brust mit leichter Vorneigung belasten','Nach gesichertem Aufstieg beide Knie auf das unterstützende Polster setzen und die Griffe neben dem Körper fassen.','Den Oberkörper leicht vornehmen und beide Ellenbogen nur ein Stück beugen.','Die Griffe wegdrücken und mit dem Polster ruhig nach oben kommen.','Den Schultergürtel stabil halten','Nur unter direkter Aufsicht mit geübtem Abstieg beginnen und bei Druck vorne an der Schulter stoppen','Mehr Hubhilfe wählen lassen','Die Abwärtsphase verlangsamen'),
  ('chestdip','en','Chest dip on a kneeling assist machine','Load the chest with a slight forward lean','Mount safely and place both knees on the assist pad with hands on the handles beside the body.','Lean forward a little and bend both elbows through a short range.','Press the handles away and rise smoothly with the pad.','Keep the shoulder girdle stable','Require direct supervision and a rehearsed dismount and stop for pressure at the front of the shoulder','Have assistance increased','Slow the descent'),
  ('dip','de','Aufrechter Trizepsdip mit Kniehilfe','Die Arme bei aufrechtem Rumpf strecken','Beide Griffe eng am Rumpf fassen und nach gesichertem Einstieg auf dem Entlastungspolster knien.','Mit aufrechtem Brustkorb die Ellenbogen dicht am Körper nach hinten beugen.','Mit beiden Händen gleichmäßig drücken und bis vor die volle Streckung hochkommen.','Die Knie bleiben mittig auf der Hilfe','Nur unter direkter Aufsicht mit kontrolliertem Polsterweg üben und bei Schulterhochzug abbrechen','Nur wenige Zentimeter absenken','Das Hochdrücken kurz unterbrechen'),
  ('dip','en','Upright triceps dip with knee assistance','Extend the arms with the torso upright','Take the handles close to the torso and kneel on the assist pad after a supported entry.','Keep the chest upright and bend the elbows back close to the body.','Press evenly with both hands and rise to just short of full extension.','Keep the knees centered on the pad','Use direct supervision and controlled pad travel and stop if the shoulders shrug','Lower only a few centimeters','Pause briefly on the way up'),
  ('broad','de','Brustdip an den äußeren Griffen mit Kniehilfe','Brustspannung mit etwas mehr Griffweite halten','Auf dem unterstützten Kniepolster stabilisieren und die äußeren Griffe knapp außerhalb der Schulterbreite umfassen.','In geringer Vorneigung nur so weit absenken wie die Unterarme annähernd senkrecht bleiben.','Mit beiden Händen gegen die Griffe drücken und langsam zur Ausgangshöhe zurückkehren.','Die Ellenbogen bleiben leicht nach hinten gerichtet','Nur unter direkter Aufsicht bei passender Griffweite üben und bei Ziehen im Schultergelenk abbrechen','Engere Griffposition nutzen','Den kurzen Weg langsamer ausführen'),
  ('broad','en','Outer-handle chest dip with knee assistance','Maintain chest tension with slightly wider hands','Steady both knees on the assist pad and grip the outer handles just beyond shoulder width.','Lean slightly forward and descend only while the forearms stay nearly vertical.','Press against both handles and return slowly to starting height.','Point the elbows slightly back','Require direct supervision and a fitting handle width and stop for pulling at the shoulder joint','Use the narrower grip','Slow down the short movement'),
  ('neutral','de','Unterstützter Klimmzug an engen Parallelgriffen','Mit parallelen Händen aus den Rücken- und Armmuskeln ziehen','Die engen Parallelgriffe mit einander zugewandten Handflächen fassen und auf dem mitfahrenden Polster knien.','Mit ruhigen Beinen die Ellenbogen nach unten führen und den Brustkorb anheben.','Die Arme langsam wieder verlängern und die Schultern dabei aktiv führen.','Den Kopf zwischen den Armen ausrichten','Nur unter direkter Aufsicht mit sicherem Ein- und Ausstieg üben und bei Griffverlust sofort sichern lassen','Die Unterstützung erhöhen lassen','Oben kurz ruhig bleiben'),
  ('neutral','en','Assisted close neutral-grip pull-up','Pull with the back and arms using parallel hands','Hold the close parallel handles with palms facing one another and kneel on the moving support pad.','Keep the legs still and draw both elbows down to lift the chest.','Slowly lengthen the arms again with the shoulders actively controlled.','Keep the head centered between the arms','Practice under direct supervision with safe entry and exit and get immediate assistance if the grip slips','Have the assistance increased','Stay still briefly at the top'),
  ('lean','de','Unterstützter Klimmzug in leichter Rücklage','Den oberen Rücken bei gleichbleibender Rumpfneigung einsetzen','Am dafür ausgelegten Gerät mit unterstützten Knien im Obergriff fassen und den geraden Oberkörper etwas zurücknehmen.','Die Ellenbogen in Richtung Rippen ziehen und das Brustbein zu den Griffen anheben.','Mit unveränderter Neigung langsam bis zu langen Armen ablassen.','Den Bauch anspannen und die Beine ruhig halten','Nur unter direkter Aufsicht bei freier Zugbahn üben und bei Pendeln anhalten','Aufrecht mit mehr Hilfe ziehen','Auf halbem Weg kurz stabilisieren'),
  ('lean','en','Assisted pull-up with a slight backward lean','Use the upper back at a constant torso angle','On a compatible machine take an overhand grip with knees supported and lean the straight torso back slightly.','Draw the elbows toward the ribs and lift the breastbone toward the handles.','Keep the same angle and lower slowly to long arms.','Brace the abdomen and keep the legs still','Use direct supervision with a clear path and stop if swinging starts','Pull upright with more help','Steady briefly halfway up'),
  ('stand','de','Klimmzug im Obergriff mit beweglicher Standhilfe','Aus dem unterstützten Stand gleichmäßig hochziehen','An der gesicherten Einstiegshilfe die oberen Griffe im Obergriff fassen und beide Füße auf die mitfahrende Plattform setzen.','Den Körper aufrecht mit nach unten ziehenden Ellenbogen anheben und beide Füße ruhig lassen.','Mit der Plattform kontrolliert sinken und Spannung in den Schultern halten.','Nicht mit den Beinen abspringen','Nur unter direkter Aufsicht nach geübter Plattformübernahme beginnen und bei Kippen abbrechen','Die Hubhilfe verstärken lassen','Das Absenken verlängern'),
  ('stand','en','Overhand pull-up with a moving foot platform','Pull up evenly from a supported stand','From the secured entry step take the high handles with palms forward and place both feet on the moving platform.','Lift the upright body by drawing the elbows down with both feet still.','Descend under control with the platform and maintain shoulder tension.','Avoid jumping with the legs','Require direct supervision and practice taking control of the platform first and stop if it tilts','Have more assistance set','Lengthen the descent'),
  ('alternate','de','Wechseldruck an der geteilten Beinpresse','Beide Beine einzeln im Wechsel strecken','Den Rücken anlehnen und beide Füße auf die unabhängig gelagerten Druckplatten setzen.','Eine Platte mit dem ganzen Fuß wegdrücken und das Knie weich lassen.','Die Platte langsam zurückführen und erst bei ruhigem Becken die Seite wechseln.','Das wartende Bein bleibt auf seiner Platte','Nur unter direkter Aufsicht an getrennten Hebeln üben und bei Beckenverdrehung abbrechen','Mit beiden Beinen zugleich drücken','Die Rückkehr eines Beins verlangsamen'),
  ('alternate','en','Alternating split-platform leg press','Extend each leg in turn','Support the back and place both feet on the independently moving pressure plates.','Press one plate away through the whole foot keeping the knee soft.','Bring the plate back slowly and change sides only with a steady pelvis.','Rest the waiting leg on its own plate','Require direct supervision with independent levers and stop if the pelvis twists','Press with both legs together','Slow the return of one leg'),
  ('press','de','Beidbeinige Hüftstreckung an der Hebelbeinpresse','Mit stabilem Becken aus Hüfte und Knien drücken','Mit angelehntem Rücken und aufliegendem Becken beide Füße hüftbreit auf die Platte der Hebelpresse stellen.','Durch die ganzen Füße drücken und Hüfte sowie Knie gemeinsam öffnen.','Kurz vor voller Streckung umkehren und die Platte ohne Beckenrollen heranlassen.','Die Fersen bleiben in Kontakt','Unter direkter Aufsicht mit passender Sitztiefe arbeiten und bei abhebendem Rücken stoppen','Den Startwinkel der Knie vergrößern','Die Platte langsamer heranführen'),
  ('press','en','Two-leg hip extension on a lever leg press','Press through the hips and knees with the pelvis steady','Support the back and pelvis and set both feet hip-width apart on the lever press platform.','Press through both whole feet to open the hips and knees together.','Reverse just before full extension and allow the plate back without rolling the pelvis.','Maintain heel contact','Work under direct supervision with a fitted seat depth and stop if the back lifts away','Start with less knee bend','Bring the plate back more slowly'),
  ('single','de','Einbeinige horizontale Hebelbeinpresse','Ein Bein bei ruhiger Hüfte horizontal wegdrücken','Am für Einzeldruck zugelassenen Gerät einen Fuß mittig vor der Hüfte platzieren und den anderen sicher abstellen.','Mit angelegtem Becken die Fußplatte waagerecht vom Körper wegdrücken und das Knie leicht gebeugt lassen.','Langsam zum Ausgangswinkel zurückkehren und die Last vor dem Seitenwechsel absetzen.','Die Kniescheibe zeigt in Richtung Fußspitze','Nur unter direkter Aufsicht nach stabilem beidbeinigem Druck beginnen und bei einseitigem Kippen abbrechen','Beide Füße auf die Platte setzen','Den Rückweg kurz anhalten'),
  ('single','en','Single-leg horizontal lever press','Press horizontally with one leg while keeping the hips still','On a machine rated for single-leg work place one foot in line with its hip and rest the other securely.','Keep the pelvis supported and press the platform horizontally away leaving the knee slightly bent.','Return slowly to the starting angle and settle the load before switching sides.','Track the kneecap toward the toes','Require direct supervision after steady two-leg presses and stop if one hip tips','Place both feet on the plate','Pause briefly on the return'),
  ('kneel','de','Einseitiges Beinbeugen am Kniegerät','Die Ferse bei gestütztem Oberkörper anheben','Ein Knie auflegen und am freien Bein die Rolle oberhalb der Ferse mit passender Knieachse einstellen lassen.','Die Unterarme aufstützen und die freie Ferse durch Beugen des Knies Richtung Gesäß führen.','Die Rolle langsam nach unten begleiten und vor dem Wechsel ganz ablegen.','Die Hüften bleiben auf gleicher Höhe','Nur unter direkter Aufsicht mit sicherer Knieauflage üben und bei Druck im Knie stoppen','Die Ferse weniger weit anheben','Die gebeugte Stellung kurz halten'),
  ('kneel','en','Single-leg kneeling machine curl','Raise one heel with the upper body supported','Rest one knee on the pad and have the roller set above the other heel with the knee aligned to the pivot.','Brace the forearms and bend the working knee to bring the heel toward the buttocks.','Guide the roller down slowly and rest it fully before changing sides.','Keep the hips level','Require direct supervision with a stable knee pad and stop for knee pressure','Raise the heel less','Hold the bent position briefly'),
  ('extend','de','Beidbeiniges Strecken am Kniestrecker','Die Vorderseite beider Oberschenkel kräftigen','Die Kniegelenke an der Drehachse ausrichten und die vordere Rolle oberhalb der Fußgelenke einstellen lassen.','Mit angelehntem Rücken beide Unterschenkel gleichmäßig gegen die Rolle anheben.','Kurz vor der Endstreckung die Bewegung wenden und die Füße kontrolliert absenken.','Die Oberschenkel bleiben auf der Sitzfläche','Nur unter direkter Aufsicht bei stimmiger Achse und leichter Last üben und bei Knieschmerz stoppen','Den schmerzfreien Bewegungsbogen verkleinern','Die Abwärtsbewegung verzögern'),
  ('extend','en','Two-leg machine knee extension','Strengthen the front of both thighs','Align the knees with the pivot and have the front roller positioned above the ankles.','With the back supported lift both lower legs evenly against the roller.','Reverse just short of full extension and lower the feet under control.','Keep the thighs on the seat','Use direct supervision with aligned joints and a light load and stop for knee pain','Reduce the comfortable arc','Slow the lowering phase'),
  ('prone','de','Beidbeiniger Beinbeuger in Bauchlage','Die Oberschenkelrückseite bei aufliegender Hüfte einsetzen','Bäuchlings auf das Gerät legen und beide Knie an der Drehachse sowie die Rolle oberhalb der Fersen ausrichten.','Die Griffe halten und beide Fersen mit ruhigem Becken zum Gesäß führen.','Mit Kontakt zur Auflage die Unterschenkel langsam wieder absenken.','Den Kopf in Verlängerung der Wirbelsäule lassen','Nur unter direkter Aufsicht nach Polsteranpassung üben und bei Abheben der Hüfte stoppen','Die Knie weniger beugen','Die Rolle oben kurz stabilisieren'),
  ('prone','en','Two-leg prone machine curl','Work the hamstrings with the hips supported','Lie face down on the machine with both knees at the pivot and the roller above the heels.','Hold the handles and bend both knees to draw the heels toward the buttocks with the pelvis still.','Maintain pad contact as the lower legs descend slowly.','Keep the head in line with the spine','Require direct supervision after pad adjustment and stop if the hips lift','Use less knee bend','Steady the roller briefly at the top'),
  ('curl','de','Beidbeiniger Beinbeuger mit Oberschenkelpolster im Sitz','Die Knie im Sitzen gegen den Hebel beugen','Mit Knien an der Drehachse sitzen und die hintere Rolle über den Fersen sowie die Oberschenkelauflage anpassen lassen.','Die Fersen unter den Sitz ziehen und dabei den Rücken angelehnt lassen.','Den Hebel bremsen und die Beine ohne Einrasten nach vorne zurückführen.','Die Knie bleiben parallel','Nur unter direkter Aufsicht nach Kontrolle der Polster üben und bei verrutschender Auflage anhalten','Den Zugweg verkürzen','Die Beine langsamer nach vorne führen'),
  ('curl','en','Seated two-leg curl with thigh restraint','Bend both knees against the lever while seated','Sit with knees at the pivot and have the rear roller above the heels and the thigh restraint fitted.','Draw both heels under the seat while keeping the back against its support.','Brake the lever and return the legs forward without locking the knees.','Keep the knees parallel','Use direct supervision after checking the pads and stop if the restraint shifts','Shorten the pull','Return the legs forward more slowly'),
  ('out','de','Hüftabduktion im Sitz an der Hebelmaschine','Die seitliche Gesäßmuskulatur ansteuern','Den Rücken anlegen und die Außenseiten der Oberschenkel knapp oberhalb der Knie an die Polster legen.','Beide Beine langsam nach außen öffnen und die Füße auf ihren Stützen mitführen.','Den Widerstand nach innen bremsen und vor dem Zusammenschlagen der Polster stoppen.','Beide Sitzbeinhöcker tragen gleich viel Gewicht','Unter direkter Aufsicht nach Kontrolle des Startwinkels üben und bei Hüftklemmen abbrechen','Nur wenig öffnen','Die geöffnete Position kurz halten'),
  ('out','en','Seated lever hip abduction','Engage the outer gluteal muscles','Lean on the backrest with the outside of each thigh against a pad just above the knee.','Slowly open both legs outward letting the feet follow on their rests.','Resist the inward pull and stop before the pads meet.','Keep weight even across both sitting bones','Use direct supervision with the starting angle checked and stop if the hip pinches','Open just a little','Hold the open position briefly'),
  ('in','de','Hüftadduktion im Sitz an der Hebelmaschine','Die Innenseiten der Oberschenkel kräftigen','Mit bequem geöffneten Beinen sitzen und die Polster an den inneren Oberschenkeln über den Knien anlegen.','Die Beine gleichmäßig zur Mitte führen und die Fußstützen mitbewegen.','Die Polster langsam bis zur eingestellten Ausgangsweite zurückgleiten lassen.','Das Becken bleibt hinten am Sitz','Nur unter direkter Aufsicht mit kleiner Ausgangsweite beginnen und bei Leistenziehen anhalten','Den Öffnungswinkel reduzieren','Langsamer zur Startweite zurückkehren'),
  ('in','en','Seated lever hip adduction','Strengthen the inner thighs','Sit with the legs comfortably apart and the pads against the inner thighs above the knees.','Bring both legs evenly toward the center letting the footrests move with them.','Guide the pads slowly back to the preset starting width.','Keep the pelvis at the back of the seat','Start under direct supervision with a small opening and stop for pulling in the groin','Reduce the opening angle','Return to the starting width more slowly'),
  ('kick','de','Einbeinige Hüftstreckung am Gesäßhebel','Das Gesäß bei festem Oberkörper einsetzen','Am Gerät mit Bruststütze den Standfuß sichern und den anderen Fuß auf die bewegliche Druckfläche setzen.','Das Bein mit leicht gebeugtem Knie ein kurzes Stück nach hinten drücken.','Das Pedal gebremst nach vorne führen und vor dem Wechsel ruhig abstellen.','Die Vorderseite des Beckens bleibt ausgerichtet','Nur unter direkter Aufsicht mit passender Stütze üben und bei Ausweichen im Rücken abbrechen','Das Bein nur bis unter die Hüfte führen','Die Endposition kurz sichern'),
  ('kick','en','Single-leg hip extension on a glute lever','Work the glutes with a stable upper body','On a chest-supported machine steady the stance foot and place the other foot on the moving pedal.','Press the leg a short distance back with the knee slightly bent.','Brake the pedal forward and bring it to rest before switching sides.','Keep the front of the pelvis square','Require direct supervision with a fitted support and stop for compensatory back movement','Press only to directly below the hip','Steady the end position briefly'),
  ('reverse','de','Beidbeiniges Hüftstrecken in Bauchlage am Pendelgerät','Die Beine aus der Hüfte ohne Schwung anheben','Den Oberkörper bis zum Becken bäuchlings auf das Polster legen und mit gesicherten Füßen die Haltegriffe umfassen.','Beide Beine aus der Hüfte nur wenig anheben und unterhalb der Rumpflinie bleiben.','Die Beine mit dem Hebel langsam zurückführen und das Pendel zum Stillstand bringen.','Der Bauch bleibt auf der Auflage','Nur unter direkter Aufsicht mit passender Fußsicherung beginnen und bei Schwung oder Rückendruck stoppen','Nur einen kleinen Teil des Hebelwegs nutzen','Den Abwärtsweg gleichmäßig verlängern'),
  ('reverse','en','Prone two-leg hip extension on a pendulum machine','Lift the legs from the hips without momentum','Lie face down supported from chest to pelvis with feet secured and grasp the fixed handles.','Lift both legs a little from the hips keeping them below the line of the torso.','Lower the legs slowly with the lever and bring the pendulum to rest.','Keep abdominal contact with the pad','Use direct supervision with a fitted foot restraint and stop for swinging or back pressure','Use only a small portion of the lever travel','Take longer to lower evenly'),
  ('back','de','Rückenstrecken im Sitz bis zur Aufrechten','Die Rückenstrecker beim Aufrichten kräftigen','Füße und Becken sichern und das Rückenpolster in geringer Vorlage am oberen Rücken anlegen lassen.','Mit Spannung im Bauch gegen das Polster bis zum aufrechten Sitz drücken.','Das Polster in die leichte Vorlage begleiten und den Widerstand bremsen.','Die Bewegung endet über dem Becken','Nur unter direkter Aufsicht bei sicherem Beckengurt üben und bei Druck im unteren Rücken anhalten','Näher an der Aufrechten beginnen','Im aufrechten Sitz kurz stabilisieren'),
  ('back','en','Seated machine back extension to upright','Strengthen the spinal extensors while sitting tall','Secure the feet and pelvis and have the pad fitted to the upper back in a small forward lean.','Brace the abdomen and press the pad back to sit upright.','Follow the pad into the slight forward lean resisting its pull.','Finish directly over the pelvis','Require direct supervision with a secure pelvic restraint and stop for lower back pressure','Start closer to upright','Steady briefly in the upright position'),
  ('hinge','de','Hüftknick im Sitz am Rückenhebel','Das Vornehmen des Rumpfs aus den Hüften kontrollieren','Mit aufgestellten Füßen aufrecht unter dem angepassten Rückenpolster sitzen und die Haltegriffe fassen.','Den langen Rumpf aus den Hüften ein wenig nach vorne neigen und dabei den Hebel bremsen.','Die Sitzfläche belasten und aus den Hüften zurück zur Senkrechten kommen.','Kopf und Rücken bleiben in einer Linie','Nur unter direkter Aufsicht nach sicherem Hüftknick ohne Last üben und bei Rundung stoppen','Weniger weit nach vorne neigen','Die Vorlage kurz stabil halten'),
  ('hinge','en','Seated hip hinge on a back lever','Control a forward lean from the hips','Sit upright with the feet planted under a fitted back pad and take the support handles.','Tip the long torso a little forward from the hips while braking the lever.','Keep pressure on the seat and move from the hips to return to vertical.','Keep head and back in line','Use direct supervision after a steady unloaded hinge and stop if the back rounds','Lean forward less','Hold the lean briefly'),
  ('turn','de','Kleine Rumpfdrehung im Knien am Hebel','Die schrägen Bauchmuskeln in einem kurzen Drehweg einsetzen','Beide Knie auf der festen Auflage zentrieren und den beweglichen Griffbügel vor der Brust fassen.','Den Bügel aus dem Brustkorb wenige Grad zu einer Seite drehen und das Becken mittig lassen.','Langsam zur Mitte zurückkehren und nach vollständigem Stillstand zur anderen Seite arbeiten.','Der Blick folgt der Brust','Nur unter direkter Aufsicht mit fester Kniefläche und leichtem Widerstand üben und bei Rückenzug abbrechen','Nur bis zum ersten Widerstand drehen','Vor der Rückkehr kurz halten'),
  ('turn','en','Short kneeling lever rotation','Use the obliques through a small rotation','Center both knees on the fixed support and hold the moving handle frame in front of the chest.','Turn the frame a few degrees to one side with the rib cage while keeping the pelvis centered.','Return slowly to center and work the other side after a complete stop.','Let the gaze follow the chest','Require direct supervision with fixed knee support and light resistance and stop for back strain','Turn only to initial resistance','Pause before returning'),
  ('pad','de','Kurzer Crunch gegen das Brustpolster','Die Bauchmuskeln gegen ein vorderes Polster anspannen','Im aufrechten Sitz beide Füße aufstellen und das vordere Polster unterhalb der Schlüsselbeine anpassen lassen.','Mit der Ausatmung die unteren Rippen zum Becken bewegen und das Polster ein wenig nach vorne führen.','Den Druck dosiert verringern und bis zur Aufrechten zurückkommen.','Der Hals bleibt frei vom Polster','Nur unter direkter Aufsicht nach Kontrolle der Polsterhöhe üben und bei Atembehinderung anhalten','Den Druck zunächst ohne Bewegung aufbauen','Die Rückkehr verlangsamen'),
  ('pad','en','Short chest-pad crunch','Contract the abdomen against a front pad','Sit upright with both feet planted and have the front pad set below the collarbones.','Exhale and draw the lower ribs toward the pelvis moving the pad slightly forward.','Ease the pressure gradually and return to upright.','Keep the pad clear of the throat','Require direct supervision after checking pad height and stop for restricted breathing','Build pressure without movement first','Slow the return'),
  ('crunch','de','Bauchbeuge im Sitz mit Schulterhebel','Den Brustkorb mit Bauchspannung einrollen','Am Bauchgerät die Füße sichern und die seitlichen Griffe am gepolsterten Schulterhebel locker umfassen.','Den Oberkörper kurz nach vorne einrollen und den Abstand zwischen Brustbein und Becken verkürzen.','Unter gleichbleibender Spannung in den neutralen Sitz zurückkehren.','Die Hände ziehen nicht am Kopf','Unter direkter Aufsicht mit angepasster Schulterauflage üben und bei Nackendruck abbrechen','Den Weg der Schultern verkürzen','Die eingerollte Position kurz halten'),
  ('crunch','en','Seated shoulder-lever crunch','Curl the rib cage forward with abdominal tension','Secure the feet on the abdominal machine and lightly hold the side handles of the padded shoulder lever.','Curl the upper body a short distance forward bringing the breastbone closer to the pelvis.','Maintain even tension on the way back to neutral sitting.','Keep the hands from pulling on the head','Use direct supervision with a fitted shoulder support and stop for neck pressure','Shorten shoulder travel','Hold the curl briefly'),
  ('double','de','Doppelcrunch mit beweglicher Beinauflage','Rumpfbeuge und Kniehub am Gerät verbinden','Die Beine auf den beweglichen Stützen ablegen und im aufrechten Sitz die Griffe des oberen Hebels fassen.','Die Knie ein Stück anheben und gleichzeitig die Rippen in ihre Richtung bewegen.','Beide Hebel langsam und gemeinsam in die Ausgangslage zurückführen.','Der Bewegungsweg bleibt klein und gleichmäßig','Nur unter direkter Aufsicht nach getrennter Hebelprobe üben und bei ruckartigem Zug stoppen','Zunächst nur den oberen Hebel bewegen','Beide Hebel in der Mitte kurz stabilisieren'),
  ('double','en','Double crunch with moving leg support','Combine a trunk curl and knee lift on a machine','Rest the legs on the moving supports and sit upright holding the upper lever grips.','Lift the knees a little while moving the ribs toward them.','Guide both levers slowly back to the start together.','Keep the movement small and even','Require direct supervision after testing each lever separately and stop for a jerking pull','Start with the upper lever alone','Steady both levers briefly in the middle'),
  ('leaning','de','Wadenheben mit Unterarmstütze am Hüftpolstergerät','Die Waden in gestützter Vorlage kräftigen','Die Unterarme auflegen und mit angepasstem Hüftpolster beide Vorfüße sicher auf die Stufe stellen.','Die Fersen bei ruhigen Knien bis zu einem stabilen Hochstand heben.','Die Fersen langsam bis auf Höhe der Stufe absenken.','Das Polster liegt am Becken und der Rücken bleibt lang','Nur unter direkter Aufsicht mit freier Sicherung üben und bei Rutschen abbrechen','Auf ebener Fläche ohne Last beginnen','Den Hochstand kurz halten'),
  ('leaning','en','Forearm-supported calf raise with hip pad','Strengthen the calves in a supported forward lean','Rest the forearms on the support with the hip pad fitted and both forefeet secure on the step.','Raise the heels to a steady high position keeping the knees still.','Lower both heels slowly to step level.','Keep the pad on the pelvis and the back long','Use direct supervision with the safety mechanism accessible and stop if slipping occurs','Start unloaded on level ground','Hold the high position briefly'),
  ('rotary','de','Wadendruck am drehbaren Fußhebel','Den Fußhebel aus den Sprunggelenken bewegen','Mit angelehntem Rücken und leicht gebeugten Knien die Vorfüße gegen die schwenkbare Fußplatte setzen.','Die Platte über die Fußballen vom Körper wegkippen und den Kniewinkel halten.','Den Hebel bis zum neutralen Fußwinkel kontrolliert zurückdrehen.','Die Füße drücken mit gleichmäßiger Breite','Nur unter direkter Aufsicht mit passender Drehachse beginnen und bei veränderter Knieposition anhalten','Die Platte nur wenig kippen','Den Rückweg stärker abbremsen'),
  ('rotary','en','Rotary foot-lever calf press','Turn the foot lever from the ankles','With back supported and knees slightly bent place the forefeet against the rotating plate.','Tilt the plate away with the balls of the feet holding the knee angle steady.','Rotate the lever back under control to neutral ankles.','Apply pressure evenly across the forefeet','Use direct supervision with the pivot aligned and stop if the knee position changes','Tilt the plate just a little','Brake the return more slowly'),
  ('seat','de','Wadenheben im Sitz mit Oberschenkelhebel','Die Fersen bei gebeugten Knien anheben','Im Sitz die Hebelpolster auf den Oberschenkeln oberhalb der Knie einstellen und die Vorfüße auf die Stufe setzen.','Die Fersen gemeinsam anheben und die Oberschenkelpolster mitbewegen.','Die Fersen langsam bis auf Stufenhöhe absenken und den Hebel sicher ablegen.','Die Polster liegen oberhalb der Kniescheiben','Nur unter direkter Aufsicht nach Probe der Arretierung üben und bei Druck am Knie abbrechen','Den Hub verkleinern','Am oberen Punkt kurz verweilen'),
  ('seat','en','Seated calf raise with thigh lever','Raise the heels with the knees bent','Sit with the lever pads set on the thighs above the knees and the forefeet on the step.','Lift both heels together moving the thigh pads upward.','Lower the heels slowly to step height and secure the lever.','Keep the pads above the kneecaps','Require direct supervision after testing the catch and stop for knee pressure','Reduce the lift','Pause briefly at the top'),
  ('calf','de','Wadendruck an der Hebelbeinpresse','Die Fußgelenke bei ruhigem Knie beugen und strecken','An der dafür zugelassenen Hebelpresse die Sicherung prüfen und beide Vorfüße bei weichen Knien auf die markierte Fläche setzen.','Die Platte mit den Fußballen wenige Zentimeter wegdrücken und die Knie ruhig halten.','Die Fußgelenke zurück zur Mitte führen und die Presse gesichert ablegen.','Die Vorfüße bleiben vollständig unterstützt','Nur unter direkter Aufsicht nach sicherem Absetzen üben und bei nachlassendem Fußkontakt abbrechen','Mit kleinerem Fußweg arbeiten','Die Platte kontrollierter zurückkehren lassen'),
  ('calf','en','Calf press on a lever leg press','Flex and extend the ankles with the knees steady','On a compatible lever press check the safety catch and set both forefeet on the marked area with soft knees.','Use the balls of both feet to press the plate a few centimeters away keeping the knees still.','Return the ankles to neutral and park the press securely.','Keep the forefeet fully supported','Use direct supervision after rehearsing the stop and end if foot contact fades','Use a shorter ankle movement','Control the returning plate more slowly'),
  ('rise','de','Wadenheben im Stand unter Schulterpolstern','Beide Waden unter gleichmäßigem Schulterkontakt kräftigen','Die Schulterpolster passend einstellen und mit beiden Händen an den Griffen die Vorfüße auf der Stufe sichern.','Den Körper durch Anheben der Fersen gerade nach oben führen und die Knie weich halten.','Die Fersen langsam auf Stufenhöhe zurückbringen und den Hebel sichern.','Die Schultern tragen das Polster beidseits gleichmäßig','Unter direkter Aufsicht mit geprüfter Ablage beginnen und bei Druck auf den Nacken stoppen','Den Hub ohne Zusatzlast erlernen','Auf dem Rückweg kurz anhalten'),
  ('rise','en','Standing calf raise under shoulder pads','Work both calves with even shoulder contact','Fit the shoulder pads and hold both handles with the forefeet secured on the step.','Move straight up by raising the heels with the knees soft.','Return the heels slowly to step level and engage the catch.','Share pad pressure evenly across both shoulders','Begin under direct supervision with the catch tested and stop for neck pressure','Learn the lift without added load','Pause briefly on the descent'),
  ('biceps','de','Beidarmiger Curl mit freien Ellenbogen am Gerät','Die Ellenbogen im Untergriff beugen','Mit Rückenstütze sitzen und die tiefen Griffe neben dem Körper mit Handflächen nach oben fassen.','Die Griffe mit ruhigen Oberarmen vor den Rumpf nach oben führen.','Die Arme langsam bis kurz vor die volle Streckung öffnen.','Die Ellenbogen bleiben neben den Rippen','Unter direkter Aufsicht mit passender Griffhöhe beginnen und bei abknickendem Handgelenk anhalten','Nur den mittleren Bogen nutzen','Den Abwärtsweg verzögern'),
  ('biceps','en','Two-arm machine curl without elbow support','Bend both elbows with an underhand grip','Sit against the backrest and take the low handles beside the body with palms up.','Curl the handles upward in front of the torso with the upper arms still.','Slowly open the arms to just short of full extension.','Keep elbows beside the ribs','Start under direct supervision with the grip height fitted and stop if a wrist bends','Use the middle of the arc','Slow the downward path'),
  ('hammer','de','Hammercurl mit parallelen Hebelgriffen auf dem Armpolster','Die Armbeuger im neutralen Griff kräftigen','Die Oberarme auf dem schrägen Polster ablegen und beide senkrechten Griffe mit Daumen oben umfassen.','Die Griffe zu den Schultern bewegen und beide Ellenbogen an der Drehachse halten.','Die Hebel langsam nach vorne führen und eine kleine Beugung behalten.','Die Unterarme bleiben parallel','Nur unter direkter Aufsicht bei passender Auflage üben und bei Unterarmziehen stoppen','Den oberen Weg verkürzen','Die Griffposition in der Mitte kurz sichern'),
  ('hammer','en','Padded machine hammer curl with parallel handles','Strengthen the elbow flexors with a neutral grip','Rest the upper arms on the sloping pad and grasp both vertical handles with thumbs up.','Curl toward the shoulders keeping the elbows aligned with the pivot.','Guide the levers forward slowly retaining a slight bend.','Keep forearms parallel','Use direct supervision with a fitted pad and stop for pulling in the forearm','Shorten the top of the curl','Hold the handles briefly halfway'),
  ('preacher','de','Bizepscurl im Untergriff am schrägen Armpolster','Die Ellenbogen mit aufgelegten Oberarmen beugen','Die Achse an den Ellenbogen ausrichten und die Quergriffe über dem Armpolster von unten fassen.','Die Handflächen zu den Schultern führen und dabei die Oberarme liegen lassen.','Langsam bis vor die Streckung ablassen und den Hebel ruhig ablegen.','Die Schultern bleiben tief','Unter direkter Aufsicht nur bei vollständiger Oberarmauflage beginnen und bei Ellenbogendruck stoppen','Die Arme weniger weit öffnen','Den Rückweg kurz unterbrechen'),
  ('preacher','en','Underhand machine preacher curl','Bend the elbows with upper arm support','Align the pivot with the elbows and grip the horizontal handles above the sloping arm pad from below.','Curl the palms toward the shoulders maintaining upper arm contact.','Lower slowly to just before extension and settle the lever gently.','Keep the shoulders down','Require direct supervision with full upper arm support and stop for elbow pressure','Open the arms less','Pause briefly on the return'),
  ('grip','de','Beidseitiges Schließen der Handhebel am Griffgerät','Die Finger gegen leichten Widerstand schließen','Die Unterarme auf den Stützen ablegen und beide Griffpaare mit geraden Handgelenken umfassen.','Mit den Fingern die beweglichen Griffe an die festen Griffe heranziehen.','Die Hebel langsam öffnen und erst nach Entlastung loslassen.','Die Daumen bleiben außerhalb der Gelenke','Nur unter direkter Aufsicht nach Prüfung der Griffweite üben und bei Taubheit anhalten','Die Hebel nur etwas schließen','Die Griffe kurz geschlossen halten'),
  ('grip','en','Two-hand lever grip squeeze','Close the fingers against light resistance','Rest the forearms on the supports and wrap both hands around the pairs of handles with straight wrists.','Use the fingers to draw the moving grips toward the fixed grips.','Let the levers open slowly and release only once unloaded.','Keep thumbs clear of the pivots','Require direct supervision with grip span checked and stop for numbness','Close the levers partway','Hold the grips closed briefly'),
  ('pushdown','de','Trizepsdruck im Sitz am Diphebel','Die seitlichen Hebel mit dem Trizeps abwärts bewegen','Mit gesichertem Becken aufrecht sitzen und die seitlichen Griffe von oben mit gebeugten Ellenbogen greifen.','Die Griffe neben dem Rumpf nach unten drücken und die Arme fast strecken.','Die Griffe langsam bis zum bequemen Ausgangswinkel zurückkommen lassen.','Das Gesäß bleibt auf dem Sitz','Nur unter direkter Aufsicht mit geübtem Ablegen üben und bei Schulterdruck abbrechen','Die Griffe weniger weit steigen lassen','Die Hebel langsamer nach oben begleiten'),
  ('pushdown','en','Seated triceps press on a dip lever','Drive the side levers down with the triceps','Secure the pelvis and sit upright holding the side handles from above with elbows bent.','Press the handles down beside the torso until the arms are nearly straight.','Allow the grips to rise slowly to the comfortable starting angle.','Keep the hips on the seat','Use direct supervision after rehearsing how to park the levers and stop for shoulder pressure','Limit the upward travel','Let the levers rise more slowly'),
  ('elbows','de','Armstrecken am Trizepsgerät mit Oberarmstütze','Die Arme vom Körper weg strecken','Beide Oberarme auf dem Polster ablegen und die Griffe vor der Brust bei gebeugten Ellenbogen fassen.','Die Unterarme nach vorne und unten schwenken und die Griffe vom Gesicht wegführen.','Langsam zur Ausgangsbeugung zurückkehren und die Griffe vor der Brust stoppen.','Die Oberarme bleiben vollständig gestützt','Unter direkter Aufsicht mit passendem Ellenbogendrehpunkt üben und bei Gelenkdruck stoppen','Die Arme nur teilweise strecken','Den gestreckten Hebel kurz halten'),
  ('elbows','en','Machine triceps extension with upper arm support','Straighten the arms away from the body','Rest both upper arms on the pad and hold the grips in front of the chest with bent elbows.','Swing the forearms forward and down moving the grips away from the face.','Return slowly to the starting bend and stop the handles in front of the chest.','Keep the upper arms fully supported','Use direct supervision with the elbow pivot fitted and stop for joint pressure','Extend the arms only partway','Pause briefly near extension'),
  ('decline','de','Brustdruck schräg abwärts am Hebelgerät','Die Brust mit leicht fallendem Druckweg belasten','Den Sitz am Gerät mit fallender Hebelbahn einstellen und die Griffe seitlich der Brust im Obergriff umfassen.','Die Griffe leicht nach unten und vorne drücken und die Ellenbogen weich lassen.','Die Griffe kontrolliert zur unteren Brust zurückführen und vor starkem Schulterzug wenden.','Die Schulterblätter liegen am Rückenpolster','Nur unter direkter Aufsicht mit passender Hebelbahn üben und bei vorderem Schulterschmerz stoppen','Den Rückweg verkürzen','Die Bewegung langsamer umkehren'),
  ('decline','en','Downward angled lever chest press','Load the chest on a slightly descending path','Adjust the seat on a descending press machine and grip the handles beside the chest with palms down.','Press the handles slightly down and forward leaving the elbows soft.','Guide them back toward the lower chest and reverse before a strong shoulder stretch.','Keep shoulder blades on the back pad','Require direct supervision with a suitable lever path and stop for front shoulder pain','Shorten the return path','Reverse the movement more slowly'),
  ('incline','de','Brustdruck am schrägen Hebel mit Rückenstütze','Die obere Brust bei ansteigender Druckbahn kräftigen','Die geneigte Rückenlehne nutzen und die Griffe im Obergriff auf Höhe der oberen Brust einstellen lassen.','Die Hebel schräg nach vorne oben führen und den Rücken angelegt lassen.','Die Ellenbogen neben den Rumpf zurückführen und die Griffe oberhalb der Brust abfangen.','Die Handgelenke bleiben über den Unterarmen','Nur unter direkter Aufsicht nach Einrichten der Lehne üben und bei Hohlkreuz stoppen','Mit kürzerem Rückweg drücken','Die Hebel beim Absenken kurz halten'),
  ('incline','en','Back-supported incline lever chest press','Work the upper chest on an ascending press path','Use the inclined backrest and have the overhand grips set level with the upper chest.','Drive the levers diagonally forward and up while maintaining back contact.','Return the elbows beside the trunk and catch the handles above the chest.','Stack wrists over forearms','Use direct supervision with the backrest fitted and stop if the back arches','Press with less return travel','Pause briefly while lowering the levers'),
  ('standing','de','Leichter Brustdruck am Hebel im Schrittstand','Im Stand gegen den Hebel drücken und den Rumpf stabilisieren','Im kurzen Schrittstand zwischen den Pressarmen aufstellen und die Griffe auf Brusthöhe von oben fassen.','Die Griffe mit leichtem Widerstand nach vorne drücken und den Rumpf mittig halten.','Beide Hände gleichzeitig zur Brust zurückführen und die Hebel sicher ablegen.','Beide Füße behalten Bodenkontakt','Nur unter direkter Aufsicht nach stabilem Standtest üben und bei Ausfallschritt abbrechen','Den Druckweg verkürzen','Die Griffe langsamer zurückführen'),
  ('standing','en','Light split-stance lever chest press','Brace the trunk while pressing from standing','Take a short staggered stance between the press arms and grip the handles from above at chest height.','Press forward against light resistance holding the torso centered.','Return both hands together toward the chest and park the levers securely.','Maintain ground contact with both feet','Require direct supervision after testing balance and stop if a recovery step is needed','Shorten the press','Return the handles more slowly'),
  ('chest','de','Waagerechte Brustpresse mit zusammenlaufenden Griffen','Beide Arme vor der Brust zusammenführen','Den Sitz so anpassen dass die Griffe neben der Brust liegen und die Ellenbogen bequem gebeugt sind.','Die Griffe waagerecht nach vorne und etwas zueinander drücken.','Den Hebeln langsam nach außen folgen und stoppen sobald die Oberarme neben dem Rumpf liegen.','Der Hinterkopf bleibt über dem Brustkorb','Nur unter direkter Aufsicht mit geprüftem Startwinkel üben und bei ungleichem Druck abbrechen','Weniger weit öffnen','Kurz vor voller Streckung halten'),
  ('chest','en','Horizontal converging chest press','Bring the arms together in front of the chest','Set the seat with the handles beside the chest and elbows comfortably bent.','Press the handles forward horizontally and slightly inward.','Follow the levers slowly outward and stop once the upper arms are beside the trunk.','Keep the head over the rib cage','Use direct supervision with the start angle checked and stop for uneven pressure','Open less widely','Pause just short of full extension'),
  ('fly','de','Brustfliegende an der Hebelmaschine im Sitz','Die Brust mit gleichbleibender Ellenbogenbeugung belasten','Mit angelehntem Rücken sitzen und die seitlichen Griffe knapp unter Schulterhöhe mit weichen Ellenbogen umfassen.','Die Arme in einem Bogen vor der Brust fast zusammenführen.','Die Arme kontrolliert öffnen und auf Höhe des Rumpfs anhalten.','Der Ellenbogenwinkel bleibt nahezu gleich','Nur unter direkter Aufsicht nach Prüfung der Öffnungsweite üben und bei Schulterziehen stoppen','Näher vor der Brust beginnen','Die Griffe in der Mitte kurz halten'),
  ('fly','en','Seated lever chest fly','Load the chest with a constant elbow bend','Sit against the backrest holding the side handles just below shoulder height with elbows soft.','Sweep the arms in an arc until nearly together in front of the chest.','Open the arms under control and stop in line with the torso.','Keep the elbow angle nearly constant','Require direct supervision after checking opening width and stop for shoulder pulling','Start closer to the front of the chest','Hold the handles briefly at the center'),
  ('side','de','Seitheben mit gestützten Oberarmen am Hebel','Seitliche Schultermuskeln beim Armheben kräftigen','Im aufrechten Sitz beide Oberarme an die seitlichen Polster legen und die Griffe locker fassen.','Die Polster seitlich bis unter Schulterhöhe anheben und den Nacken lang halten.','Die Hebel langsam bis an die Körperseiten zurückführen.','Die Ellenbogen bleiben leicht vor dem Rumpf','Unter direkter Aufsicht nach Kontrolle der Achshöhe üben und bei Einklemmen stoppen','Die Arme weniger hoch heben','Die Polster langsamer absenken'),
  ('side','en','Lever lateral raise with upper arm pads','Strengthen the sides of the shoulders while lifting the arms','Sit upright with both upper arms against the side pads and hold the grips lightly.','Lift the pads out to the sides below shoulder height keeping the neck long.','Lower the levers slowly back to the sides of the body.','Keep the elbows just forward of the torso','Use direct supervision with pivot height checked and stop if pinching occurs','Lift the arms less high','Lower the pads more slowly'),
  ('overhead','de','Senkrechtes Schulterdrücken am Hebel im Obergriff','Über Kopf drücken und den Rücken stabil halten','Am senkrechten Pressgerät mit Rückenstütze die Griffe knapp über den Schultern etwas weiter als schulterbreit nehmen.','Beide Griffe vor dem Kopf nach oben drücken und die Arme fast strecken.','Die Hebel langsam zur Schulterhöhe absenken und die Unterarme senkrecht halten.','Die Rippen bleiben über dem Becken','Nur unter direkter Aufsicht mit freier Überkopfbewegung üben und bei Rückenausweichen anhalten','Einen kleineren Druckweg nutzen','Das Absenken kurz unterbrechen'),
  ('overhead','en','Vertical overhand lever shoulder press','Press overhead with a stable back','Sit against the vertical press backrest taking the handles just above the shoulders slightly wider than shoulder width.','Press both handles upward in front of the head until the arms are nearly straight.','Lower slowly to shoulder height keeping the forearms upright.','Keep the ribs over the pelvis','Require direct supervision with free overhead motion and stop if the back shifts','Use a smaller press range','Pause briefly on the descent'),
  ('one','de','Einseitiges Schulterdrücken am unabhängigen Hebel','Über Kopf drücken ohne zur Seite zu kippen','Mit Rückenstütze an getrennten Pressarmen sitzen und einen Griff vor der Schulter mit senkrechtem Unterarm halten.','Den einzelnen Hebel gerade hochdrücken und beide Sitzbeinhöcker belasten.','Den Griff langsam zurückführen und vor dem Seitenwechsel vollständig ablegen.','Die freie Hand hält den festen Seitengriff','Nur unter direkter Aufsicht nach stabilem beidarmigem Drücken üben und bei Seitneigung abbrechen','Beidarmig mit geringer Last drücken','Den einarmigen Rückweg verlängern'),
  ('one','en','Single-arm independent lever shoulder press','Press overhead without leaning sideways','Sit supported at independent press arms and hold one grip in front of the shoulder with the forearm upright.','Press one lever straight up with weight on both sitting bones.','Return the handle slowly and park it completely before switching sides.','Rest the free hand on the fixed side handle','Require direct supervision after stable two-arm presses and stop for side lean','Press lightly with both arms','Extend the single-arm return time'),
  ('diagonal','de','Schulterdrücken am vorwärts geneigten Hebel','Die Schultern schräg nach oben belasten','Die steile Rückenlehne einstellen und die Griffe am nach vorne laufenden Hebel vor den Schultern fassen.','Mit stabilem Rücken beide Hände nach oben und leicht vor den Kopf drücken.','Langsam zum bequemen Schulterwinkel zurückkehren und den Hebel ablegen.','Die Ellenbogen zeigen leicht nach vorne','Unter direkter Aufsicht nur bei passender Hebelrichtung beginnen und bei Nackenspannung stoppen','Die Hebel weniger tief absenken','Die Rückkehr gleichmäßiger verzögern'),
  ('diagonal','en','Forward angled lever shoulder press','Load the shoulders on an upward diagonal','Adjust the steep backrest and take the forward-traveling lever grips in front of the shoulders.','With the back steady press both hands up and slightly ahead of the head.','Return slowly to a comfortable shoulder angle and park the lever.','Keep elbows pointing slightly forward','Use direct supervision with a suitable lever direction and stop for neck tension','Lower the handles less far','Slow the return evenly'),
  ('shrug','de','Schulterheben im Sitz mit seitlichen Parallelgriffen','Den oberen Trapezmuskel bei langen Armen einsetzen','Aufrecht zwischen den Hebeln sitzen und mit einander zugewandten Handflächen die seitlichen Griffe nehmen.','Beide Schultern gerade ein Stück nach oben ziehen und die Ellenbogen lang lassen.','Die Griffe mit sinkenden Schultern langsam zum Startpunkt führen.','Der Kopf bleibt mittig ohne Schulterkreisen','Unter direkter Aufsicht bei passender Griffweite üben und bei Nackendruck stoppen','Die Schultern weniger hoch ziehen','Die obere Position kurz halten'),
  ('shrug','en','Seated lever shrug with neutral side grips','Engage the upper trapezius with long arms','Sit upright between the levers taking the side handles with palms facing inward.','Lift both shoulders straight up a short distance with long elbows.','Return the handles slowly by lowering the shoulders.','Keep the head centered and avoid rolling the shoulders','Use direct supervision with a fitting grip width and stop for neck pressure','Lift the shoulders less','Pause briefly at the top'),
  ('front','de','Schulterheben im Sitz mit vorderem Obergriff','Beide Schultern mit Griffen vor den Oberschenkeln anheben','Am Rückenpolster sitzen und die tiefen Quergriffe vor den Oberschenkeln von oben greifen.','Durch Schulterheben die Griffe wenige Zentimeter aufwärts führen und die Arme lang halten.','Mit ruhigem Kopf die Schultern gleichmäßig nach unten gleiten lassen.','Die Hände folgen nur der Schulterbewegung','Nur unter direkter Aufsicht mit freier Griffbahn üben und bei Kopfvorschub anhalten','Den Hebel nur leicht anheben','Das Zurücksinken verlangsamen'),
  ('front','en','Seated machine shrug with front overhand grips','Lift both shoulders with handles in front of the thighs','Sit against the backrest and grasp the low horizontal grips in front of the thighs from above.','Raise the grips a few centimeters by lifting the shoulders with arms long.','Keep the head still and let the shoulders glide down evenly.','Let the hands follow only the shoulder movement','Require direct supervision with a clear handle path and stop if the head moves forward','Raise the lever just a little','Slow the lowering phase'),
  ('open','de','Rückwärtiges Armöffnen am Hebel im Obergriff','Die hinteren Schultern beim Öffnen kräftigen','Mit Brustkontakt zum Polster die Quergriffe vor dem Körper im Obergriff nehmen.','Die Arme mit weichen Ellenbogen bis knapp vor die Schulterlinie nach außen führen.','Die Hebel unter Spannung wieder vor der Brust zusammenführen.','Die Schultern bleiben tief und der Brustkorb ruhig','Unter direkter Aufsicht mit angepasster Sitzhöhe üben und bei Schulterklemmen abbrechen','Nur den ersten Teil des Bogens nutzen','Die Außenstellung kurz halten'),
  ('open','en','Overhand reverse lever fly','Strengthen the rear shoulders as the arms open','Rest the chest against the pad and take the horizontal grips in front with palms down.','Open the arms with soft elbows stopping just ahead of the shoulder line.','Guide the levers together again in front of the chest under tension.','Keep the shoulders low and the chest still','Use direct supervision with a fitted seat height and stop for shoulder pinching','Use only the first part of the arc','Pause with the arms open'),
  ('parallel','de','Rückwärtiges Armöffnen am Hebel mit senkrechten Griffen','Die hinteren Schultern im Neutralgriff belasten','Mit aufliegender Brust die senkrechten Griffe vor den Schultern mit Daumen oben umfassen.','Beide Hebel seitlich öffnen und die Arme leicht gebeugt knapp vor dem Rumpf halten.','Die Hände gebremst nach vorne bringen und die Griffe getrennt halten.','Die Daumen bleiben nach oben gerichtet','Nur unter direkter Aufsicht nach Begrenzung des Öffnungswegs üben und bei Schulterhochzug anhalten','Die Hebel weniger weit öffnen','Den Weg zur Mitte verlangsamen'),
  ('parallel','en','Reverse lever fly with vertical grips','Load the rear shoulders in a neutral grip','Support the chest and take the vertical handles in front of the shoulders with thumbs up.','Open both levers sideways keeping the arms softly bent just ahead of the torso.','Brake the hands forward keeping the two grips apart.','Keep the thumbs pointing up','Require direct supervision after limiting the opening range and stop if the shoulders shrug','Open the levers less','Slow the return toward center'),
  ('lat','de','Latzug im Obergriff vor der Brust am Hebel','Den breiten Rückenmuskel beim Abwärtszug einsetzen','Mit gesicherten Oberschenkeln sitzen und die oberen Griffe etwas weiter als schulterbreit von oben fassen.','Die Ellenbogen nach unten ziehen und die Griffe vor die obere Brust führen.','Die Arme kontrolliert nach oben öffnen und die Schultern aktiv führen.','Der Kopf bleibt hinter der Griffbahn','Unter direkter Aufsicht mit erreichbaren Griffen üben und bei Schwungholen stoppen','Den Zugweg verkürzen','Die untere Stellung kurz halten'),
  ('lat','en','Front overhand lever pulldown','Use the lats during a downward pull','Sit with the thighs supported and take the overhead handles from above just wider than shoulder width.','Draw the elbows down bringing the grips in front of the upper chest.','Let the arms rise under control with active shoulders.','Keep the head behind the grip path','Use direct supervision with reachable handles and stop if momentum takes over','Shorten the pull','Pause at the bottom'),
  ('across','de','Einarmiger diagonaler Latzug von außen am Hebel','Den Rücken beim diagonalen Zug stabil belasten','Mit Brustkontakt aufrecht sitzen und den hoch außen liegenden Einzelgriff von oben fassen.','Den Ellenbogen schräg nach unten zu den seitlichen Rippen ziehen und das Brustbein am Polster halten.','Den Hebel nach oben begleiten und vor dem Seitenwechsel absetzen.','Die Schultern bleiben parallel zur Auflage','Nur unter direkter Aufsicht am unabhängigen Hebel üben und bei Rumpfdrehung stoppen','Näher an der Mitte greifen lassen','Die Rückkehr verlangsamen'),
  ('across','en','Single-arm diagonal lever pulldown from outside','Load the back steadily on a diagonal pull','Sit upright with the chest supported and take the high outside handle from above.','Pull the elbow diagonally down to the side ribs keeping the breastbone on the pad.','Follow the lever up and rest it before switching sides.','Keep the shoulders square to the support','Require direct supervision with an independent lever and stop if the trunk rotates','Have the grip set closer to center','Slow the return'),
  ('under','de','Latzug im Untergriff am Hebelgerät','Die Rücken- und Armbeuger im Untergriff verbinden','Mit fixierten Oberschenkeln die oberen Griffe schulterbreit mit Handflächen zum Gesicht fassen.','Die Ellenbogen dicht vor dem Körper abwärts führen und die Griffe Richtung Schlüsselbein ziehen.','Die Hebel langsam nach oben lassen und vor voller Streckung stabilisieren.','Die Handgelenke bleiben gerade','Unter direkter Aufsicht mit bequemem Untergriff üben und bei Ellenbogenziehen abbrechen','Die untere Zugstrecke verkürzen','Die Rückführung kurz unterbrechen'),
  ('under','en','Underhand lever pulldown','Combine back and elbow flexor work with palms inward','Secure the thighs and grasp the high grips at shoulder width with palms facing the face.','Draw the elbows down close in front of the body and pull the grips toward the collarbones.','Allow the levers up slowly and steady just before full extension.','Keep the wrists straight','Use direct supervision with a comfortable underhand grip and stop for pulling at the elbow','Shorten the bottom of the pull','Pause partway on the return'),
  ('pullover','de','Überzug im Sitz am Schulterhebel','Den breiten Rückenmuskel bei fast festem Ellenbogenwinkel einsetzen','Den Rücken anlegen und die Griffe am begrenzten oberen Anschlag vor dem Kopf mit leicht gebeugten Armen übernehmen.','Die Hebel im Bogen vor dem Körper bis in Richtung Bauch ziehen und die Rippen ruhig halten.','Dem Bogen kontrolliert nach oben folgen und vor starkem Schulterzug stoppen.','Die Arme behalten ihre leichte Beugung','Nur unter direkter Aufsicht mit geübter Einstiegshilfe beginnen und bei abhebendem Rücken anhalten','Den oberen Startwinkel verkleinern','Den Rückweg stärker bremsen'),
  ('pullover','en','Seated shoulder-lever pullover','Engage the lats at a nearly fixed elbow angle','Support the back and take the grips at the limited upper stop in front of the head with arms slightly bent.','Sweep the levers down in front toward the abdomen keeping the ribs still.','Follow the arc upward under control stopping before a strong shoulder stretch.','Retain a slight elbow bend','Require direct supervision with a rehearsed entry aid and stop if the back lifts away','Reduce the top starting angle','Brake the return more slowly'),
  ('high','de','Hohes Rudern mit Brustauflage am Hebel','Den oberen Rücken mit weiter Ellenbogenführung belasten','Den Brustkorb anlegen und die hohen Griffe im Obergriff etwas weiter als schulterbreit nehmen.','Beide Ellenbogen schräg nach hinten außen führen und die Griffe zur oberen Brust ziehen.','Die Arme nach vorne öffnen und den Brustkontakt halten.','Die Ellenbogen bleiben unter den Schultern','Unter direkter Aufsicht mit passender Griffhöhe üben und bei Schulterdruck anhalten','Die Ellenbogen näher am Rumpf führen','Den Zug hinten kurz halten'),
  ('high','en','Chest-supported high lever row','Load the upper back with a wider elbow path','Support the chest and take the high overhand grips slightly wider than shoulder width.','Draw both elbows back and out on a diagonal pulling the grips toward the upper chest.','Open the arms forward maintaining chest contact.','Keep the elbows below the shoulders','Use direct supervision with the grip height fitted and stop for shoulder pressure','Keep the elbows closer to the torso','Pause at the end of the pull'),
  ('close','de','Enges Rudern mit Parallelgriffen am Sitzhebel','Mit körpernahen Ellenbogen zum Bauch ziehen','Mit aufgestellten Füßen und leicht vorgeneigtem Rumpf die engen Parallelgriffe am Hebel nehmen.','Beide Hände Richtung Bauch führen und die Ellenbogen dicht an den Rippen vorbeiziehen.','Die Arme gebremst nach vorne öffnen und den Rumpfwinkel halten.','Die Handflächen zeigen zueinander','Unter direkter Aufsicht mit stabilem Sitz üben und bei Zurücklehnen stoppen','Den Griffweg verkürzen','Die Rückbewegung verlangsamen'),
  ('close','en','Close neutral-grip seated lever row','Pull toward the abdomen with elbows close','Plant the feet and take the close parallel lever handles with a slight forward lean.','Draw both hands toward the abdomen moving the elbows close past the ribs.','Let the arms travel forward slowly at the same torso angle.','Keep the palms facing each other','Use direct supervision with stable seating and stop if leaning back','Shorten grip travel','Slow the return'),
  ('lateral','de','Einarmiges hohes Rudern am seitlichen Hebel','Seitlich von oben zur Rippe ziehen','Aufrecht vor dem Gerät sitzen und einen schräg vor der Schulter liegenden hohen Hebel fassen.','Den Ellenbogen nach hinten unten führen und den Griff seitlich zur Brust ziehen.','Den Arm langsam nach vorne oben verlängern und vor dem Seitenwechsel ablegen.','Die freie Hand stabilisiert am festen Griff','Nur unter direkter Aufsicht bei sicherer Reichweite beginnen und bei Mitdrehen abbrechen','Den Hebel näher heranstellen lassen','Das Ende des Zugs kurz halten'),
  ('lateral','en','Single-arm high row on a lateral lever','Pull diagonally from above toward the ribs','Sit upright facing the machine and grasp a high lever diagonally in front of one shoulder.','Drive the elbow down and back drawing the grip toward the side of the chest.','Slowly lengthen the arm forward and up and park the lever before switching sides.','Use the fixed grip for support with the free hand','Require direct supervision with a safe reach and stop for torso rotation','Have the lever set closer','Pause briefly at the end of the pull'),
  ('low','de','Rudern im Untergriff mit Bruststütze am Gerät','Die Ellenbogen im Untergriff nach hinten führen','Mit gestützter Brust und aufgestellten Füßen beide Griffe von unten mit Handflächen nach oben nehmen.','Die Griffe zur unteren Brust ziehen und dabei die Ellenbogen dicht nach hinten führen.','Die Arme ohne Schwung bis zu einer leichten Restbeugung nach vorne öffnen.','Die Schultern bleiben auf gleicher Höhe','Unter direkter Aufsicht mit freier Unterarmdrehung üben und bei Handgelenkdruck aufhören','Den Zug früher wenden','Im Untergriff langsamer nachgeben'),
  ('low','en','Underhand machine row with chest support','Drive the elbows back in an underhand grip','Support the chest and plant both feet taking the grips from below with palms up.','Pull toward the lower chest drawing the elbows close and back.','Reach forward smoothly until the arms retain a slight bend.','Keep the shoulders level','Use direct supervision with free forearm rotation and stop for wrist pressure','Reverse the pull sooner','Yield more slowly in the underhand grip'),
  ('row','de','Schulterbreites Rudern im Obergriff am Sitzgerät','Die Schulterblätter beim geraden Zug führen','Die Brust am Polster abstützen und die Griffe in Schulterbreite mit Handflächen nach unten nehmen.','Beide Hebel waagerecht zum Rumpf ziehen und die Schulterblätter sanft zusammenführen.','Den Hebeln nach vorne folgen ohne die Brust vom Polster zu lösen.','Die Unterarme bleiben in Zugrichtung','Nur unter direkter Aufsicht bei passender Polstertiefe beginnen und bei ruckartigem Zug stoppen','Den Weg zur Brust verkürzen','Die Schulterblätter kurz zusammenhalten'),
  ('row','en','Shoulder-width overhand seated machine row','Control the shoulder blades on a straight pull','Rest the chest on the pad and take the handles at shoulder width with palms down.','Pull both levers horizontally toward the torso gently drawing the shoulder blades together.','Follow the levers forward without lifting the chest away from the pad.','Keep the forearms aligned with the pull','Require direct supervision with a fitted pad depth and stop for jerking','Shorten the pull toward the chest','Hold the shoulder blades together briefly'),
  ('tbar','de','Gestütztes T-Hebel-Rudern im Obergriff','Den oberen Rücken am gemeinsamen Querhebel kräftigen','Die Brust an der schrägen Stütze ablegen und die breite Querstrebe des T-Hebels von oben fassen.','Den gemeinsamen Hebel gleichmäßig zur Brust ziehen und die Ellenbogen schräg nach hinten führen.','Die Arme langsam öffnen und die Strebe kontrolliert einhängen.','Die Füße drücken fest in die Fußstützen','Nur unter direkter Aufsicht nach geübter Hebelübernahme üben und bei abhebender Brust stoppen','Mit unbeladenem Hebel verkürzen','Den Hebel langsamer absenken'),
  ('tbar','en','Supported overhand T-bar lever row','Strengthen the upper back on a shared crossbar','Support the chest on the angled pad and grip the wide crosspiece of the T lever from above.','Draw the shared lever evenly toward the chest moving the elbows diagonally back.','Open the arms slowly and dock the bar under control.','Keep the feet firm on the footrests','Require direct supervision after rehearsing the pickup and stop if the chest lifts','Use a short unloaded lever path','Lower the lever more slowly'),
  ('arm','de','Einarmiges waagerechtes Rudern am Sitzhebel','Einen Arm ohne Drehung zum Körper ziehen','Gerade vor den getrennten Hebeln sitzen und mit einer Hand den Griff auf Rippenhöhe von oben fassen.','Den Griff waagerecht an die Körperseite ziehen und das Becken mittig halten.','Den Hebel langsam nach vorne bringen und vor dem Wechsel ruhen lassen.','Die freie Hand bleibt am Stützgriff','Unter direkter Aufsicht nur bei stabiler Rumpfhaltung üben und bei Seitverschiebung abbrechen','Den Zug beidarmig vorbereiten','Den einarmigen Zug kurz halten'),
  ('arm','en','Single-arm horizontal seated lever row','Row one arm without turning','Sit square to the independent levers taking one grip at rib height from above.','Pull horizontally to the side of the body keeping the pelvis centered.','Guide the lever forward slowly and rest it before switching sides.','Keep the free hand on the support grip','Use direct supervision with a stable torso and stop if the body shifts sideways','Rehearse with both arms','Pause in the single-arm row'),
  ('vee','de','Vorgebeugtes Rudern am Bodenhebel mit V-Griff','Den Rücken beim Rudern in Vorlage stabilisieren','Über dem Bodenhebel mit weichen Knien aus der Hüfte vorbeugen und den V-Griff mit beiden Händen fassen.','Den Griff zum Bauch ziehen und den langen Rücken im gleichen Winkel halten.','Die Arme langsam öffnen und den Hebel mit gebeugten Knien gesichert ablegen.','Die Ellenbogen ziehen knapp am Rumpf vorbei','Nur unter direkter Aufsicht nach stabilem Hüftknick und sicherer Ablage üben und bei Rundung stoppen','Eine Bruststütze am passenden Gerät nutzen','Den Rückweg bei gleichbleibender Vorlage verlängern'),
  ('vee','en','Bent-over V-grip floor lever row','Stabilize the back during a hinged row','Hinge over the floor lever with knees soft and grasp the V handle in both hands.','Pull the grip toward the abdomen keeping the long back at the same angle.','Open the arms slowly and park the lever securely with bent knees.','Keep the elbows close as they pass the torso','Require direct supervision after a steady hinge and secure set-down and stop if the back rounds','Use chest support on a compatible machine','Take longer to return at a constant lean')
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
SELECT p.id,q.id,IF(q.seed_key='external-dumbbell' AND p.laterality<>'unilateral',2,1)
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
  ('named/chestnut/chestdip-v1.png','21cb80aa47083ff37276eb5e2d77450d7d4f0c9021a471b054c3d5ccfb5fb841',2149,732,'assisted chest dip (kneeling)','0009','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 080e3315-d64f-423b-8fe6-c7f85cadace6

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Brustdip mit Kniehilfe am Gerät
Summary: Die Brust mit leichter Vorneigung belasten
Purpose: Die Brust mit leichter Vorneigung belasten
Setup: Nach gesichertem Aufstieg beide Knie auf das unterstützende Polster setzen und die Griffe neben dem Körper fassen.
Starting position: Nach gesichertem Aufstieg beide Knie auf das unterstützende Polster setzen und die Griffe neben dem Körper fassen.
Ordered execution: 1. Nach gesichertem Aufstieg beide Knie auf das unterstützende Polster setzen und die Griffe neben dem Körper fassen.
2. Den Oberkörper leicht vornehmen und beide Ellenbogen nur ein Stück beugen.
3. Die Griffe wegdrücken und mit dem Polster ruhig nach oben kommen.
Finish and reset: Die Griffe wegdrücken und mit dem Polster ruhig nach oben kommen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Schultergürtel stabil halten; Nur unter direkter Aufsicht mit geübtem Abstieg beginnen und bei Druck vorne an der Schulter stoppen
Quality criteria: Den Schultergürtel stabil halten. Nur unter direkter Aufsicht mit geübtem Abstieg beginnen und bei Druck vorne an der Schulter stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Schultergürtel stabil halten. Mehr Hubhilfe wählen lassen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit geübtem Abstieg beginnen und bei Druck vorne an der Schulter stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit geübtem Abstieg beginnen und bei Druck vorne an der Schulter stoppen.
Fallback: Mehr Hubhilfe wählen lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Chest dip on a kneeling assist machine
Summary: Load the chest with a slight forward lean
Purpose: Load the chest with a slight forward lean
Setup: Mount safely and place both knees on the assist pad with hands on the handles beside the body.
Starting position: Mount safely and place both knees on the assist pad with hands on the handles beside the body.
Ordered execution: 1. Mount safely and place both knees on the assist pad with hands on the handles beside the body.
2. Lean forward a little and bend both elbows through a short range.
3. Press the handles away and rise smoothly with the pad.
Finish and reset: Press the handles away and rise smoothly with the pad.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulder girdle stable; Require direct supervision and a rehearsed dismount and stop for pressure at the front of the shoulder
Quality criteria: Keep the shoulder girdle stable. Require direct supervision and a rehearsed dismount and stop for pressure at the front of the shoulder.
Common mistakes and corrections: Control is lost. → Keep the shoulder girdle stable. Have assistance increased.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision and a rehearsed dismount and stop for pressure at the front of the shoulder.
Prerequisites: Understand the stop signal. Require direct supervision and a rehearsed dismount and stop for pressure at the front of the shoulder.
Fallback: Have assistance increased
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Kneeling on moving counterweight knee pad between parallel handles at waist. Lean a little forward, dip by bending elbows then press up, knees stay supported.'),
  ('named/chestnut/dip-v1.png','9877456848b54d2bfadcc30f0acac289429a928b716883d5ce36deca525fd38f',2172,724,'assisted triceps dip (kneeling)','0019','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8d70e527-099f-41e0-89e0-972d13afa792

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Aufrechter Trizepsdip mit Kniehilfe
Summary: Die Arme bei aufrechtem Rumpf strecken
Purpose: Die Arme bei aufrechtem Rumpf strecken
Setup: Beide Griffe eng am Rumpf fassen und nach gesichertem Einstieg auf dem Entlastungspolster knien.
Starting position: Beide Griffe eng am Rumpf fassen und nach gesichertem Einstieg auf dem Entlastungspolster knien.
Ordered execution: 1. Beide Griffe eng am Rumpf fassen und nach gesichertem Einstieg auf dem Entlastungspolster knien.
2. Mit aufrechtem Brustkorb die Ellenbogen dicht am Körper nach hinten beugen.
3. Mit beiden Händen gleichmäßig drücken und bis vor die volle Streckung hochkommen.
Finish and reset: Mit beiden Händen gleichmäßig drücken und bis vor die volle Streckung hochkommen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie bleiben mittig auf der Hilfe; Nur unter direkter Aufsicht mit kontrolliertem Polsterweg üben und bei Schulterhochzug abbrechen
Quality criteria: Die Knie bleiben mittig auf der Hilfe. Nur unter direkter Aufsicht mit kontrolliertem Polsterweg üben und bei Schulterhochzug abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie bleiben mittig auf der Hilfe. Nur wenige Zentimeter absenken.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit kontrolliertem Polsterweg üben und bei Schulterhochzug abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit kontrolliertem Polsterweg üben und bei Schulterhochzug abbrechen.
Fallback: Nur wenige Zentimeter absenken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Upright triceps dip with knee assistance
Summary: Extend the arms with the torso upright
Purpose: Extend the arms with the torso upright
Setup: Take the handles close to the torso and kneel on the assist pad after a supported entry.
Starting position: Take the handles close to the torso and kneel on the assist pad after a supported entry.
Ordered execution: 1. Take the handles close to the torso and kneel on the assist pad after a supported entry.
2. Keep the chest upright and bend the elbows back close to the body.
3. Press evenly with both hands and rise to just short of full extension.
Finish and reset: Press evenly with both hands and rise to just short of full extension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knees centered on the pad; Use direct supervision and controlled pad travel and stop if the shoulders shrug
Quality criteria: Keep the knees centered on the pad. Use direct supervision and controlled pad travel and stop if the shoulders shrug.
Common mistakes and corrections: Control is lost. → Keep the knees centered on the pad. Lower only a few centimeters.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision and controlled pad travel and stop if the shoulders shrug.
Prerequisites: Understand the stop signal. Use direct supervision and controlled pad travel and stop if the shoulders shrug.
Fallback: Lower only a few centimeters
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Upright body both knees on moving pad. Hands on close waist-high dip bars. Slightly bend elbows back to lower, press up again.'),
  ('named/chestnut/broad-v1.png','3956adc9fd3469935d0e8e788407d05ae37e4ea8ed8ba0ecc4144eb420200baf',2172,724,'assisted wide-grip chest dip (kneeling)','2364','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 51ce6ea4-4890-4cb5-bf0a-98364af954fc

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Brustdip an den äußeren Griffen mit Kniehilfe
Summary: Brustspannung mit etwas mehr Griffweite halten
Purpose: Brustspannung mit etwas mehr Griffweite halten
Setup: Auf dem unterstützten Kniepolster stabilisieren und die äußeren Griffe knapp außerhalb der Schulterbreite umfassen.
Starting position: Auf dem unterstützten Kniepolster stabilisieren und die äußeren Griffe knapp außerhalb der Schulterbreite umfassen.
Ordered execution: 1. Auf dem unterstützten Kniepolster stabilisieren und die äußeren Griffe knapp außerhalb der Schulterbreite umfassen.
2. In geringer Vorneigung nur so weit absenken wie die Unterarme annähernd senkrecht bleiben.
3. Mit beiden Händen gegen die Griffe drücken und langsam zur Ausgangshöhe zurückkehren.
Finish and reset: Mit beiden Händen gegen die Griffe drücken und langsam zur Ausgangshöhe zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben leicht nach hinten gerichtet; Nur unter direkter Aufsicht bei passender Griffweite üben und bei Ziehen im Schultergelenk abbrechen
Quality criteria: Die Ellenbogen bleiben leicht nach hinten gerichtet. Nur unter direkter Aufsicht bei passender Griffweite üben und bei Ziehen im Schultergelenk abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben leicht nach hinten gerichtet. Engere Griffposition nutzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht bei passender Griffweite üben und bei Ziehen im Schultergelenk abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht bei passender Griffweite üben und bei Ziehen im Schultergelenk abbrechen.
Fallback: Engere Griffposition nutzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Outer-handle chest dip with knee assistance
Summary: Maintain chest tension with slightly wider hands
Purpose: Maintain chest tension with slightly wider hands
Setup: Steady both knees on the assist pad and grip the outer handles just beyond shoulder width.
Starting position: Steady both knees on the assist pad and grip the outer handles just beyond shoulder width.
Ordered execution: 1. Steady both knees on the assist pad and grip the outer handles just beyond shoulder width.
2. Lean slightly forward and descend only while the forearms stay nearly vertical.
3. Press against both handles and return slowly to starting height.
Finish and reset: Press against both handles and return slowly to starting height.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Point the elbows slightly back; Require direct supervision and a fitting handle width and stop for pulling at the shoulder joint
Quality criteria: Point the elbows slightly back. Require direct supervision and a fitting handle width and stop for pulling at the shoulder joint.
Common mistakes and corrections: Control is lost. → Point the elbows slightly back. Use the narrower grip.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision and a fitting handle width and stop for pulling at the shoulder joint.
Prerequisites: Understand the stop signal. Require direct supervision and a fitting handle width and stop for pulling at the shoulder joint.
Fallback: Use the narrower grip
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both knees supported on pad between two waist-height dip handles. Hands just wider than shoulders. Shallow dip leaning slightly forward then back up.'),
  ('named/chestnut/neutral-v1.png','9347b9d9882ce18054c9a2b1b94834b08570bf424a9dc8c65275ad598e068b87',2172,724,'assisted parallel close grip pull-up','0015','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d2611dd2-a1da-4d5c-a9c2-2ff9d63cdb5a

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Unterstützter Klimmzug an engen Parallelgriffen
Summary: Mit parallelen Händen aus den Rücken- und Armmuskeln ziehen
Purpose: Mit parallelen Händen aus den Rücken- und Armmuskeln ziehen
Setup: Die engen Parallelgriffe mit einander zugewandten Handflächen fassen und auf dem mitfahrenden Polster knien.
Starting position: Die engen Parallelgriffe mit einander zugewandten Handflächen fassen und auf dem mitfahrenden Polster knien.
Ordered execution: 1. Die engen Parallelgriffe mit einander zugewandten Handflächen fassen und auf dem mitfahrenden Polster knien.
2. Mit ruhigen Beinen die Ellenbogen nach unten führen und den Brustkorb anheben.
3. Die Arme langsam wieder verlängern und die Schultern dabei aktiv führen.
Finish and reset: Die Arme langsam wieder verlängern und die Schultern dabei aktiv führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf zwischen den Armen ausrichten; Nur unter direkter Aufsicht mit sicherem Ein- und Ausstieg üben und bei Griffverlust sofort sichern lassen
Quality criteria: Den Kopf zwischen den Armen ausrichten. Nur unter direkter Aufsicht mit sicherem Ein- und Ausstieg üben und bei Griffverlust sofort sichern lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf zwischen den Armen ausrichten. Die Unterstützung erhöhen lassen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit sicherem Ein- und Ausstieg üben und bei Griffverlust sofort sichern lassen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit sicherem Ein- und Ausstieg üben und bei Griffverlust sofort sichern lassen.
Fallback: Die Unterstützung erhöhen lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Assisted close neutral-grip pull-up
Summary: Pull with the back and arms using parallel hands
Purpose: Pull with the back and arms using parallel hands
Setup: Hold the close parallel handles with palms facing one another and kneel on the moving support pad.
Starting position: Hold the close parallel handles with palms facing one another and kneel on the moving support pad.
Ordered execution: 1. Hold the close parallel handles with palms facing one another and kneel on the moving support pad.
2. Keep the legs still and draw both elbows down to lift the chest.
3. Slowly lengthen the arms again with the shoulders actively controlled.
Finish and reset: Slowly lengthen the arms again with the shoulders actively controlled.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head centered between the arms; Practice under direct supervision with safe entry and exit and get immediate assistance if the grip slips
Quality criteria: Keep the head centered between the arms. Practice under direct supervision with safe entry and exit and get immediate assistance if the grip slips.
Common mistakes and corrections: Control is lost. → Keep the head centered between the arms. Have the assistance increased.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Practice under direct supervision with safe entry and exit and get immediate assistance if the grip slips.
Prerequisites: Understand the stop signal. Practice under direct supervision with safe entry and exit and get immediate assistance if the grip slips.
Fallback: Have the assistance increased
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Kneel on moving knee pad throughout, holding close parallel handles above head. Pull chest up then descend with pad.'),
  ('named/chestnut/lean-v1.png','59e8424fcb03e1c6cbb951cb98deb6e65689b9db192c0bfa63a8d0c4887502d5',2172,724,'assisted pull-up inclined','5ipN0iE','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 372ff1be-3601-4b51-b3d7-2d0e32457b66

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Unterstützter Klimmzug in leichter Rücklage
Summary: Den oberen Rücken bei gleichbleibender Rumpfneigung einsetzen
Purpose: Den oberen Rücken bei gleichbleibender Rumpfneigung einsetzen
Setup: Am dafür ausgelegten Gerät mit unterstützten Knien im Obergriff fassen und den geraden Oberkörper etwas zurücknehmen.
Starting position: Am dafür ausgelegten Gerät mit unterstützten Knien im Obergriff fassen und den geraden Oberkörper etwas zurücknehmen.
Ordered execution: 1. Am dafür ausgelegten Gerät mit unterstützten Knien im Obergriff fassen und den geraden Oberkörper etwas zurücknehmen.
2. Die Ellenbogen in Richtung Rippen ziehen und das Brustbein zu den Griffen anheben.
3. Mit unveränderter Neigung langsam bis zu langen Armen ablassen.
Finish and reset: Mit unveränderter Neigung langsam bis zu langen Armen ablassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Bauch anspannen und die Beine ruhig halten; Nur unter direkter Aufsicht bei freier Zugbahn üben und bei Pendeln anhalten
Quality criteria: Den Bauch anspannen und die Beine ruhig halten. Nur unter direkter Aufsicht bei freier Zugbahn üben und bei Pendeln anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Bauch anspannen und die Beine ruhig halten. Aufrecht mit mehr Hilfe ziehen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht bei freier Zugbahn üben und bei Pendeln anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht bei freier Zugbahn üben und bei Pendeln anhalten.
Fallback: Aufrecht mit mehr Hilfe ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Assisted pull-up with a slight backward lean
Summary: Use the upper back at a constant torso angle
Purpose: Use the upper back at a constant torso angle
Setup: On a compatible machine take an overhand grip with knees supported and lean the straight torso back slightly.
Starting position: On a compatible machine take an overhand grip with knees supported and lean the straight torso back slightly.
Ordered execution: 1. On a compatible machine take an overhand grip with knees supported and lean the straight torso back slightly.
2. Draw the elbows toward the ribs and lift the breastbone toward the handles.
3. Keep the same angle and lower slowly to long arms.
Finish and reset: Keep the same angle and lower slowly to long arms.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Brace the abdomen and keep the legs still; Use direct supervision with a clear path and stop if swinging starts
Quality criteria: Brace the abdomen and keep the legs still. Use direct supervision with a clear path and stop if swinging starts.
Common mistakes and corrections: Control is lost. → Brace the abdomen and keep the legs still. Pull upright with more help.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with a clear path and stop if swinging starts.
Prerequisites: Understand the stop signal. Use direct supervision with a clear path and stop if swinging starts.
Fallback: Pull upright with more help
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Kneeling on moving assist pad, slight backward lean. Overhand wide high handles. Pull up to handles then descend.'),
  ('named/chestnut/stand-v1.png','ed94ac89ab09455221534aa25557890c4e8196f8fae65ed42a226fe8dcdec63d',2172,724,'assisted standing chin-up','1431','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 96625b15-e328-4c36-99f2-8dfc49a1929c

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Klimmzug im Obergriff mit beweglicher Standhilfe
Summary: Aus dem unterstützten Stand gleichmäßig hochziehen
Purpose: Aus dem unterstützten Stand gleichmäßig hochziehen
Setup: An der gesicherten Einstiegshilfe die oberen Griffe im Obergriff fassen und beide Füße auf die mitfahrende Plattform setzen.
Starting position: An der gesicherten Einstiegshilfe die oberen Griffe im Obergriff fassen und beide Füße auf die mitfahrende Plattform setzen.
Ordered execution: 1. An der gesicherten Einstiegshilfe die oberen Griffe im Obergriff fassen und beide Füße auf die mitfahrende Plattform setzen.
2. Den Körper aufrecht mit nach unten ziehenden Ellenbogen anheben und beide Füße ruhig lassen.
3. Mit der Plattform kontrolliert sinken und Spannung in den Schultern halten.
Finish and reset: Mit der Plattform kontrolliert sinken und Spannung in den Schultern halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Nicht mit den Beinen abspringen; Nur unter direkter Aufsicht nach geübter Plattformübernahme beginnen und bei Kippen abbrechen
Quality criteria: Nicht mit den Beinen abspringen. Nur unter direkter Aufsicht nach geübter Plattformübernahme beginnen und bei Kippen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Nicht mit den Beinen abspringen. Die Hubhilfe verstärken lassen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach geübter Plattformübernahme beginnen und bei Kippen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach geübter Plattformübernahme beginnen und bei Kippen abbrechen.
Fallback: Die Hubhilfe verstärken lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhand pull-up with a moving foot platform
Summary: Pull up evenly from a supported stand
Purpose: Pull up evenly from a supported stand
Setup: From the secured entry step take the high handles with palms forward and place both feet on the moving platform.
Starting position: From the secured entry step take the high handles with palms forward and place both feet on the moving platform.
Ordered execution: 1. From the secured entry step take the high handles with palms forward and place both feet on the moving platform.
2. Lift the upright body by drawing the elbows down with both feet still.
3. Descend under control with the platform and maintain shoulder tension.
Finish and reset: Descend under control with the platform and maintain shoulder tension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Avoid jumping with the legs; Require direct supervision and practice taking control of the platform first and stop if it tilts
Quality criteria: Avoid jumping with the legs. Require direct supervision and practice taking control of the platform first and stop if it tilts.
Common mistakes and corrections: Control is lost. → Avoid jumping with the legs. Have more assistance set.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision and practice taking control of the platform first and stop if it tilts.
Prerequisites: Understand the stop signal. Require direct supervision and practice taking control of the platform first and stop if it tilts.
Fallback: Have more assistance set
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing both feet together on moving platform of pull-up machine. Arms long overhead. Pull up toward high handles then lower with platform.'),
  ('named/chestnut/alternate-v1.png','c0e1228579b1f578a191040b6edbab622141b95b036bc31b722856ecb9bbeff4',2172,724,'lever alternate leg press','2287','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: bd054d4e-047d-43c9-836e-f688b1f92cd7

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Wechseldruck an der geteilten Beinpresse
Summary: Beide Beine einzeln im Wechsel strecken
Purpose: Beide Beine einzeln im Wechsel strecken
Setup: Den Rücken anlehnen und beide Füße auf die unabhängig gelagerten Druckplatten setzen.
Starting position: Den Rücken anlehnen und beide Füße auf die unabhängig gelagerten Druckplatten setzen.
Ordered execution: 1. Den Rücken anlehnen und beide Füße auf die unabhängig gelagerten Druckplatten setzen.
2. Eine Platte mit dem ganzen Fuß wegdrücken und das Knie weich lassen.
3. Die Platte langsam zurückführen und erst bei ruhigem Becken die Seite wechseln.
Finish and reset: Die Platte langsam zurückführen und erst bei ruhigem Becken die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das wartende Bein bleibt auf seiner Platte; Nur unter direkter Aufsicht an getrennten Hebeln üben und bei Beckenverdrehung abbrechen
Quality criteria: Das wartende Bein bleibt auf seiner Platte. Nur unter direkter Aufsicht an getrennten Hebeln üben und bei Beckenverdrehung abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Das wartende Bein bleibt auf seiner Platte. Mit beiden Beinen zugleich drücken.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht an getrennten Hebeln üben und bei Beckenverdrehung abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht an getrennten Hebeln üben und bei Beckenverdrehung abbrechen.
Fallback: Mit beiden Beinen zugleich drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating split-platform leg press
Summary: Extend each leg in turn
Purpose: Extend each leg in turn
Setup: Support the back and place both feet on the independently moving pressure plates.
Starting position: Support the back and place both feet on the independently moving pressure plates.
Ordered execution: 1. Support the back and place both feet on the independently moving pressure plates.
2. Press one plate away through the whole foot keeping the knee soft.
3. Bring the plate back slowly and change sides only with a steady pelvis.
Finish and reset: Bring the plate back slowly and change sides only with a steady pelvis.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the waiting leg on its own plate; Require direct supervision with independent levers and stop if the pelvis twists
Quality criteria: Rest the waiting leg on its own plate. Require direct supervision with independent levers and stop if the pelvis twists.
Common mistakes and corrections: Control is lost. → Rest the waiting leg on its own plate. Press with both legs together.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision with independent levers and stop if the pelvis twists.
Prerequisites: Understand the stop signal. Require direct supervision with independent levers and stop if the pelvis twists.
Fallback: Press with both legs together
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on horizontal leg press with two independent footplates. Both knees bent then one leg presses straight, then back.'),
  ('named/chestnut/press-v1.png','cf718124cf8c757c4eb4d40a07948a3f8f547d30695bbea62c1a049456db5197',2172,724,'lever deadlift','0578','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b661c5d6-1eb9-4031-9b52-7c5bd560ec45

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Beidbeinige Hüftstreckung an der Hebelbeinpresse
Summary: Mit stabilem Becken aus Hüfte und Knien drücken
Purpose: Mit stabilem Becken aus Hüfte und Knien drücken
Setup: Mit angelehntem Rücken und aufliegendem Becken beide Füße hüftbreit auf die Platte der Hebelpresse stellen.
Starting position: Mit angelehntem Rücken und aufliegendem Becken beide Füße hüftbreit auf die Platte der Hebelpresse stellen.
Ordered execution: 1. Mit angelehntem Rücken und aufliegendem Becken beide Füße hüftbreit auf die Platte der Hebelpresse stellen.
2. Durch die ganzen Füße drücken und Hüfte sowie Knie gemeinsam öffnen.
3. Kurz vor voller Streckung umkehren und die Platte ohne Beckenrollen heranlassen.
Finish and reset: Kurz vor voller Streckung umkehren und die Platte ohne Beckenrollen heranlassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Fersen bleiben in Kontakt; Unter direkter Aufsicht mit passender Sitztiefe arbeiten und bei abhebendem Rücken stoppen
Quality criteria: Die Fersen bleiben in Kontakt. Unter direkter Aufsicht mit passender Sitztiefe arbeiten und bei abhebendem Rücken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Fersen bleiben in Kontakt. Den Startwinkel der Knie vergrößern.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit passender Sitztiefe arbeiten und bei abhebendem Rücken stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit passender Sitztiefe arbeiten und bei abhebendem Rücken stoppen.
Fallback: Den Startwinkel der Knie vergrößern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-leg hip extension on a lever leg press
Summary: Press through the hips and knees with the pelvis steady
Purpose: Press through the hips and knees with the pelvis steady
Setup: Support the back and pelvis and set both feet hip-width apart on the lever press platform.
Starting position: Support the back and pelvis and set both feet hip-width apart on the lever press platform.
Ordered execution: 1. Support the back and pelvis and set both feet hip-width apart on the lever press platform.
2. Press through both whole feet to open the hips and knees together.
3. Reverse just before full extension and allow the plate back without rolling the pelvis.
Finish and reset: Reverse just before full extension and allow the plate back without rolling the pelvis.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain heel contact; Work under direct supervision with a fitted seat depth and stop if the back lifts away
Quality criteria: Maintain heel contact. Work under direct supervision with a fitted seat depth and stop if the back lifts away.
Common mistakes and corrections: Control is lost. → Maintain heel contact. Start with less knee bend.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Work under direct supervision with a fitted seat depth and stop if the back lifts away.
Prerequisites: Understand the stop signal. Work under direct supervision with a fitted seat depth and stop if the back lifts away.
Fallback: Start with less knee bend
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated leg press, both feet on large plate, both knees bent then press out together, then bend.'),
  ('named/chestnut/single-v1.png','f53bf87e9d9ad67b8da78ef1b1382cb5e596bdd321a836b1bcf94f5a0be0cfd6',2172,724,'lever horizontal one leg press','2611','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b6dcb5c5-8f80-4e8a-b4c6-ce41327f044c

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Einbeinige horizontale Hebelbeinpresse
Summary: Ein Bein bei ruhiger Hüfte horizontal wegdrücken
Purpose: Ein Bein bei ruhiger Hüfte horizontal wegdrücken
Setup: Am für Einzeldruck zugelassenen Gerät einen Fuß mittig vor der Hüfte platzieren und den anderen sicher abstellen.
Starting position: Am für Einzeldruck zugelassenen Gerät einen Fuß mittig vor der Hüfte platzieren und den anderen sicher abstellen.
Ordered execution: 1. Am für Einzeldruck zugelassenen Gerät einen Fuß mittig vor der Hüfte platzieren und den anderen sicher abstellen.
2. Mit angelegtem Becken die Fußplatte waagerecht vom Körper wegdrücken und das Knie leicht gebeugt lassen.
3. Langsam zum Ausgangswinkel zurückkehren und die Last vor dem Seitenwechsel absetzen.
Finish and reset: Langsam zum Ausgangswinkel zurückkehren und die Last vor dem Seitenwechsel absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Kniescheibe zeigt in Richtung Fußspitze; Nur unter direkter Aufsicht nach stabilem beidbeinigem Druck beginnen und bei einseitigem Kippen abbrechen
Quality criteria: Die Kniescheibe zeigt in Richtung Fußspitze. Nur unter direkter Aufsicht nach stabilem beidbeinigem Druck beginnen und bei einseitigem Kippen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Kniescheibe zeigt in Richtung Fußspitze. Beide Füße auf die Platte setzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem beidbeinigem Druck beginnen und bei einseitigem Kippen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem beidbeinigem Druck beginnen und bei einseitigem Kippen abbrechen.
Fallback: Beide Füße auf die Platte setzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-leg horizontal lever press
Summary: Press horizontally with one leg while keeping the hips still
Purpose: Press horizontally with one leg while keeping the hips still
Setup: On a machine rated for single-leg work place one foot in line with its hip and rest the other securely.
Starting position: On a machine rated for single-leg work place one foot in line with its hip and rest the other securely.
Ordered execution: 1. On a machine rated for single-leg work place one foot in line with its hip and rest the other securely.
2. Keep the pelvis supported and press the platform horizontally away leaving the knee slightly bent.
3. Return slowly to the starting angle and settle the load before switching sides.
Finish and reset: Return slowly to the starting angle and settle the load before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track the kneecap toward the toes; Require direct supervision after steady two-leg presses and stop if one hip tips
Quality criteria: Track the kneecap toward the toes. Require direct supervision after steady two-leg presses and stop if one hip tips.
Common mistakes and corrections: Control is lost. → Track the kneecap toward the toes. Place both feet on the plate.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision after steady two-leg presses and stop if one hip tips.
Prerequisites: Understand the stop signal. Require direct supervision after steady two-leg presses and stop if one hip tips.
Fallback: Place both feet on the plate
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated single-leg press, one foot on pressure plate other resting below. Press horizontal then bend working knee.'),
  ('named/chestnut/kneel-v2.png','49f6b929fd8e4b5a71da704794ae4a4d5bd49e93d0e108a02ec1420f8bb334e8',2172,724,'lever kneeling leg curl','0582','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 70499804-743e-4739-96aa-9f6bf9040859

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Waden / Calves

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einseitiges Beinbeugen am Kniegerät
Summary: Die Ferse bei gestütztem Oberkörper anheben
Purpose: Die Ferse bei gestütztem Oberkörper anheben
Setup: Ein Knie auflegen und am freien Bein die Rolle oberhalb der Ferse mit passender Knieachse einstellen lassen.
Starting position: Ein Knie auflegen und am freien Bein die Rolle oberhalb der Ferse mit passender Knieachse einstellen lassen.
Ordered execution: 1. Ein Knie auflegen und am freien Bein die Rolle oberhalb der Ferse mit passender Knieachse einstellen lassen.
2. Die Unterarme aufstützen und die freie Ferse durch Beugen des Knies Richtung Gesäß führen.
3. Die Rolle langsam nach unten begleiten und vor dem Wechsel ganz ablegen.
Finish and reset: Die Rolle langsam nach unten begleiten und vor dem Wechsel ganz ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüften bleiben auf gleicher Höhe; Nur unter direkter Aufsicht mit sicherer Knieauflage üben und bei Druck im Knie stoppen
Quality criteria: Die Hüften bleiben auf gleicher Höhe. Nur unter direkter Aufsicht mit sicherer Knieauflage üben und bei Druck im Knie stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüften bleiben auf gleicher Höhe. Die Ferse weniger weit anheben.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit sicherer Knieauflage üben und bei Druck im Knie stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit sicherer Knieauflage üben und bei Druck im Knie stoppen.
Fallback: Die Ferse weniger weit anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-leg kneeling machine curl
Summary: Raise one heel with the upper body supported
Purpose: Raise one heel with the upper body supported
Setup: Rest one knee on the pad and have the roller set above the other heel with the knee aligned to the pivot.
Starting position: Rest one knee on the pad and have the roller set above the other heel with the knee aligned to the pivot.
Ordered execution: 1. Rest one knee on the pad and have the roller set above the other heel with the knee aligned to the pivot.
2. Brace the forearms and bend the working knee to bring the heel toward the buttocks.
3. Guide the roller down slowly and rest it fully before changing sides.
Finish and reset: Guide the roller down slowly and rest it fully before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the hips level; Require direct supervision with a stable knee pad and stop for knee pressure
Quality criteria: Keep the hips level. Require direct supervision with a stable knee pad and stop for knee pressure.
Common mistakes and corrections: Control is lost. → Keep the hips level. Raise the heel less.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision with a stable knee pad and stop for knee pressure.
Prerequisites: Understand the stop signal. Require direct supervision with a stable knee pad and stop for knee pressure.
Fallback: Raise the heel less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Rest left knee and forearms on machine. Right calf touches roller above heel. Bend right knee lifting roller then lower. Ensure the working leg ALWAYS has the same ankle roller resting against the back of the lower calf, attached to a proper moving lever throughout all three panels. The other knee rests on the padded seat.'),
  ('named/chestnut/extend-v1.png','949a25b3511c2309ffb788d36fea2dbf76868112c579a5537010f838b9db8aea',2149,732,'lever leg extension','0585','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: af39b450-0b94-460a-896e-9bdfffa8f786

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps

Movement patterns: Drücken / Push

German exercise reference
Name: Beidbeiniges Strecken am Kniestrecker
Summary: Die Vorderseite beider Oberschenkel kräftigen
Purpose: Die Vorderseite beider Oberschenkel kräftigen
Setup: Die Kniegelenke an der Drehachse ausrichten und die vordere Rolle oberhalb der Fußgelenke einstellen lassen.
Starting position: Die Kniegelenke an der Drehachse ausrichten und die vordere Rolle oberhalb der Fußgelenke einstellen lassen.
Ordered execution: 1. Die Kniegelenke an der Drehachse ausrichten und die vordere Rolle oberhalb der Fußgelenke einstellen lassen.
2. Mit angelehntem Rücken beide Unterschenkel gleichmäßig gegen die Rolle anheben.
3. Kurz vor der Endstreckung die Bewegung wenden und die Füße kontrolliert absenken.
Finish and reset: Kurz vor der Endstreckung die Bewegung wenden und die Füße kontrolliert absenken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberschenkel bleiben auf der Sitzfläche; Nur unter direkter Aufsicht bei stimmiger Achse und leichter Last üben und bei Knieschmerz stoppen
Quality criteria: Die Oberschenkel bleiben auf der Sitzfläche. Nur unter direkter Aufsicht bei stimmiger Achse und leichter Last üben und bei Knieschmerz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberschenkel bleiben auf der Sitzfläche. Den schmerzfreien Bewegungsbogen verkleinern.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht bei stimmiger Achse und leichter Last üben und bei Knieschmerz stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht bei stimmiger Achse und leichter Last üben und bei Knieschmerz stoppen.
Fallback: Den schmerzfreien Bewegungsbogen verkleinern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-leg machine knee extension
Summary: Strengthen the front of both thighs
Purpose: Strengthen the front of both thighs
Setup: Align the knees with the pivot and have the front roller positioned above the ankles.
Starting position: Align the knees with the pivot and have the front roller positioned above the ankles.
Ordered execution: 1. Align the knees with the pivot and have the front roller positioned above the ankles.
2. With the back supported lift both lower legs evenly against the roller.
3. Reverse just short of full extension and lower the feet under control.
Finish and reset: Reverse just short of full extension and lower the feet under control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the thighs on the seat; Use direct supervision with aligned joints and a light load and stop for knee pain
Quality criteria: Keep the thighs on the seat. Use direct supervision with aligned joints and a light load and stop for knee pain.
Common mistakes and corrections: Control is lost. → Keep the thighs on the seat. Reduce the comfortable arc.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with aligned joints and a light load and stop for knee pain.
Prerequisites: Understand the stop signal. Use direct supervision with aligned joints and a light load and stop for knee pain.
Fallback: Reduce the comfortable arc
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated leg extension, pad across front of both lower shins. Feet hanging, extend to near horizontal then lower.'),
  ('named/chestnut/prone-v1.png','2980894e5aab925670823ab9af6fb34aee124b1d07e796ccf43ab9871dac4148',2172,724,'lever lying leg curl','0586','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: dcacf50d-546e-41bb-a644-31d0adff7e6e

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Waden / Calves

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidbeiniger Beinbeuger in Bauchlage
Summary: Die Oberschenkelrückseite bei aufliegender Hüfte einsetzen
Purpose: Die Oberschenkelrückseite bei aufliegender Hüfte einsetzen
Setup: Bäuchlings auf das Gerät legen und beide Knie an der Drehachse sowie die Rolle oberhalb der Fersen ausrichten.
Starting position: Bäuchlings auf das Gerät legen und beide Knie an der Drehachse sowie die Rolle oberhalb der Fersen ausrichten.
Ordered execution: 1. Bäuchlings auf das Gerät legen und beide Knie an der Drehachse sowie die Rolle oberhalb der Fersen ausrichten.
2. Die Griffe halten und beide Fersen mit ruhigem Becken zum Gesäß führen.
3. Mit Kontakt zur Auflage die Unterschenkel langsam wieder absenken.
Finish and reset: Mit Kontakt zur Auflage die Unterschenkel langsam wieder absenken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf in Verlängerung der Wirbelsäule lassen; Nur unter direkter Aufsicht nach Polsteranpassung üben und bei Abheben der Hüfte stoppen
Quality criteria: Den Kopf in Verlängerung der Wirbelsäule lassen. Nur unter direkter Aufsicht nach Polsteranpassung üben und bei Abheben der Hüfte stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf in Verlängerung der Wirbelsäule lassen. Die Knie weniger beugen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach Polsteranpassung üben und bei Abheben der Hüfte stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach Polsteranpassung üben und bei Abheben der Hüfte stoppen.
Fallback: Die Knie weniger beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-leg prone machine curl
Summary: Work the hamstrings with the hips supported
Purpose: Work the hamstrings with the hips supported
Setup: Lie face down on the machine with both knees at the pivot and the roller above the heels.
Starting position: Lie face down on the machine with both knees at the pivot and the roller above the heels.
Ordered execution: 1. Lie face down on the machine with both knees at the pivot and the roller above the heels.
2. Hold the handles and bend both knees to draw the heels toward the buttocks with the pelvis still.
3. Maintain pad contact as the lower legs descend slowly.
Finish and reset: Maintain pad contact as the lower legs descend slowly.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head in line with the spine; Require direct supervision after pad adjustment and stop if the hips lift
Quality criteria: Keep the head in line with the spine. Require direct supervision after pad adjustment and stop if the hips lift.
Common mistakes and corrections: Control is lost. → Keep the head in line with the spine. Use less knee bend.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision after pad adjustment and stop if the hips lift.
Prerequisites: Understand the stop signal. Require direct supervision after pad adjustment and stop if the hips lift.
Fallback: Use less knee bend
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying face down on padded leg curl machine, roller across backs of ankles. Legs straight, bend knees raising heels, lower legs again.'),
  ('named/chestnut/curl-v1.png','58f67ed86ac89c56784e9cea58acedd97e0e90b886db4508db6e3bd34f3f6b33',2172,724,'lever seated leg curl','0599','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d221985a-1fcf-4c93-8f5b-3da17322881f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Waden / Calves

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidbeiniger Beinbeuger mit Oberschenkelpolster im Sitz
Summary: Die Knie im Sitzen gegen den Hebel beugen
Purpose: Die Knie im Sitzen gegen den Hebel beugen
Setup: Mit Knien an der Drehachse sitzen und die hintere Rolle über den Fersen sowie die Oberschenkelauflage anpassen lassen.
Starting position: Mit Knien an der Drehachse sitzen und die hintere Rolle über den Fersen sowie die Oberschenkelauflage anpassen lassen.
Ordered execution: 1. Mit Knien an der Drehachse sitzen und die hintere Rolle über den Fersen sowie die Oberschenkelauflage anpassen lassen.
2. Die Fersen unter den Sitz ziehen und dabei den Rücken angelehnt lassen.
3. Den Hebel bremsen und die Beine ohne Einrasten nach vorne zurückführen.
Finish and reset: Den Hebel bremsen und die Beine ohne Einrasten nach vorne zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie bleiben parallel; Nur unter direkter Aufsicht nach Kontrolle der Polster üben und bei verrutschender Auflage anhalten
Quality criteria: Die Knie bleiben parallel. Nur unter direkter Aufsicht nach Kontrolle der Polster üben und bei verrutschender Auflage anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie bleiben parallel. Den Zugweg verkürzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach Kontrolle der Polster üben und bei verrutschender Auflage anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach Kontrolle der Polster üben und bei verrutschender Auflage anhalten.
Fallback: Den Zugweg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated two-leg curl with thigh restraint
Summary: Bend both knees against the lever while seated
Purpose: Bend both knees against the lever while seated
Setup: Sit with knees at the pivot and have the rear roller above the heels and the thigh restraint fitted.
Starting position: Sit with knees at the pivot and have the rear roller above the heels and the thigh restraint fitted.
Ordered execution: 1. Sit with knees at the pivot and have the rear roller above the heels and the thigh restraint fitted.
2. Draw both heels under the seat while keeping the back against its support.
3. Brake the lever and return the legs forward without locking the knees.
Finish and reset: Brake the lever and return the legs forward without locking the knees.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knees parallel; Use direct supervision after checking the pads and stop if the restraint shifts
Quality criteria: Keep the knees parallel. Use direct supervision after checking the pads and stop if the restraint shifts.
Common mistakes and corrections: Control is lost. → Keep the knees parallel. Shorten the pull.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision after checking the pads and stop if the restraint shifts.
Prerequisites: Understand the stop signal. Use direct supervision after checking the pads and stop if the restraint shifts.
Fallback: Shorten the pull
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated upright, thigh pad and roller behind ankles, heels out in front then curl down beneath seat and return.'),
  ('named/chestnut/out-v1.png','6d318fc5f92f35f162ebc2b9137778c9db4d424fec4eed02197374d2715912ab',2172,724,'lever seated hip abduction','0597','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d75b9864-84e7-45f5-8557-5cd66af2cc60

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Hüfte / Hips

Movement patterns: Drücken / Push

German exercise reference
Name: Hüftabduktion im Sitz an der Hebelmaschine
Summary: Die seitliche Gesäßmuskulatur ansteuern
Purpose: Die seitliche Gesäßmuskulatur ansteuern
Setup: Den Rücken anlegen und die Außenseiten der Oberschenkel knapp oberhalb der Knie an die Polster legen.
Starting position: Den Rücken anlegen und die Außenseiten der Oberschenkel knapp oberhalb der Knie an die Polster legen.
Ordered execution: 1. Den Rücken anlegen und die Außenseiten der Oberschenkel knapp oberhalb der Knie an die Polster legen.
2. Beide Beine langsam nach außen öffnen und die Füße auf ihren Stützen mitführen.
3. Den Widerstand nach innen bremsen und vor dem Zusammenschlagen der Polster stoppen.
Finish and reset: Den Widerstand nach innen bremsen und vor dem Zusammenschlagen der Polster stoppen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Sitzbeinhöcker tragen gleich viel Gewicht; Unter direkter Aufsicht nach Kontrolle des Startwinkels üben und bei Hüftklemmen abbrechen
Quality criteria: Beide Sitzbeinhöcker tragen gleich viel Gewicht. Unter direkter Aufsicht nach Kontrolle des Startwinkels üben und bei Hüftklemmen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Sitzbeinhöcker tragen gleich viel Gewicht. Nur wenig öffnen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nach Kontrolle des Startwinkels üben und bei Hüftklemmen abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nach Kontrolle des Startwinkels üben und bei Hüftklemmen abbrechen.
Fallback: Nur wenig öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated lever hip abduction
Summary: Engage the outer gluteal muscles
Purpose: Engage the outer gluteal muscles
Setup: Lean on the backrest with the outside of each thigh against a pad just above the knee.
Starting position: Lean on the backrest with the outside of each thigh against a pad just above the knee.
Ordered execution: 1. Lean on the backrest with the outside of each thigh against a pad just above the knee.
2. Slowly open both legs outward letting the feet follow on their rests.
3. Resist the inward pull and stop before the pads meet.
Finish and reset: Resist the inward pull and stop before the pads meet.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep weight even across both sitting bones; Use direct supervision with the starting angle checked and stop if the hip pinches
Quality criteria: Keep weight even across both sitting bones. Use direct supervision with the starting angle checked and stop if the hip pinches.
Common mistakes and corrections: Control is lost. → Keep weight even across both sitting bones. Open just a little.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with the starting angle checked and stop if the hip pinches.
Prerequisites: Understand the stop signal. Use direct supervision with the starting angle checked and stop if the hip pinches.
Fallback: Open just a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view seated thigh abduction machine. Pads outside thighs. Knees close then spread then close.'),
  ('named/chestnut/in-v1.png','95a56d4565472b88fa7372cd3b7af63e3a8e0916ea3265d4d78f505e564caaeb',2172,724,'lever seated hip adduction','0598','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5004f3b9-981c-40bf-86e9-4afc642150ef

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Adduktoren / Adductors, secondary: Hüfte / Hips

Movement patterns: Ziehen / Pull

German exercise reference
Name: Hüftadduktion im Sitz an der Hebelmaschine
Summary: Die Innenseiten der Oberschenkel kräftigen
Purpose: Die Innenseiten der Oberschenkel kräftigen
Setup: Mit bequem geöffneten Beinen sitzen und die Polster an den inneren Oberschenkeln über den Knien anlegen.
Starting position: Mit bequem geöffneten Beinen sitzen und die Polster an den inneren Oberschenkeln über den Knien anlegen.
Ordered execution: 1. Mit bequem geöffneten Beinen sitzen und die Polster an den inneren Oberschenkeln über den Knien anlegen.
2. Die Beine gleichmäßig zur Mitte führen und die Fußstützen mitbewegen.
3. Die Polster langsam bis zur eingestellten Ausgangsweite zurückgleiten lassen.
Finish and reset: Die Polster langsam bis zur eingestellten Ausgangsweite zurückgleiten lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt hinten am Sitz; Nur unter direkter Aufsicht mit kleiner Ausgangsweite beginnen und bei Leistenziehen anhalten
Quality criteria: Das Becken bleibt hinten am Sitz. Nur unter direkter Aufsicht mit kleiner Ausgangsweite beginnen und bei Leistenziehen anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt hinten am Sitz. Den Öffnungswinkel reduzieren.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit kleiner Ausgangsweite beginnen und bei Leistenziehen anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit kleiner Ausgangsweite beginnen und bei Leistenziehen anhalten.
Fallback: Den Öffnungswinkel reduzieren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated lever hip adduction
Summary: Strengthen the inner thighs
Purpose: Strengthen the inner thighs
Setup: Sit with the legs comfortably apart and the pads against the inner thighs above the knees.
Starting position: Sit with the legs comfortably apart and the pads against the inner thighs above the knees.
Ordered execution: 1. Sit with the legs comfortably apart and the pads against the inner thighs above the knees.
2. Bring both legs evenly toward the center letting the footrests move with them.
3. Guide the pads slowly back to the preset starting width.
Finish and reset: Guide the pads slowly back to the preset starting width.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis at the back of the seat; Start under direct supervision with a small opening and stop for pulling in the groin
Quality criteria: Keep the pelvis at the back of the seat. Start under direct supervision with a small opening and stop for pulling in the groin.
Common mistakes and corrections: Control is lost. → Keep the pelvis at the back of the seat. Reduce the opening angle.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Start under direct supervision with a small opening and stop for pulling in the groin.
Prerequisites: Understand the stop signal. Start under direct supervision with a small opening and stop for pulling in the groin.
Fallback: Reduce the opening angle
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view seated thigh adduction machine. Pads inside thighs. Knees apart then together then apart.'),
  ('named/chestnut/kick-v1.png','2dff3c10c1a4b09d8361043e6a81536cf7bf4f6a79f0833b5113d9a85bfedb6d',2172,724,'lever hip extension v. 2','2286','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f31f8bca-9ebe-4be1-b8ed-3b7ec0f1992c

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Hüftbeuge / Hinge, Drücken / Push

German exercise reference
Name: Einbeinige Hüftstreckung am Gesäßhebel
Summary: Das Gesäß bei festem Oberkörper einsetzen
Purpose: Das Gesäß bei festem Oberkörper einsetzen
Setup: Am Gerät mit Bruststütze den Standfuß sichern und den anderen Fuß auf die bewegliche Druckfläche setzen.
Starting position: Am Gerät mit Bruststütze den Standfuß sichern und den anderen Fuß auf die bewegliche Druckfläche setzen.
Ordered execution: 1. Am Gerät mit Bruststütze den Standfuß sichern und den anderen Fuß auf die bewegliche Druckfläche setzen.
2. Das Bein mit leicht gebeugtem Knie ein kurzes Stück nach hinten drücken.
3. Das Pedal gebremst nach vorne führen und vor dem Wechsel ruhig abstellen.
Finish and reset: Das Pedal gebremst nach vorne führen und vor dem Wechsel ruhig abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Vorderseite des Beckens bleibt ausgerichtet; Nur unter direkter Aufsicht mit passender Stütze üben und bei Ausweichen im Rücken abbrechen
Quality criteria: Die Vorderseite des Beckens bleibt ausgerichtet. Nur unter direkter Aufsicht mit passender Stütze üben und bei Ausweichen im Rücken abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Vorderseite des Beckens bleibt ausgerichtet. Das Bein nur bis unter die Hüfte führen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit passender Stütze üben und bei Ausweichen im Rücken abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit passender Stütze üben und bei Ausweichen im Rücken abbrechen.
Fallback: Das Bein nur bis unter die Hüfte führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-leg hip extension on a glute lever
Summary: Work the glutes with a stable upper body
Purpose: Work the glutes with a stable upper body
Setup: On a chest-supported machine steady the stance foot and place the other foot on the moving pedal.
Starting position: On a chest-supported machine steady the stance foot and place the other foot on the moving pedal.
Ordered execution: 1. On a chest-supported machine steady the stance foot and place the other foot on the moving pedal.
2. Press the leg a short distance back with the knee slightly bent.
3. Brake the pedal forward and bring it to rest before switching sides.
Finish and reset: Brake the pedal forward and bring it to rest before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the front of the pelvis square; Require direct supervision with a fitted support and stop for compensatory back movement
Quality criteria: Keep the front of the pelvis square. Require direct supervision with a fitted support and stop for compensatory back movement.
Common mistakes and corrections: Control is lost. → Keep the front of the pelvis square. Press only to directly below the hip.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision with a fitted support and stop for compensatory back movement.
Prerequisites: Understand the stop signal. Require direct supervision with a fitted support and stop for compensatory back movement.
Fallback: Press only to directly below the hip
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Chest supported standing glute kickback machine, press one foot back on lever pedal, return.'),
  ('named/chestnut/reverse-v1.png','aaeaf4bf3117dc5b936ef93ecff2eb5f10444fbf97b823bf3e64a1090d38c630',2172,724,'lever reverse hyperextension','0593','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d366e3f5-4da3-4d25-96e9-a6b4699b44ec

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Beidbeiniges Hüftstrecken in Bauchlage am Pendelgerät
Summary: Die Beine aus der Hüfte ohne Schwung anheben
Purpose: Die Beine aus der Hüfte ohne Schwung anheben
Setup: Den Oberkörper bis zum Becken bäuchlings auf das Polster legen und mit gesicherten Füßen die Haltegriffe umfassen.
Starting position: Den Oberkörper bis zum Becken bäuchlings auf das Polster legen und mit gesicherten Füßen die Haltegriffe umfassen.
Ordered execution: 1. Den Oberkörper bis zum Becken bäuchlings auf das Polster legen und mit gesicherten Füßen die Haltegriffe umfassen.
2. Beide Beine aus der Hüfte nur wenig anheben und unterhalb der Rumpflinie bleiben.
3. Die Beine mit dem Hebel langsam zurückführen und das Pendel zum Stillstand bringen.
Finish and reset: Die Beine mit dem Hebel langsam zurückführen und das Pendel zum Stillstand bringen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Bauch bleibt auf der Auflage; Nur unter direkter Aufsicht mit passender Fußsicherung beginnen und bei Schwung oder Rückendruck stoppen
Quality criteria: Der Bauch bleibt auf der Auflage. Nur unter direkter Aufsicht mit passender Fußsicherung beginnen und bei Schwung oder Rückendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Bauch bleibt auf der Auflage. Nur einen kleinen Teil des Hebelwegs nutzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit passender Fußsicherung beginnen und bei Schwung oder Rückendruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit passender Fußsicherung beginnen und bei Schwung oder Rückendruck stoppen.
Fallback: Nur einen kleinen Teil des Hebelwegs nutzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Prone two-leg hip extension on a pendulum machine
Summary: Lift the legs from the hips without momentum
Purpose: Lift the legs from the hips without momentum
Setup: Lie face down supported from chest to pelvis with feet secured and grasp the fixed handles.
Starting position: Lie face down supported from chest to pelvis with feet secured and grasp the fixed handles.
Ordered execution: 1. Lie face down supported from chest to pelvis with feet secured and grasp the fixed handles.
2. Lift both legs a little from the hips keeping them below the line of the torso.
3. Lower the legs slowly with the lever and bring the pendulum to rest.
Finish and reset: Lower the legs slowly with the lever and bring the pendulum to rest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep abdominal contact with the pad; Use direct supervision with a fitted foot restraint and stop for swinging or back pressure
Quality criteria: Keep abdominal contact with the pad. Use direct supervision with a fitted foot restraint and stop for swinging or back pressure.
Common mistakes and corrections: Control is lost. → Keep abdominal contact with the pad. Use only a small portion of the lever travel.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with a fitted foot restraint and stop for swinging or back pressure.
Prerequisites: Understand the stop signal. Use direct supervision with a fitted foot restraint and stop for swinging or back pressure.
Fallback: Use only a small portion of the lever travel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lie face down chest and pelvis on high pad, hands gripping front handles, legs hanging down, lift both legs a little backward below horizontal then lower.'),
  ('named/chestnut/back-v1.png','dca454d8b20c8bede13ca11b2e9019e46713c490afd95b852deb7c36aecb270e',2149,732,'lever back extension','0573','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 28337962-128e-451f-8630-8616aaa90435

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Unterer Rücken / Lower Back, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Rückenstrecken im Sitz bis zur Aufrechten
Summary: Die Rückenstrecker beim Aufrichten kräftigen
Purpose: Die Rückenstrecker beim Aufrichten kräftigen
Setup: Füße und Becken sichern und das Rückenpolster in geringer Vorlage am oberen Rücken anlegen lassen.
Starting position: Füße und Becken sichern und das Rückenpolster in geringer Vorlage am oberen Rücken anlegen lassen.
Ordered execution: 1. Füße und Becken sichern und das Rückenpolster in geringer Vorlage am oberen Rücken anlegen lassen.
2. Mit Spannung im Bauch gegen das Polster bis zum aufrechten Sitz drücken.
3. Das Polster in die leichte Vorlage begleiten und den Widerstand bremsen.
Finish and reset: Das Polster in die leichte Vorlage begleiten und den Widerstand bremsen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Bewegung endet über dem Becken; Nur unter direkter Aufsicht bei sicherem Beckengurt üben und bei Druck im unteren Rücken anhalten
Quality criteria: Die Bewegung endet über dem Becken. Nur unter direkter Aufsicht bei sicherem Beckengurt üben und bei Druck im unteren Rücken anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Bewegung endet über dem Becken. Näher an der Aufrechten beginnen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht bei sicherem Beckengurt üben und bei Druck im unteren Rücken anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht bei sicherem Beckengurt üben und bei Druck im unteren Rücken anhalten.
Fallback: Näher an der Aufrechten beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated machine back extension to upright
Summary: Strengthen the spinal extensors while sitting tall
Purpose: Strengthen the spinal extensors while sitting tall
Setup: Secure the feet and pelvis and have the pad fitted to the upper back in a small forward lean.
Starting position: Secure the feet and pelvis and have the pad fitted to the upper back in a small forward lean.
Ordered execution: 1. Secure the feet and pelvis and have the pad fitted to the upper back in a small forward lean.
2. Brace the abdomen and press the pad back to sit upright.
3. Follow the pad into the slight forward lean resisting its pull.
Finish and reset: Follow the pad into the slight forward lean resisting its pull.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Finish directly over the pelvis; Require direct supervision with a secure pelvic restraint and stop for lower back pressure
Quality criteria: Finish directly over the pelvis. Require direct supervision with a secure pelvic restraint and stop for lower back pressure.
Common mistakes and corrections: Control is lost. → Finish directly over the pelvis. Start closer to upright.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision with a secure pelvic restraint and stop for lower back pressure.
Prerequisites: Understand the stop signal. Require direct supervision with a secure pelvic restraint and stop for lower back pressure.
Fallback: Start closer to upright
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated back extension with pad behind upper back, lean slightly forward then upright then slightly forward.'),
  ('named/chestnut/hinge-v1.png','5444a275a7c0cbbed26de644da95a84bf5e92b11f492d4f8c762ebbad3410787',2172,724,'lever seated good morning','3759','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2086265e-750c-44cc-9e4b-b43046eb71bd

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings, secondary: Unterer Rücken / Lower Back

Movement patterns: Hüftbeuge / Hinge

German exercise reference
Name: Hüftknick im Sitz am Rückenhebel
Summary: Das Vornehmen des Rumpfs aus den Hüften kontrollieren
Purpose: Das Vornehmen des Rumpfs aus den Hüften kontrollieren
Setup: Mit aufgestellten Füßen aufrecht unter dem angepassten Rückenpolster sitzen und die Haltegriffe fassen.
Starting position: Mit aufgestellten Füßen aufrecht unter dem angepassten Rückenpolster sitzen und die Haltegriffe fassen.
Ordered execution: 1. Mit aufgestellten Füßen aufrecht unter dem angepassten Rückenpolster sitzen und die Haltegriffe fassen.
2. Den langen Rumpf aus den Hüften ein wenig nach vorne neigen und dabei den Hebel bremsen.
3. Die Sitzfläche belasten und aus den Hüften zurück zur Senkrechten kommen.
Finish and reset: Die Sitzfläche belasten und aus den Hüften zurück zur Senkrechten kommen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kopf und Rücken bleiben in einer Linie; Nur unter direkter Aufsicht nach sicherem Hüftknick ohne Last üben und bei Rundung stoppen
Quality criteria: Kopf und Rücken bleiben in einer Linie. Nur unter direkter Aufsicht nach sicherem Hüftknick ohne Last üben und bei Rundung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Kopf und Rücken bleiben in einer Linie. Weniger weit nach vorne neigen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Hüftknick ohne Last üben und bei Rundung stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Hüftknick ohne Last üben und bei Rundung stoppen.
Fallback: Weniger weit nach vorne neigen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated hip hinge on a back lever
Summary: Control a forward lean from the hips
Purpose: Control a forward lean from the hips
Setup: Sit upright with the feet planted under a fitted back pad and take the support handles.
Starting position: Sit upright with the feet planted under a fitted back pad and take the support handles.
Ordered execution: 1. Sit upright with the feet planted under a fitted back pad and take the support handles.
2. Tip the long torso a little forward from the hips while braking the lever.
3. Keep pressure on the seat and move from the hips to return to vertical.
Finish and reset: Keep pressure on the seat and move from the hips to return to vertical.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep head and back in line; Use direct supervision after a steady unloaded hinge and stop if the back rounds
Quality criteria: Keep head and back in line. Use direct supervision after a steady unloaded hinge and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep head and back in line. Lean forward less.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision after a steady unloaded hinge and stop if the back rounds.
Prerequisites: Understand the stop signal. Use direct supervision after a steady unloaded hinge and stop if the back rounds.
Fallback: Lean forward less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated upright, lever pad against upper back, hinge a little forward from hips keeping straight spine, return upright.'),
  ('named/chestnut/turn-v1.png','b2e1385e715e827644bf8bb656bcf23ec6671da29b9e8eb00c7a75647ff16e28',2149,732,'lever kneeling twist','0583','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5aa77b09-0bff-4132-87d6-b4189bd44973

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Kleine Rumpfdrehung im Knien am Hebel
Summary: Die schrägen Bauchmuskeln in einem kurzen Drehweg einsetzen
Purpose: Die schrägen Bauchmuskeln in einem kurzen Drehweg einsetzen
Setup: Beide Knie auf der festen Auflage zentrieren und den beweglichen Griffbügel vor der Brust fassen.
Starting position: Beide Knie auf der festen Auflage zentrieren und den beweglichen Griffbügel vor der Brust fassen.
Ordered execution: 1. Beide Knie auf der festen Auflage zentrieren und den beweglichen Griffbügel vor der Brust fassen.
2. Den Bügel aus dem Brustkorb wenige Grad zu einer Seite drehen und das Becken mittig lassen.
3. Langsam zur Mitte zurückkehren und nach vollständigem Stillstand zur anderen Seite arbeiten.
Finish and reset: Langsam zur Mitte zurückkehren und nach vollständigem Stillstand zur anderen Seite arbeiten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Blick folgt der Brust; Nur unter direkter Aufsicht mit fester Kniefläche und leichtem Widerstand üben und bei Rückenzug abbrechen
Quality criteria: Der Blick folgt der Brust. Nur unter direkter Aufsicht mit fester Kniefläche und leichtem Widerstand üben und bei Rückenzug abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Blick folgt der Brust. Nur bis zum ersten Widerstand drehen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit fester Kniefläche und leichtem Widerstand üben und bei Rückenzug abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit fester Kniefläche und leichtem Widerstand üben und bei Rückenzug abbrechen.
Fallback: Nur bis zum ersten Widerstand drehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short kneeling lever rotation
Summary: Use the obliques through a small rotation
Purpose: Use the obliques through a small rotation
Setup: Center both knees on the fixed support and hold the moving handle frame in front of the chest.
Starting position: Center both knees on the fixed support and hold the moving handle frame in front of the chest.
Ordered execution: 1. Center both knees on the fixed support and hold the moving handle frame in front of the chest.
2. Turn the frame a few degrees to one side with the rib cage while keeping the pelvis centered.
3. Return slowly to center and work the other side after a complete stop.
Finish and reset: Return slowly to center and work the other side after a complete stop.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Let the gaze follow the chest; Require direct supervision with fixed knee support and light resistance and stop for back strain
Quality criteria: Let the gaze follow the chest. Require direct supervision with fixed knee support and light resistance and stop for back strain.
Common mistakes and corrections: Control is lost. → Let the gaze follow the chest. Turn only to initial resistance.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision with fixed knee support and light resistance and stop for back strain.
Prerequisites: Understand the stop signal. Require direct supervision with fixed knee support and light resistance and stop for back strain.
Fallback: Turn only to initial resistance
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Kneeling on fixed pad, grip front lever handles at chest height, twist upper torso a little left then center.'),
  ('named/chestnut/pad-v1.png','6d366e013fe0aaafc0093734236b0a674787aa613638d240097083024661e83e',2172,724,'lever seated crunch (chest pad)','0595','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4af8e222-f519-4bc9-8ecc-9bdf9a82848f

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Seitlicher Core / Obliques

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kurzer Crunch gegen das Brustpolster
Summary: Die Bauchmuskeln gegen ein vorderes Polster anspannen
Purpose: Die Bauchmuskeln gegen ein vorderes Polster anspannen
Setup: Im aufrechten Sitz beide Füße aufstellen und das vordere Polster unterhalb der Schlüsselbeine anpassen lassen.
Starting position: Im aufrechten Sitz beide Füße aufstellen und das vordere Polster unterhalb der Schlüsselbeine anpassen lassen.
Ordered execution: 1. Im aufrechten Sitz beide Füße aufstellen und das vordere Polster unterhalb der Schlüsselbeine anpassen lassen.
2. Mit der Ausatmung die unteren Rippen zum Becken bewegen und das Polster ein wenig nach vorne führen.
3. Den Druck dosiert verringern und bis zur Aufrechten zurückkommen.
Finish and reset: Den Druck dosiert verringern und bis zur Aufrechten zurückkommen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Hals bleibt frei vom Polster; Nur unter direkter Aufsicht nach Kontrolle der Polsterhöhe üben und bei Atembehinderung anhalten
Quality criteria: Der Hals bleibt frei vom Polster. Nur unter direkter Aufsicht nach Kontrolle der Polsterhöhe üben und bei Atembehinderung anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Der Hals bleibt frei vom Polster. Den Druck zunächst ohne Bewegung aufbauen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach Kontrolle der Polsterhöhe üben und bei Atembehinderung anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach Kontrolle der Polsterhöhe üben und bei Atembehinderung anhalten.
Fallback: Den Druck zunächst ohne Bewegung aufbauen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short chest-pad crunch
Summary: Contract the abdomen against a front pad
Purpose: Contract the abdomen against a front pad
Setup: Sit upright with both feet planted and have the front pad set below the collarbones.
Starting position: Sit upright with both feet planted and have the front pad set below the collarbones.
Ordered execution: 1. Sit upright with both feet planted and have the front pad set below the collarbones.
2. Exhale and draw the lower ribs toward the pelvis moving the pad slightly forward.
3. Ease the pressure gradually and return to upright.
Finish and reset: Ease the pressure gradually and return to upright.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pad clear of the throat; Require direct supervision after checking pad height and stop for restricted breathing
Quality criteria: Keep the pad clear of the throat. Require direct supervision after checking pad height and stop for restricted breathing.
Common mistakes and corrections: Control is lost. → Keep the pad clear of the throat. Build pressure without movement first.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision after checking pad height and stop for restricted breathing.
Prerequisites: Understand the stop signal. Require direct supervision after checking pad height and stop for restricted breathing.
Fallback: Build pressure without movement first
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit upright with padded lever touching front of upper chest below collarbones. Curl forward a little then upright.'),
  ('named/chestnut/crunch-v1.png','6e508a6e066affa4ae80cc5ff7b28a55e3534f1c5b183be9d42335e5eac0cdd7',2172,724,'lever seated crunch v. 2','3760','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6c8b6b3b-7d88-46bb-b322-3d2c4b9e0fc9

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Seitlicher Core / Obliques

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Bauchbeuge im Sitz mit Schulterhebel
Summary: Den Brustkorb mit Bauchspannung einrollen
Purpose: Den Brustkorb mit Bauchspannung einrollen
Setup: Am Bauchgerät die Füße sichern und die seitlichen Griffe am gepolsterten Schulterhebel locker umfassen.
Starting position: Am Bauchgerät die Füße sichern und die seitlichen Griffe am gepolsterten Schulterhebel locker umfassen.
Ordered execution: 1. Am Bauchgerät die Füße sichern und die seitlichen Griffe am gepolsterten Schulterhebel locker umfassen.
2. Den Oberkörper kurz nach vorne einrollen und den Abstand zwischen Brustbein und Becken verkürzen.
3. Unter gleichbleibender Spannung in den neutralen Sitz zurückkehren.
Finish and reset: Unter gleichbleibender Spannung in den neutralen Sitz zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände ziehen nicht am Kopf; Unter direkter Aufsicht mit angepasster Schulterauflage üben und bei Nackendruck abbrechen
Quality criteria: Die Hände ziehen nicht am Kopf. Unter direkter Aufsicht mit angepasster Schulterauflage üben und bei Nackendruck abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände ziehen nicht am Kopf. Den Weg der Schultern verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit angepasster Schulterauflage üben und bei Nackendruck abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit angepasster Schulterauflage üben und bei Nackendruck abbrechen.
Fallback: Den Weg der Schultern verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated shoulder-lever crunch
Summary: Curl the rib cage forward with abdominal tension
Purpose: Curl the rib cage forward with abdominal tension
Setup: Secure the feet on the abdominal machine and lightly hold the side handles of the padded shoulder lever.
Starting position: Secure the feet on the abdominal machine and lightly hold the side handles of the padded shoulder lever.
Ordered execution: 1. Secure the feet on the abdominal machine and lightly hold the side handles of the padded shoulder lever.
2. Curl the upper body a short distance forward bringing the breastbone closer to the pelvis.
3. Maintain even tension on the way back to neutral sitting.
Finish and reset: Maintain even tension on the way back to neutral sitting.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the hands from pulling on the head; Use direct supervision with a fitted shoulder support and stop for neck pressure
Quality criteria: Keep the hands from pulling on the head. Use direct supervision with a fitted shoulder support and stop for neck pressure.
Common mistakes and corrections: Control is lost. → Keep the hands from pulling on the head. Shorten shoulder travel.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with a fitted shoulder support and stop for neck pressure.
Prerequisites: Understand the stop signal. Use direct supervision with a fitted shoulder support and stop for neck pressure.
Fallback: Shorten shoulder travel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated machine with padded shoulder levers. Both hands beside shoulders. Short abdominal curl forward then return.'),
  ('named/chestnut/double-v1.png','ec5da46c19337b9f9f5f87d1cf6fe516eb221055933aaabb7904309ccb6f14ca',2172,724,'lever seated leg raise crunch','0600','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 571bf336-6b4f-4c9e-a1b4-e2e10210b9d5

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Hüftbeuger / Hip Flexors, secondary: Seitlicher Core / Obliques

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Doppelcrunch mit beweglicher Beinauflage
Summary: Rumpfbeuge und Kniehub am Gerät verbinden
Purpose: Rumpfbeuge und Kniehub am Gerät verbinden
Setup: Die Beine auf den beweglichen Stützen ablegen und im aufrechten Sitz die Griffe des oberen Hebels fassen.
Starting position: Die Beine auf den beweglichen Stützen ablegen und im aufrechten Sitz die Griffe des oberen Hebels fassen.
Ordered execution: 1. Die Beine auf den beweglichen Stützen ablegen und im aufrechten Sitz die Griffe des oberen Hebels fassen.
2. Die Knie ein Stück anheben und gleichzeitig die Rippen in ihre Richtung bewegen.
3. Beide Hebel langsam und gemeinsam in die Ausgangslage zurückführen.
Finish and reset: Beide Hebel langsam und gemeinsam in die Ausgangslage zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Bewegungsweg bleibt klein und gleichmäßig; Nur unter direkter Aufsicht nach getrennter Hebelprobe üben und bei ruckartigem Zug stoppen
Quality criteria: Der Bewegungsweg bleibt klein und gleichmäßig. Nur unter direkter Aufsicht nach getrennter Hebelprobe üben und bei ruckartigem Zug stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Bewegungsweg bleibt klein und gleichmäßig. Zunächst nur den oberen Hebel bewegen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach getrennter Hebelprobe üben und bei ruckartigem Zug stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach getrennter Hebelprobe üben und bei ruckartigem Zug stoppen.
Fallback: Zunächst nur den oberen Hebel bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Double crunch with moving leg support
Summary: Combine a trunk curl and knee lift on a machine
Purpose: Combine a trunk curl and knee lift on a machine
Setup: Rest the legs on the moving supports and sit upright holding the upper lever grips.
Starting position: Rest the legs on the moving supports and sit upright holding the upper lever grips.
Ordered execution: 1. Rest the legs on the moving supports and sit upright holding the upper lever grips.
2. Lift the knees a little while moving the ribs toward them.
3. Guide both levers slowly back to the start together.
Finish and reset: Guide both levers slowly back to the start together.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the movement small and even; Require direct supervision after testing each lever separately and stop for a jerking pull
Quality criteria: Keep the movement small and even. Require direct supervision after testing each lever separately and stop for a jerking pull.
Common mistakes and corrections: Control is lost. → Keep the movement small and even. Start with the upper lever alone.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision after testing each lever separately and stop for a jerking pull.
Prerequisites: Understand the stop signal. Require direct supervision after testing each lever separately and stop for a jerking pull.
Fallback: Start with the upper lever alone
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated abdominal double crunch lever machine. Knees and shoulders move slightly together, then apart.'),
  ('named/chestnut/leaning-v1.png','807030d7aa999d76ebc8b723ccf3eae6310cc505f3d843223a249319201a557c',2172,724,'lever donkey calf raise','1253','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d27debbc-da42-4df2-b764-6cc3bdd16105

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Wadenheben mit Unterarmstütze am Hüftpolstergerät
Summary: Die Waden in gestützter Vorlage kräftigen
Purpose: Die Waden in gestützter Vorlage kräftigen
Setup: Die Unterarme auflegen und mit angepasstem Hüftpolster beide Vorfüße sicher auf die Stufe stellen.
Starting position: Die Unterarme auflegen und mit angepasstem Hüftpolster beide Vorfüße sicher auf die Stufe stellen.
Ordered execution: 1. Die Unterarme auflegen und mit angepasstem Hüftpolster beide Vorfüße sicher auf die Stufe stellen.
2. Die Fersen bei ruhigen Knien bis zu einem stabilen Hochstand heben.
3. Die Fersen langsam bis auf Höhe der Stufe absenken.
Finish and reset: Die Fersen langsam bis auf Höhe der Stufe absenken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Polster liegt am Becken und der Rücken bleibt lang; Nur unter direkter Aufsicht mit freier Sicherung üben und bei Rutschen abbrechen
Quality criteria: Das Polster liegt am Becken und der Rücken bleibt lang. Nur unter direkter Aufsicht mit freier Sicherung üben und bei Rutschen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Polster liegt am Becken und der Rücken bleibt lang. Auf ebener Fläche ohne Last beginnen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit freier Sicherung üben und bei Rutschen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit freier Sicherung üben und bei Rutschen abbrechen.
Fallback: Auf ebener Fläche ohne Last beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Forearm-supported calf raise with hip pad
Summary: Strengthen the calves in a supported forward lean
Purpose: Strengthen the calves in a supported forward lean
Setup: Rest the forearms on the support with the hip pad fitted and both forefeet secure on the step.
Starting position: Rest the forearms on the support with the hip pad fitted and both forefeet secure on the step.
Ordered execution: 1. Rest the forearms on the support with the hip pad fitted and both forefeet secure on the step.
2. Raise the heels to a steady high position keeping the knees still.
3. Lower both heels slowly to step level.
Finish and reset: Lower both heels slowly to step level.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pad on the pelvis and the back long; Use direct supervision with the safety mechanism accessible and stop if slipping occurs
Quality criteria: Keep the pad on the pelvis and the back long. Use direct supervision with the safety mechanism accessible and stop if slipping occurs.
Common mistakes and corrections: Control is lost. → Keep the pad on the pelvis and the back long. Start unloaded on level ground.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with the safety mechanism accessible and stop if slipping occurs.
Prerequisites: Understand the stop signal. Use direct supervision with the safety mechanism accessible and stop if slipping occurs.
Fallback: Start unloaded on level ground
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Donkey calf machine, leaning on forearm supports, pad over back of hips. Stand on step, raise heels then lower.'),
  ('named/chestnut/rotary-v1.png','d306221dedf38535a1ae9faa6d2b51b6c51c32b8c87f285a53b2c61b6d49827a',2172,724,'lever rotary calf','2315','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1f58519b-5330-4cb7-925d-bf840f47221e

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Wadendruck am drehbaren Fußhebel
Summary: Den Fußhebel aus den Sprunggelenken bewegen
Purpose: Den Fußhebel aus den Sprunggelenken bewegen
Setup: Mit angelehntem Rücken und leicht gebeugten Knien die Vorfüße gegen die schwenkbare Fußplatte setzen.
Starting position: Mit angelehntem Rücken und leicht gebeugten Knien die Vorfüße gegen die schwenkbare Fußplatte setzen.
Ordered execution: 1. Mit angelehntem Rücken und leicht gebeugten Knien die Vorfüße gegen die schwenkbare Fußplatte setzen.
2. Die Platte über die Fußballen vom Körper wegkippen und den Kniewinkel halten.
3. Den Hebel bis zum neutralen Fußwinkel kontrolliert zurückdrehen.
Finish and reset: Den Hebel bis zum neutralen Fußwinkel kontrolliert zurückdrehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße drücken mit gleichmäßiger Breite; Nur unter direkter Aufsicht mit passender Drehachse beginnen und bei veränderter Knieposition anhalten
Quality criteria: Die Füße drücken mit gleichmäßiger Breite. Nur unter direkter Aufsicht mit passender Drehachse beginnen und bei veränderter Knieposition anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße drücken mit gleichmäßiger Breite. Die Platte nur wenig kippen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit passender Drehachse beginnen und bei veränderter Knieposition anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit passender Drehachse beginnen und bei veränderter Knieposition anhalten.
Fallback: Die Platte nur wenig kippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Rotary foot-lever calf press
Summary: Turn the foot lever from the ankles
Purpose: Turn the foot lever from the ankles
Setup: With back supported and knees slightly bent place the forefeet against the rotating plate.
Starting position: With back supported and knees slightly bent place the forefeet against the rotating plate.
Ordered execution: 1. With back supported and knees slightly bent place the forefeet against the rotating plate.
2. Tilt the plate away with the balls of the feet holding the knee angle steady.
3. Rotate the lever back under control to neutral ankles.
Finish and reset: Rotate the lever back under control to neutral ankles.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Apply pressure evenly across the forefeet; Use direct supervision with the pivot aligned and stop if the knee position changes
Quality criteria: Apply pressure evenly across the forefeet. Use direct supervision with the pivot aligned and stop if the knee position changes.
Common mistakes and corrections: Control is lost. → Apply pressure evenly across the forefeet. Tilt the plate just a little.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with the pivot aligned and stop if the knee position changes.
Prerequisites: Understand the stop signal. Use direct supervision with the pivot aligned and stop if the knee position changes.
Fallback: Tilt the plate just a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated rotary calf machine, legs nearly straight. Press forefeet away rotating hinged plate a little, then return, knees unchanged.'),
  ('named/chestnut/seat-v1.png','ce50864eaad9896b7e64f2e78c507e0a562772d5192cb74c293daea01a924278',2146,733,'lever seated calf raise','0594','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 411e6892-6281-46b6-a0bf-1626b7c7ddd1

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Wadenheben im Sitz mit Oberschenkelhebel
Summary: Die Fersen bei gebeugten Knien anheben
Purpose: Die Fersen bei gebeugten Knien anheben
Setup: Im Sitz die Hebelpolster auf den Oberschenkeln oberhalb der Knie einstellen und die Vorfüße auf die Stufe setzen.
Starting position: Im Sitz die Hebelpolster auf den Oberschenkeln oberhalb der Knie einstellen und die Vorfüße auf die Stufe setzen.
Ordered execution: 1. Im Sitz die Hebelpolster auf den Oberschenkeln oberhalb der Knie einstellen und die Vorfüße auf die Stufe setzen.
2. Die Fersen gemeinsam anheben und die Oberschenkelpolster mitbewegen.
3. Die Fersen langsam bis auf Stufenhöhe absenken und den Hebel sicher ablegen.
Finish and reset: Die Fersen langsam bis auf Stufenhöhe absenken und den Hebel sicher ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Polster liegen oberhalb der Kniescheiben; Nur unter direkter Aufsicht nach Probe der Arretierung üben und bei Druck am Knie abbrechen
Quality criteria: Die Polster liegen oberhalb der Kniescheiben. Nur unter direkter Aufsicht nach Probe der Arretierung üben und bei Druck am Knie abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Polster liegen oberhalb der Kniescheiben. Den Hub verkleinern.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach Probe der Arretierung üben und bei Druck am Knie abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach Probe der Arretierung üben und bei Druck am Knie abbrechen.
Fallback: Den Hub verkleinern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated calf raise with thigh lever
Summary: Raise the heels with the knees bent
Purpose: Raise the heels with the knees bent
Setup: Sit with the lever pads set on the thighs above the knees and the forefeet on the step.
Starting position: Sit with the lever pads set on the thighs above the knees and the forefeet on the step.
Ordered execution: 1. Sit with the lever pads set on the thighs above the knees and the forefeet on the step.
2. Lift both heels together moving the thigh pads upward.
3. Lower the heels slowly to step height and secure the lever.
Finish and reset: Lower the heels slowly to step height and secure the lever.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pads above the kneecaps; Require direct supervision after testing the catch and stop for knee pressure
Quality criteria: Keep the pads above the kneecaps. Require direct supervision after testing the catch and stop for knee pressure.
Common mistakes and corrections: Control is lost. → Keep the pads above the kneecaps. Reduce the lift.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision after testing the catch and stop for knee pressure.
Prerequisites: Understand the stop signal. Require direct supervision after testing the catch and stop for knee pressure.
Fallback: Reduce the lift
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated knees bent 90 degrees, thigh pads just above knees. Forefeet on low step lift heels then lower.'),
  ('named/chestnut/calf-v1.png','48ccadb44d6fcf42f01c3b866200e9e7361cd1331f269ea87897b1fa57f51ed5',2172,724,'lever seated squat calf raise on leg press machine','1385','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9fb5e867-039e-4f03-b27e-585e83eed7c8

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Wadendruck an der Hebelbeinpresse
Summary: Die Fußgelenke bei ruhigem Knie beugen und strecken
Purpose: Die Fußgelenke bei ruhigem Knie beugen und strecken
Setup: An der dafür zugelassenen Hebelpresse die Sicherung prüfen und beide Vorfüße bei weichen Knien auf die markierte Fläche setzen.
Starting position: An der dafür zugelassenen Hebelpresse die Sicherung prüfen und beide Vorfüße bei weichen Knien auf die markierte Fläche setzen.
Ordered execution: 1. An der dafür zugelassenen Hebelpresse die Sicherung prüfen und beide Vorfüße bei weichen Knien auf die markierte Fläche setzen.
2. Die Platte mit den Fußballen wenige Zentimeter wegdrücken und die Knie ruhig halten.
3. Die Fußgelenke zurück zur Mitte führen und die Presse gesichert ablegen.
Finish and reset: Die Fußgelenke zurück zur Mitte führen und die Presse gesichert ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Vorfüße bleiben vollständig unterstützt; Nur unter direkter Aufsicht nach sicherem Absetzen üben und bei nachlassendem Fußkontakt abbrechen
Quality criteria: Die Vorfüße bleiben vollständig unterstützt. Nur unter direkter Aufsicht nach sicherem Absetzen üben und bei nachlassendem Fußkontakt abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Vorfüße bleiben vollständig unterstützt. Mit kleinerem Fußweg arbeiten.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Absetzen üben und bei nachlassendem Fußkontakt abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Absetzen üben und bei nachlassendem Fußkontakt abbrechen.
Fallback: Mit kleinerem Fußweg arbeiten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Calf press on a lever leg press
Summary: Flex and extend the ankles with the knees steady
Purpose: Flex and extend the ankles with the knees steady
Setup: On a compatible lever press check the safety catch and set both forefeet on the marked area with soft knees.
Starting position: On a compatible lever press check the safety catch and set both forefeet on the marked area with soft knees.
Ordered execution: 1. On a compatible lever press check the safety catch and set both forefeet on the marked area with soft knees.
2. Use the balls of both feet to press the plate a few centimeters away keeping the knees still.
3. Return the ankles to neutral and park the press securely.
Finish and reset: Return the ankles to neutral and park the press securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the forefeet fully supported; Use direct supervision after rehearsing the stop and end if foot contact fades
Quality criteria: Keep the forefeet fully supported. Use direct supervision after rehearsing the stop and end if foot contact fades.
Common mistakes and corrections: Control is lost. → Keep the forefeet fully supported. Use a shorter ankle movement.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision after rehearsing the stop and end if foot contact fades.
Prerequisites: Understand the stop signal. Use direct supervision after rehearsing the stop and end if foot contact fades.
Fallback: Use a shorter ankle movement
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated leg press, nearly straight legs unchanged. Only push plate slightly away using ball of each foot then neutral.'),
  ('named/chestnut/rise-v1.png','920bad1c34f888ce83e069f86c9014833c4036c82a72be02fa96fc229440df1c',2172,724,'lever standing calf raise','0605','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 942554f5-414c-4c7c-aa3e-075579d9a4b9

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Drücken / Push

German exercise reference
Name: Wadenheben im Stand unter Schulterpolstern
Summary: Beide Waden unter gleichmäßigem Schulterkontakt kräftigen
Purpose: Beide Waden unter gleichmäßigem Schulterkontakt kräftigen
Setup: Die Schulterpolster passend einstellen und mit beiden Händen an den Griffen die Vorfüße auf der Stufe sichern.
Starting position: Die Schulterpolster passend einstellen und mit beiden Händen an den Griffen die Vorfüße auf der Stufe sichern.
Ordered execution: 1. Die Schulterpolster passend einstellen und mit beiden Händen an den Griffen die Vorfüße auf der Stufe sichern.
2. Den Körper durch Anheben der Fersen gerade nach oben führen und die Knie weich halten.
3. Die Fersen langsam auf Stufenhöhe zurückbringen und den Hebel sichern.
Finish and reset: Die Fersen langsam auf Stufenhöhe zurückbringen und den Hebel sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern tragen das Polster beidseits gleichmäßig; Unter direkter Aufsicht mit geprüfter Ablage beginnen und bei Druck auf den Nacken stoppen
Quality criteria: Die Schultern tragen das Polster beidseits gleichmäßig. Unter direkter Aufsicht mit geprüfter Ablage beginnen und bei Druck auf den Nacken stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern tragen das Polster beidseits gleichmäßig. Den Hub ohne Zusatzlast erlernen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit geprüfter Ablage beginnen und bei Druck auf den Nacken stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit geprüfter Ablage beginnen und bei Druck auf den Nacken stoppen.
Fallback: Den Hub ohne Zusatzlast erlernen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing calf raise under shoulder pads
Summary: Work both calves with even shoulder contact
Purpose: Work both calves with even shoulder contact
Setup: Fit the shoulder pads and hold both handles with the forefeet secured on the step.
Starting position: Fit the shoulder pads and hold both handles with the forefeet secured on the step.
Ordered execution: 1. Fit the shoulder pads and hold both handles with the forefeet secured on the step.
2. Move straight up by raising the heels with the knees soft.
3. Return the heels slowly to step level and engage the catch.
Finish and reset: Return the heels slowly to step level and engage the catch.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Share pad pressure evenly across both shoulders; Begin under direct supervision with the catch tested and stop for neck pressure
Quality criteria: Share pad pressure evenly across both shoulders. Begin under direct supervision with the catch tested and stop for neck pressure.
Common mistakes and corrections: Control is lost. → Share pad pressure evenly across both shoulders. Learn the lift without added load.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Begin under direct supervision with the catch tested and stop for neck pressure.
Prerequisites: Understand the stop signal. Begin under direct supervision with the catch tested and stop for neck pressure.
Fallback: Learn the lift without added load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing shoulder pad calf machine hands on handles. Both forefeet on step. Raise heels together then lower.'),
  ('named/chestnut/biceps-v1.png','9770ad7859110095d007893d28d1127309610b697b4142a6ba326c5c83ad1b9c',2172,724,'lever bicep curl','0575','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d3ee87ef-9fc9-4c2b-8160-8540bf646cb7

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Curl mit freien Ellenbogen am Gerät
Summary: Die Ellenbogen im Untergriff beugen
Purpose: Die Ellenbogen im Untergriff beugen
Setup: Mit Rückenstütze sitzen und die tiefen Griffe neben dem Körper mit Handflächen nach oben fassen.
Starting position: Mit Rückenstütze sitzen und die tiefen Griffe neben dem Körper mit Handflächen nach oben fassen.
Ordered execution: 1. Mit Rückenstütze sitzen und die tiefen Griffe neben dem Körper mit Handflächen nach oben fassen.
2. Die Griffe mit ruhigen Oberarmen vor den Rumpf nach oben führen.
3. Die Arme langsam bis kurz vor die volle Streckung öffnen.
Finish and reset: Die Arme langsam bis kurz vor die volle Streckung öffnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben neben den Rippen; Unter direkter Aufsicht mit passender Griffhöhe beginnen und bei abknickendem Handgelenk anhalten
Quality criteria: Die Ellenbogen bleiben neben den Rippen. Unter direkter Aufsicht mit passender Griffhöhe beginnen und bei abknickendem Handgelenk anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben neben den Rippen. Nur den mittleren Bogen nutzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit passender Griffhöhe beginnen und bei abknickendem Handgelenk anhalten.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit passender Griffhöhe beginnen und bei abknickendem Handgelenk anhalten.
Fallback: Nur den mittleren Bogen nutzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm machine curl without elbow support
Summary: Bend both elbows with an underhand grip
Purpose: Bend both elbows with an underhand grip
Setup: Sit against the backrest and take the low handles beside the body with palms up.
Starting position: Sit against the backrest and take the low handles beside the body with palms up.
Ordered execution: 1. Sit against the backrest and take the low handles beside the body with palms up.
2. Curl the handles upward in front of the torso with the upper arms still.
3. Slowly open the arms to just short of full extension.
Finish and reset: Slowly open the arms to just short of full extension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbows beside the ribs; Start under direct supervision with the grip height fitted and stop if a wrist bends
Quality criteria: Keep elbows beside the ribs. Start under direct supervision with the grip height fitted and stop if a wrist bends.
Common mistakes and corrections: Control is lost. → Keep elbows beside the ribs. Use the middle of the arc.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Start under direct supervision with the grip height fitted and stop if a wrist bends.
Prerequisites: Understand the stop signal. Start under direct supervision with the grip height fitted and stop if a wrist bends.
Fallback: Use the middle of the arc
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated palms up on low side lever grips, elbows by ribs. Curl up, lower.'),
  ('named/chestnut/hammer-v1.png','e793709043eed247c93278df3743755ff68c51a66dfed5890f8ba6d3d0ca2590',2172,724,'lever hammer grip preacher curl','1615','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1af3574d-13a5-448a-8d3c-c60d92a77a83

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Bizeps / Biceps, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Hammercurl mit parallelen Hebelgriffen auf dem Armpolster
Summary: Die Armbeuger im neutralen Griff kräftigen
Purpose: Die Armbeuger im neutralen Griff kräftigen
Setup: Die Oberarme auf dem schrägen Polster ablegen und beide senkrechten Griffe mit Daumen oben umfassen.
Starting position: Die Oberarme auf dem schrägen Polster ablegen und beide senkrechten Griffe mit Daumen oben umfassen.
Ordered execution: 1. Die Oberarme auf dem schrägen Polster ablegen und beide senkrechten Griffe mit Daumen oben umfassen.
2. Die Griffe zu den Schultern bewegen und beide Ellenbogen an der Drehachse halten.
3. Die Hebel langsam nach vorne führen und eine kleine Beugung behalten.
Finish and reset: Die Hebel langsam nach vorne führen und eine kleine Beugung behalten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben parallel; Nur unter direkter Aufsicht bei passender Auflage üben und bei Unterarmziehen stoppen
Quality criteria: Die Unterarme bleiben parallel. Nur unter direkter Aufsicht bei passender Auflage üben und bei Unterarmziehen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben parallel. Den oberen Weg verkürzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht bei passender Auflage üben und bei Unterarmziehen stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht bei passender Auflage üben und bei Unterarmziehen stoppen.
Fallback: Den oberen Weg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Padded machine hammer curl with parallel handles
Summary: Strengthen the elbow flexors with a neutral grip
Purpose: Strengthen the elbow flexors with a neutral grip
Setup: Rest the upper arms on the sloping pad and grasp both vertical handles with thumbs up.
Starting position: Rest the upper arms on the sloping pad and grasp both vertical handles with thumbs up.
Ordered execution: 1. Rest the upper arms on the sloping pad and grasp both vertical handles with thumbs up.
2. Curl toward the shoulders keeping the elbows aligned with the pivot.
3. Guide the levers forward slowly retaining a slight bend.
Finish and reset: Guide the levers forward slowly retaining a slight bend.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep forearms parallel; Use direct supervision with a fitted pad and stop for pulling in the forearm
Quality criteria: Keep forearms parallel. Use direct supervision with a fitted pad and stop for pulling in the forearm.
Common mistakes and corrections: Control is lost. → Keep forearms parallel. Shorten the top of the curl.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with a fitted pad and stop for pulling in the forearm.
Prerequisites: Understand the stop signal. Use direct supervision with a fitted pad and stop for pulling in the forearm.
Fallback: Shorten the top of the curl
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Upper arms resting on inclined preacher pad. Vertical handles thumbs up, curl toward shoulders then lower.'),
  ('named/chestnut/preacher-v3.png','54b75aa5305f64e6add761c6b91f06a9c61b9b9ea28a0d58a2b9f211d84ad522',2172,724,'lever preacher curl v. 2','1614','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3bb8e142-defd-4e37-8e50-f98c1e92228c

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Bizepscurl im Untergriff am schrägen Armpolster
Summary: Die Ellenbogen mit aufgelegten Oberarmen beugen
Purpose: Die Ellenbogen mit aufgelegten Oberarmen beugen
Setup: Die Achse an den Ellenbogen ausrichten und die Quergriffe über dem Armpolster von unten fassen.
Starting position: Die Achse an den Ellenbogen ausrichten und die Quergriffe über dem Armpolster von unten fassen.
Ordered execution: 1. Die Achse an den Ellenbogen ausrichten und die Quergriffe über dem Armpolster von unten fassen.
2. Die Handflächen zu den Schultern führen und dabei die Oberarme liegen lassen.
3. Langsam bis vor die Streckung ablassen und den Hebel ruhig ablegen.
Finish and reset: Langsam bis vor die Streckung ablassen und den Hebel ruhig ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben tief; Unter direkter Aufsicht nur bei vollständiger Oberarmauflage beginnen und bei Ellenbogendruck stoppen
Quality criteria: Die Schultern bleiben tief. Unter direkter Aufsicht nur bei vollständiger Oberarmauflage beginnen und bei Ellenbogendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben tief. Die Arme weniger weit öffnen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nur bei vollständiger Oberarmauflage beginnen und bei Ellenbogendruck stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nur bei vollständiger Oberarmauflage beginnen und bei Ellenbogendruck stoppen.
Fallback: Die Arme weniger weit öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Underhand machine preacher curl
Summary: Bend the elbows with upper arm support
Purpose: Bend the elbows with upper arm support
Setup: Align the pivot with the elbows and grip the horizontal handles above the sloping arm pad from below.
Starting position: Align the pivot with the elbows and grip the horizontal handles above the sloping arm pad from below.
Ordered execution: 1. Align the pivot with the elbows and grip the horizontal handles above the sloping arm pad from below.
2. Curl the palms toward the shoulders maintaining upper arm contact.
3. Lower slowly to just before extension and settle the lever gently.
Finish and reset: Lower slowly to just before extension and settle the lever gently.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders down; Require direct supervision with full upper arm support and stop for elbow pressure
Quality criteria: Keep the shoulders down. Require direct supervision with full upper arm support and stop for elbow pressure.
Common mistakes and corrections: Control is lost. → Keep the shoulders down. Open the arms less.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision with full upper arm support and stop for elbow pressure.
Prerequisites: Understand the stop signal. Require direct supervision with full upper arm support and stop for elbow pressure.
Fallback: Open the arms less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Upper arms on preacher pad. Palms up horizontal handles. Bend elbows drawing handles toward shoulders, lower. Supinated grip: clearly visible open upward-facing palms under a horizontal bar, curled fingers wrapping on top from underneath, bar closer to fingertips than wrists. Elbows bend around the pivot. No overhand grip. Three-quarter view. View from the side, horizontal handles held from below in supinated palms, both inner elbows visible facing up, biceps flexion.'),
  ('named/chestnut/grip-v1.png','3592e65102f0daca6868d1e32c0532929c2a8783a54072312ff049fba3c584b8',2172,724,'lever gripper hands','2288','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: aa6bf2b6-6ba0-4ff7-9541-7ade6891a445

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Beidseitiges Schließen der Handhebel am Griffgerät
Summary: Die Finger gegen leichten Widerstand schließen
Purpose: Die Finger gegen leichten Widerstand schließen
Setup: Die Unterarme auf den Stützen ablegen und beide Griffpaare mit geraden Handgelenken umfassen.
Starting position: Die Unterarme auf den Stützen ablegen und beide Griffpaare mit geraden Handgelenken umfassen.
Ordered execution: 1. Die Unterarme auf den Stützen ablegen und beide Griffpaare mit geraden Handgelenken umfassen.
2. Mit den Fingern die beweglichen Griffe an die festen Griffe heranziehen.
3. Die Hebel langsam öffnen und erst nach Entlastung loslassen.
Finish and reset: Die Hebel langsam öffnen und erst nach Entlastung loslassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Daumen bleiben außerhalb der Gelenke; Nur unter direkter Aufsicht nach Prüfung der Griffweite üben und bei Taubheit anhalten
Quality criteria: Die Daumen bleiben außerhalb der Gelenke. Nur unter direkter Aufsicht nach Prüfung der Griffweite üben und bei Taubheit anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Daumen bleiben außerhalb der Gelenke. Die Hebel nur etwas schließen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach Prüfung der Griffweite üben und bei Taubheit anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach Prüfung der Griffweite üben und bei Taubheit anhalten.
Fallback: Die Hebel nur etwas schließen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-hand lever grip squeeze
Summary: Close the fingers against light resistance
Purpose: Close the fingers against light resistance
Setup: Rest the forearms on the supports and wrap both hands around the pairs of handles with straight wrists.
Starting position: Rest the forearms on the supports and wrap both hands around the pairs of handles with straight wrists.
Ordered execution: 1. Rest the forearms on the supports and wrap both hands around the pairs of handles with straight wrists.
2. Use the fingers to draw the moving grips toward the fixed grips.
3. Let the levers open slowly and release only once unloaded.
Finish and reset: Let the levers open slowly and release only once unloaded.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep thumbs clear of the pivots; Require direct supervision with grip span checked and stop for numbness
Quality criteria: Keep thumbs clear of the pivots. Require direct supervision with grip span checked and stop for numbness.
Common mistakes and corrections: Control is lost. → Keep thumbs clear of the pivots. Close the levers partway.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision with grip span checked and stop for numbness.
Prerequisites: Understand the stop signal. Require direct supervision with grip span checked and stop for numbness.
Fallback: Close the levers partway
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated supported forearms on hand grip trainer. Fingers draw small levers together then release.'),
  ('named/chestnut/pushdown-v1.png','742751758dbada09a536aeef9e84e81bbe745bfb58243f479bb3a7bcd34976c3',2172,724,'lever seated dip','1451','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ca9cdfe1-39f5-4a41-8d09-0717c301f67f

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Trizepsdruck im Sitz am Diphebel
Summary: Die seitlichen Hebel mit dem Trizeps abwärts bewegen
Purpose: Die seitlichen Hebel mit dem Trizeps abwärts bewegen
Setup: Mit gesichertem Becken aufrecht sitzen und die seitlichen Griffe von oben mit gebeugten Ellenbogen greifen.
Starting position: Mit gesichertem Becken aufrecht sitzen und die seitlichen Griffe von oben mit gebeugten Ellenbogen greifen.
Ordered execution: 1. Mit gesichertem Becken aufrecht sitzen und die seitlichen Griffe von oben mit gebeugten Ellenbogen greifen.
2. Die Griffe neben dem Rumpf nach unten drücken und die Arme fast strecken.
3. Die Griffe langsam bis zum bequemen Ausgangswinkel zurückkommen lassen.
Finish and reset: Die Griffe langsam bis zum bequemen Ausgangswinkel zurückkommen lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Gesäß bleibt auf dem Sitz; Nur unter direkter Aufsicht mit geübtem Ablegen üben und bei Schulterdruck abbrechen
Quality criteria: Das Gesäß bleibt auf dem Sitz. Nur unter direkter Aufsicht mit geübtem Ablegen üben und bei Schulterdruck abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Gesäß bleibt auf dem Sitz. Die Griffe weniger weit steigen lassen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit geübtem Ablegen üben und bei Schulterdruck abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit geübtem Ablegen üben und bei Schulterdruck abbrechen.
Fallback: Die Griffe weniger weit steigen lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated triceps press on a dip lever
Summary: Drive the side levers down with the triceps
Purpose: Drive the side levers down with the triceps
Setup: Secure the pelvis and sit upright holding the side handles from above with elbows bent.
Starting position: Secure the pelvis and sit upright holding the side handles from above with elbows bent.
Ordered execution: 1. Secure the pelvis and sit upright holding the side handles from above with elbows bent.
2. Press the handles down beside the torso until the arms are nearly straight.
3. Allow the grips to rise slowly to the comfortable starting angle.
Finish and reset: Allow the grips to rise slowly to the comfortable starting angle.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the hips on the seat; Use direct supervision after rehearsing how to park the levers and stop for shoulder pressure
Quality criteria: Keep the hips on the seat. Use direct supervision after rehearsing how to park the levers and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the hips on the seat. Limit the upward travel.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision after rehearsing how to park the levers and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Use direct supervision after rehearsing how to park the levers and stop for shoulder pressure.
Fallback: Limit the upward travel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated dip press machine, body fixed on seat. Push side handles down with elbow extension then return.'),
  ('named/chestnut/elbows-v1.png','d1d5b4ed917f6bd3f2344d123caf8ce071df7ce4ac8a78e8d5c685f65a8cdf6d',2172,724,'lever triceps extension','0607','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b3f9298b-de96-4bdc-9e6b-8847c49b847f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Armstrecken am Trizepsgerät mit Oberarmstütze
Summary: Die Arme vom Körper weg strecken
Purpose: Die Arme vom Körper weg strecken
Setup: Beide Oberarme auf dem Polster ablegen und die Griffe vor der Brust bei gebeugten Ellenbogen fassen.
Starting position: Beide Oberarme auf dem Polster ablegen und die Griffe vor der Brust bei gebeugten Ellenbogen fassen.
Ordered execution: 1. Beide Oberarme auf dem Polster ablegen und die Griffe vor der Brust bei gebeugten Ellenbogen fassen.
2. Die Unterarme nach vorne und unten schwenken und die Griffe vom Gesicht wegführen.
3. Langsam zur Ausgangsbeugung zurückkehren und die Griffe vor der Brust stoppen.
Finish and reset: Langsam zur Ausgangsbeugung zurückkehren und die Griffe vor der Brust stoppen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben vollständig gestützt; Unter direkter Aufsicht mit passendem Ellenbogendrehpunkt üben und bei Gelenkdruck stoppen
Quality criteria: Die Oberarme bleiben vollständig gestützt. Unter direkter Aufsicht mit passendem Ellenbogendrehpunkt üben und bei Gelenkdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben vollständig gestützt. Die Arme nur teilweise strecken.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit passendem Ellenbogendrehpunkt üben und bei Gelenkdruck stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit passendem Ellenbogendrehpunkt üben und bei Gelenkdruck stoppen.
Fallback: Die Arme nur teilweise strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Machine triceps extension with upper arm support
Summary: Straighten the arms away from the body
Purpose: Straighten the arms away from the body
Setup: Rest both upper arms on the pad and hold the grips in front of the chest with bent elbows.
Starting position: Rest both upper arms on the pad and hold the grips in front of the chest with bent elbows.
Ordered execution: 1. Rest both upper arms on the pad and hold the grips in front of the chest with bent elbows.
2. Swing the forearms forward and down moving the grips away from the face.
3. Return slowly to the starting bend and stop the handles in front of the chest.
Finish and reset: Return slowly to the starting bend and stop the handles in front of the chest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the upper arms fully supported; Use direct supervision with the elbow pivot fitted and stop for joint pressure
Quality criteria: Keep the upper arms fully supported. Use direct supervision with the elbow pivot fitted and stop for joint pressure.
Common mistakes and corrections: Control is lost. → Keep the upper arms fully supported. Extend the arms only partway.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with the elbow pivot fitted and stop for joint pressure.
Prerequisites: Understand the stop signal. Use direct supervision with the elbow pivot fitted and stop for joint pressure.
Fallback: Extend the arms only partway
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Upper arms on machine pad elbows bent holding handles at chest, extend arms diagonally down away from body and return.'),
  ('named/chestnut/decline-v1.png','c9789414ea3904aaa7b45c86fdbc44b9e59a04b65f3007febe7f4b0fef4a366d',2172,724,'lever decline chest press','0576','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1a10fc8b-4507-410f-9d4e-e588036db6b3

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Brustdruck schräg abwärts am Hebelgerät
Summary: Die Brust mit leicht fallendem Druckweg belasten
Purpose: Die Brust mit leicht fallendem Druckweg belasten
Setup: Den Sitz am Gerät mit fallender Hebelbahn einstellen und die Griffe seitlich der Brust im Obergriff umfassen.
Starting position: Den Sitz am Gerät mit fallender Hebelbahn einstellen und die Griffe seitlich der Brust im Obergriff umfassen.
Ordered execution: 1. Den Sitz am Gerät mit fallender Hebelbahn einstellen und die Griffe seitlich der Brust im Obergriff umfassen.
2. Die Griffe leicht nach unten und vorne drücken und die Ellenbogen weich lassen.
3. Die Griffe kontrolliert zur unteren Brust zurückführen und vor starkem Schulterzug wenden.
Finish and reset: Die Griffe kontrolliert zur unteren Brust zurückführen und vor starkem Schulterzug wenden.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schulterblätter liegen am Rückenpolster; Nur unter direkter Aufsicht mit passender Hebelbahn üben und bei vorderem Schulterschmerz stoppen
Quality criteria: Die Schulterblätter liegen am Rückenpolster. Nur unter direkter Aufsicht mit passender Hebelbahn üben und bei vorderem Schulterschmerz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schulterblätter liegen am Rückenpolster. Den Rückweg verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit passender Hebelbahn üben und bei vorderem Schulterschmerz stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit passender Hebelbahn üben und bei vorderem Schulterschmerz stoppen.
Fallback: Den Rückweg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Downward angled lever chest press
Summary: Load the chest on a slightly descending path
Purpose: Load the chest on a slightly descending path
Setup: Adjust the seat on a descending press machine and grip the handles beside the chest with palms down.
Starting position: Adjust the seat on a descending press machine and grip the handles beside the chest with palms down.
Ordered execution: 1. Adjust the seat on a descending press machine and grip the handles beside the chest with palms down.
2. Press the handles slightly down and forward leaving the elbows soft.
3. Guide them back toward the lower chest and reverse before a strong shoulder stretch.
Finish and reset: Guide them back toward the lower chest and reverse before a strong shoulder stretch.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulder blades on the back pad; Require direct supervision with a suitable lever path and stop for front shoulder pain
Quality criteria: Keep shoulder blades on the back pad. Require direct supervision with a suitable lever path and stop for front shoulder pain.
Common mistakes and corrections: Control is lost. → Keep shoulder blades on the back pad. Shorten the return path.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision with a suitable lever path and stop for front shoulder pain.
Prerequisites: Understand the stop signal. Require direct supervision with a suitable lever path and stop for front shoulder pain.
Fallback: Shorten the return path
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on decline chest press. Handles beside lower chest press diagonally down and forward then back.'),
  ('named/chestnut/incline-v1.png','fceeacef32fab8ee76e9443c65f283a838d9b57e5c96941db5c069448d6eab0d',2172,724,'lever incline chest press v. 2','1479','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3972a17a-4b27-4884-a7e4-f225d7479f96

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Brustdruck am schrägen Hebel mit Rückenstütze
Summary: Die obere Brust bei ansteigender Druckbahn kräftigen
Purpose: Die obere Brust bei ansteigender Druckbahn kräftigen
Setup: Die geneigte Rückenlehne nutzen und die Griffe im Obergriff auf Höhe der oberen Brust einstellen lassen.
Starting position: Die geneigte Rückenlehne nutzen und die Griffe im Obergriff auf Höhe der oberen Brust einstellen lassen.
Ordered execution: 1. Die geneigte Rückenlehne nutzen und die Griffe im Obergriff auf Höhe der oberen Brust einstellen lassen.
2. Die Hebel schräg nach vorne oben führen und den Rücken angelegt lassen.
3. Die Ellenbogen neben den Rumpf zurückführen und die Griffe oberhalb der Brust abfangen.
Finish and reset: Die Ellenbogen neben den Rumpf zurückführen und die Griffe oberhalb der Brust abfangen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben über den Unterarmen; Nur unter direkter Aufsicht nach Einrichten der Lehne üben und bei Hohlkreuz stoppen
Quality criteria: Die Handgelenke bleiben über den Unterarmen. Nur unter direkter Aufsicht nach Einrichten der Lehne üben und bei Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben über den Unterarmen. Mit kürzerem Rückweg drücken.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach Einrichten der Lehne üben und bei Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach Einrichten der Lehne üben und bei Hohlkreuz stoppen.
Fallback: Mit kürzerem Rückweg drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Back-supported incline lever chest press
Summary: Work the upper chest on an ascending press path
Purpose: Work the upper chest on an ascending press path
Setup: Use the inclined backrest and have the overhand grips set level with the upper chest.
Starting position: Use the inclined backrest and have the overhand grips set level with the upper chest.
Ordered execution: 1. Use the inclined backrest and have the overhand grips set level with the upper chest.
2. Drive the levers diagonally forward and up while maintaining back contact.
3. Return the elbows beside the trunk and catch the handles above the chest.
Finish and reset: Return the elbows beside the trunk and catch the handles above the chest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stack wrists over forearms; Use direct supervision with the backrest fitted and stop if the back arches
Quality criteria: Stack wrists over forearms. Use direct supervision with the backrest fitted and stop if the back arches.
Common mistakes and corrections: Control is lost. → Stack wrists over forearms. Press with less return travel.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with the backrest fitted and stop if the back arches.
Prerequisites: Understand the stop signal. Use direct supervision with the backrest fitted and stop if the back arches.
Fallback: Press with less return travel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Inclined backrest seated press from upper chest, press diagonally up and forward then back.'),
  ('named/chestnut/standing-v1.png','b6fa24971c602d0d6c34fff63d89b3b0e36fcdce3abec9a9b663ebe3f7e83727',2172,724,'light lever standing chest press','3758','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 09143d3e-1a0a-4d1d-9905-162ddf05442c

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Leichter Brustdruck am Hebel im Schrittstand
Summary: Im Stand gegen den Hebel drücken und den Rumpf stabilisieren
Purpose: Im Stand gegen den Hebel drücken und den Rumpf stabilisieren
Setup: Im kurzen Schrittstand zwischen den Pressarmen aufstellen und die Griffe auf Brusthöhe von oben fassen.
Starting position: Im kurzen Schrittstand zwischen den Pressarmen aufstellen und die Griffe auf Brusthöhe von oben fassen.
Ordered execution: 1. Im kurzen Schrittstand zwischen den Pressarmen aufstellen und die Griffe auf Brusthöhe von oben fassen.
2. Die Griffe mit leichtem Widerstand nach vorne drücken und den Rumpf mittig halten.
3. Beide Hände gleichzeitig zur Brust zurückführen und die Hebel sicher ablegen.
Finish and reset: Beide Hände gleichzeitig zur Brust zurückführen und die Hebel sicher ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Füße behalten Bodenkontakt; Nur unter direkter Aufsicht nach stabilem Standtest üben und bei Ausfallschritt abbrechen
Quality criteria: Beide Füße behalten Bodenkontakt. Nur unter direkter Aufsicht nach stabilem Standtest üben und bei Ausfallschritt abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Füße behalten Bodenkontakt. Den Druckweg verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Standtest üben und bei Ausfallschritt abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Standtest üben und bei Ausfallschritt abbrechen.
Fallback: Den Druckweg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Light split-stance lever chest press
Summary: Brace the trunk while pressing from standing
Purpose: Brace the trunk while pressing from standing
Setup: Take a short staggered stance between the press arms and grip the handles from above at chest height.
Starting position: Take a short staggered stance between the press arms and grip the handles from above at chest height.
Ordered execution: 1. Take a short staggered stance between the press arms and grip the handles from above at chest height.
2. Press forward against light resistance holding the torso centered.
3. Return both hands together toward the chest and park the levers securely.
Finish and reset: Return both hands together toward the chest and park the levers securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain ground contact with both feet; Require direct supervision after testing balance and stop if a recovery step is needed
Quality criteria: Maintain ground contact with both feet. Require direct supervision after testing balance and stop if a recovery step is needed.
Common mistakes and corrections: Control is lost. → Maintain ground contact with both feet. Shorten the press.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision after testing balance and stop if a recovery step is needed.
Prerequisites: Understand the stop signal. Require direct supervision after testing balance and stop if a recovery step is needed.
Fallback: Shorten the press
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing short split stance at standing lever chest press, press two handles straight forward then back.'),
  ('named/chestnut/chest-v1.png','861fc0875a253dc6a43193c689c3eb64b4d634a8047093f051afc447ad30a80c',2172,724,'machine inner chest press','1301','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e7cc54d2-12c9-4049-a984-0507e33eeedb

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Waagerechte Brustpresse mit zusammenlaufenden Griffen
Summary: Beide Arme vor der Brust zusammenführen
Purpose: Beide Arme vor der Brust zusammenführen
Setup: Den Sitz so anpassen dass die Griffe neben der Brust liegen und die Ellenbogen bequem gebeugt sind.
Starting position: Den Sitz so anpassen dass die Griffe neben der Brust liegen und die Ellenbogen bequem gebeugt sind.
Ordered execution: 1. Den Sitz so anpassen dass die Griffe neben der Brust liegen und die Ellenbogen bequem gebeugt sind.
2. Die Griffe waagerecht nach vorne und etwas zueinander drücken.
3. Den Hebeln langsam nach außen folgen und stoppen sobald die Oberarme neben dem Rumpf liegen.
Finish and reset: Den Hebeln langsam nach außen folgen und stoppen sobald die Oberarme neben dem Rumpf liegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Hinterkopf bleibt über dem Brustkorb; Nur unter direkter Aufsicht mit geprüftem Startwinkel üben und bei ungleichem Druck abbrechen
Quality criteria: Der Hinterkopf bleibt über dem Brustkorb. Nur unter direkter Aufsicht mit geprüftem Startwinkel üben und bei ungleichem Druck abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Hinterkopf bleibt über dem Brustkorb. Weniger weit öffnen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit geprüftem Startwinkel üben und bei ungleichem Druck abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit geprüftem Startwinkel üben und bei ungleichem Druck abbrechen.
Fallback: Weniger weit öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Horizontal converging chest press
Summary: Bring the arms together in front of the chest
Purpose: Bring the arms together in front of the chest
Setup: Set the seat with the handles beside the chest and elbows comfortably bent.
Starting position: Set the seat with the handles beside the chest and elbows comfortably bent.
Ordered execution: 1. Set the seat with the handles beside the chest and elbows comfortably bent.
2. Press the handles forward horizontally and slightly inward.
3. Follow the levers slowly outward and stop once the upper arms are beside the trunk.
Finish and reset: Follow the levers slowly outward and stop once the upper arms are beside the trunk.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head over the rib cage; Use direct supervision with the start angle checked and stop for uneven pressure
Quality criteria: Keep the head over the rib cage. Use direct supervision with the start angle checked and stop for uneven pressure.
Common mistakes and corrections: Control is lost. → Keep the head over the rib cage. Open less widely.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with the start angle checked and stop for uneven pressure.
Prerequisites: Understand the stop signal. Use direct supervision with the start angle checked and stop for uneven pressure.
Fallback: Open less widely
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated chest press, bent elbows, press lever handles forward toward center, then back.'),
  ('named/chestnut/fly-v1.png','235c88fc15951d88b76e64b7699fcd748bbf37e5874e09fbc80760ec5954987e',2172,724,'lever seated fly','0596','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 69baecdc-2dd6-4bef-89a8-19f4cd400d38

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Drücken / Push

German exercise reference
Name: Brustfliegende an der Hebelmaschine im Sitz
Summary: Die Brust mit gleichbleibender Ellenbogenbeugung belasten
Purpose: Die Brust mit gleichbleibender Ellenbogenbeugung belasten
Setup: Mit angelehntem Rücken sitzen und die seitlichen Griffe knapp unter Schulterhöhe mit weichen Ellenbogen umfassen.
Starting position: Mit angelehntem Rücken sitzen und die seitlichen Griffe knapp unter Schulterhöhe mit weichen Ellenbogen umfassen.
Ordered execution: 1. Mit angelehntem Rücken sitzen und die seitlichen Griffe knapp unter Schulterhöhe mit weichen Ellenbogen umfassen.
2. Die Arme in einem Bogen vor der Brust fast zusammenführen.
3. Die Arme kontrolliert öffnen und auf Höhe des Rumpfs anhalten.
Finish and reset: Die Arme kontrolliert öffnen und auf Höhe des Rumpfs anhalten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Ellenbogenwinkel bleibt nahezu gleich; Nur unter direkter Aufsicht nach Prüfung der Öffnungsweite üben und bei Schulterziehen stoppen
Quality criteria: Der Ellenbogenwinkel bleibt nahezu gleich. Nur unter direkter Aufsicht nach Prüfung der Öffnungsweite üben und bei Schulterziehen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Ellenbogenwinkel bleibt nahezu gleich. Näher vor der Brust beginnen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach Prüfung der Öffnungsweite üben und bei Schulterziehen stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach Prüfung der Öffnungsweite üben und bei Schulterziehen stoppen.
Fallback: Näher vor der Brust beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated lever chest fly
Summary: Load the chest with a constant elbow bend
Purpose: Load the chest with a constant elbow bend
Setup: Sit against the backrest holding the side handles just below shoulder height with elbows soft.
Starting position: Sit against the backrest holding the side handles just below shoulder height with elbows soft.
Ordered execution: 1. Sit against the backrest holding the side handles just below shoulder height with elbows soft.
2. Sweep the arms in an arc until nearly together in front of the chest.
3. Open the arms under control and stop in line with the torso.
Finish and reset: Open the arms under control and stop in line with the torso.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbow angle nearly constant; Require direct supervision after checking opening width and stop for shoulder pulling
Quality criteria: Keep the elbow angle nearly constant. Require direct supervision after checking opening width and stop for shoulder pulling.
Common mistakes and corrections: Control is lost. → Keep the elbow angle nearly constant. Start closer to the front of the chest.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision after checking opening width and stop for shoulder pulling.
Prerequisites: Understand the stop signal. Require direct supervision after checking opening width and stop for shoulder pulling.
Fallback: Start closer to the front of the chest
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated chest fly lever machine. Arms slightly bent held wide, sweep handles together in front, then open.'),
  ('named/chestnut/side-v1.png','67ae87bd23704c933d850227ae572e4cc7f9676c0795516831c3fd2e30132a00',2172,724,'lever lateral raise','0584','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: af48aed6-78fa-4073-9c1e-bd67b67cbbfb

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Trapezmuskel / Trapezius

Movement patterns: Drücken / Push

German exercise reference
Name: Seitheben mit gestützten Oberarmen am Hebel
Summary: Seitliche Schultermuskeln beim Armheben kräftigen
Purpose: Seitliche Schultermuskeln beim Armheben kräftigen
Setup: Im aufrechten Sitz beide Oberarme an die seitlichen Polster legen und die Griffe locker fassen.
Starting position: Im aufrechten Sitz beide Oberarme an die seitlichen Polster legen und die Griffe locker fassen.
Ordered execution: 1. Im aufrechten Sitz beide Oberarme an die seitlichen Polster legen und die Griffe locker fassen.
2. Die Polster seitlich bis unter Schulterhöhe anheben und den Nacken lang halten.
3. Die Hebel langsam bis an die Körperseiten zurückführen.
Finish and reset: Die Hebel langsam bis an die Körperseiten zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben leicht vor dem Rumpf; Unter direkter Aufsicht nach Kontrolle der Achshöhe üben und bei Einklemmen stoppen
Quality criteria: Die Ellenbogen bleiben leicht vor dem Rumpf. Unter direkter Aufsicht nach Kontrolle der Achshöhe üben und bei Einklemmen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben leicht vor dem Rumpf. Die Arme weniger hoch heben.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nach Kontrolle der Achshöhe üben und bei Einklemmen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nach Kontrolle der Achshöhe üben und bei Einklemmen stoppen.
Fallback: Die Arme weniger hoch heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Lever lateral raise with upper arm pads
Summary: Strengthen the sides of the shoulders while lifting the arms
Purpose: Strengthen the sides of the shoulders while lifting the arms
Setup: Sit upright with both upper arms against the side pads and hold the grips lightly.
Starting position: Sit upright with both upper arms against the side pads and hold the grips lightly.
Ordered execution: 1. Sit upright with both upper arms against the side pads and hold the grips lightly.
2. Lift the pads out to the sides below shoulder height keeping the neck long.
3. Lower the levers slowly back to the sides of the body.
Finish and reset: Lower the levers slowly back to the sides of the body.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbows just forward of the torso; Use direct supervision with pivot height checked and stop if pinching occurs
Quality criteria: Keep the elbows just forward of the torso. Use direct supervision with pivot height checked and stop if pinching occurs.
Common mistakes and corrections: Control is lost. → Keep the elbows just forward of the torso. Lift the arms less high.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with pivot height checked and stop if pinching occurs.
Prerequisites: Understand the stop signal. Use direct supervision with pivot height checked and stop if pinching occurs.
Fallback: Lift the arms less high
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated lateral raise machine pads outside upper arms. Raise bent arms to sides below shoulder height then lower.'),
  ('named/chestnut/overhead-v1.png','3ee5b0fc013b9bf09f17dbeded234671c0be51c17a91733085ef586f58f5a004',2172,724,'lever military press','0587','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c9415650-29e1-408d-9161-8f43422077d9

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Trapezmuskel / Trapezius, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Senkrechtes Schulterdrücken am Hebel im Obergriff
Summary: Über Kopf drücken und den Rücken stabil halten
Purpose: Über Kopf drücken und den Rücken stabil halten
Setup: Am senkrechten Pressgerät mit Rückenstütze die Griffe knapp über den Schultern etwas weiter als schulterbreit nehmen.
Starting position: Am senkrechten Pressgerät mit Rückenstütze die Griffe knapp über den Schultern etwas weiter als schulterbreit nehmen.
Ordered execution: 1. Am senkrechten Pressgerät mit Rückenstütze die Griffe knapp über den Schultern etwas weiter als schulterbreit nehmen.
2. Beide Griffe vor dem Kopf nach oben drücken und die Arme fast strecken.
3. Die Hebel langsam zur Schulterhöhe absenken und die Unterarme senkrecht halten.
Finish and reset: Die Hebel langsam zur Schulterhöhe absenken und die Unterarme senkrecht halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben über dem Becken; Nur unter direkter Aufsicht mit freier Überkopfbewegung üben und bei Rückenausweichen anhalten
Quality criteria: Die Rippen bleiben über dem Becken. Nur unter direkter Aufsicht mit freier Überkopfbewegung üben und bei Rückenausweichen anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben über dem Becken. Einen kleineren Druckweg nutzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit freier Überkopfbewegung üben und bei Rückenausweichen anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit freier Überkopfbewegung üben und bei Rückenausweichen anhalten.
Fallback: Einen kleineren Druckweg nutzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Vertical overhand lever shoulder press
Summary: Press overhead with a stable back
Purpose: Press overhead with a stable back
Setup: Sit against the vertical press backrest taking the handles just above the shoulders slightly wider than shoulder width.
Starting position: Sit against the vertical press backrest taking the handles just above the shoulders slightly wider than shoulder width.
Ordered execution: 1. Sit against the vertical press backrest taking the handles just above the shoulders slightly wider than shoulder width.
2. Press both handles upward in front of the head until the arms are nearly straight.
3. Lower slowly to shoulder height keeping the forearms upright.
Finish and reset: Lower slowly to shoulder height keeping the forearms upright.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ribs over the pelvis; Require direct supervision with free overhead motion and stop if the back shifts
Quality criteria: Keep the ribs over the pelvis. Require direct supervision with free overhead motion and stop if the back shifts.
Common mistakes and corrections: Control is lost. → Keep the ribs over the pelvis. Use a smaller press range.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision with free overhead motion and stop if the back shifts.
Prerequisites: Understand the stop signal. Require direct supervision with free overhead motion and stop if the back shifts.
Fallback: Use a smaller press range
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated upright lever overhead press. Wide horizontal grips above shoulders, press overhead then lower.'),
  ('named/chestnut/one-v1.png','224f526d45acabee24852daaba50c8f7e6522bc7cd199d56b79c8f38050c8cbd',2172,724,'lever one arm shoulder press','0590','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c8b17311-91d8-4943-89b2-52c14813a719

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einseitiges Schulterdrücken am unabhängigen Hebel
Summary: Über Kopf drücken ohne zur Seite zu kippen
Purpose: Über Kopf drücken ohne zur Seite zu kippen
Setup: Mit Rückenstütze an getrennten Pressarmen sitzen und einen Griff vor der Schulter mit senkrechtem Unterarm halten.
Starting position: Mit Rückenstütze an getrennten Pressarmen sitzen und einen Griff vor der Schulter mit senkrechtem Unterarm halten.
Ordered execution: 1. Mit Rückenstütze an getrennten Pressarmen sitzen und einen Griff vor der Schulter mit senkrechtem Unterarm halten.
2. Den einzelnen Hebel gerade hochdrücken und beide Sitzbeinhöcker belasten.
3. Den Griff langsam zurückführen und vor dem Seitenwechsel vollständig ablegen.
Finish and reset: Den Griff langsam zurückführen und vor dem Seitenwechsel vollständig ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die freie Hand hält den festen Seitengriff; Nur unter direkter Aufsicht nach stabilem beidarmigem Drücken üben und bei Seitneigung abbrechen
Quality criteria: Die freie Hand hält den festen Seitengriff. Nur unter direkter Aufsicht nach stabilem beidarmigem Drücken üben und bei Seitneigung abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die freie Hand hält den festen Seitengriff. Beidarmig mit geringer Last drücken.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem beidarmigem Drücken üben und bei Seitneigung abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem beidarmigem Drücken üben und bei Seitneigung abbrechen.
Fallback: Beidarmig mit geringer Last drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm independent lever shoulder press
Summary: Press overhead without leaning sideways
Purpose: Press overhead without leaning sideways
Setup: Sit supported at independent press arms and hold one grip in front of the shoulder with the forearm upright.
Starting position: Sit supported at independent press arms and hold one grip in front of the shoulder with the forearm upright.
Ordered execution: 1. Sit supported at independent press arms and hold one grip in front of the shoulder with the forearm upright.
2. Press one lever straight up with weight on both sitting bones.
3. Return the handle slowly and park it completely before switching sides.
Finish and reset: Return the handle slowly and park it completely before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the free hand on the fixed side handle; Require direct supervision after stable two-arm presses and stop for side lean
Quality criteria: Rest the free hand on the fixed side handle. Require direct supervision after stable two-arm presses and stop for side lean.
Common mistakes and corrections: Control is lost. → Rest the free hand on the fixed side handle. Press lightly with both arms.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision after stable two-arm presses and stop for side lean.
Prerequisites: Understand the stop signal. Require direct supervision after stable two-arm presses and stop for side lean.
Fallback: Press lightly with both arms
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated independent overhead press, right arm presses one handle upward, then lowers, other hand on seat handle.'),
  ('named/chestnut/diagonal-v1.png','ab197f0bebe7abb5eacc1fcabf55e19bfc83c27e774d33d548af8a1c0f4afc28',2149,732,'lever shoulder press v. 2','0869','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 114a91d4-7454-41fb-a117-d4ec5fc542f1

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Brust / Chest, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push

German exercise reference
Name: Schulterdrücken am vorwärts geneigten Hebel
Summary: Die Schultern schräg nach oben belasten
Purpose: Die Schultern schräg nach oben belasten
Setup: Die steile Rückenlehne einstellen und die Griffe am nach vorne laufenden Hebel vor den Schultern fassen.
Starting position: Die steile Rückenlehne einstellen und die Griffe am nach vorne laufenden Hebel vor den Schultern fassen.
Ordered execution: 1. Die steile Rückenlehne einstellen und die Griffe am nach vorne laufenden Hebel vor den Schultern fassen.
2. Mit stabilem Rücken beide Hände nach oben und leicht vor den Kopf drücken.
3. Langsam zum bequemen Schulterwinkel zurückkehren und den Hebel ablegen.
Finish and reset: Langsam zum bequemen Schulterwinkel zurückkehren und den Hebel ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen zeigen leicht nach vorne; Unter direkter Aufsicht nur bei passender Hebelrichtung beginnen und bei Nackenspannung stoppen
Quality criteria: Die Ellenbogen zeigen leicht nach vorne. Unter direkter Aufsicht nur bei passender Hebelrichtung beginnen und bei Nackenspannung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen zeigen leicht nach vorne. Die Hebel weniger tief absenken.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nur bei passender Hebelrichtung beginnen und bei Nackenspannung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nur bei passender Hebelrichtung beginnen und bei Nackenspannung stoppen.
Fallback: Die Hebel weniger tief absenken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Forward angled lever shoulder press
Summary: Load the shoulders on an upward diagonal
Purpose: Load the shoulders on an upward diagonal
Setup: Adjust the steep backrest and take the forward-traveling lever grips in front of the shoulders.
Starting position: Adjust the steep backrest and take the forward-traveling lever grips in front of the shoulders.
Ordered execution: 1. Adjust the steep backrest and take the forward-traveling lever grips in front of the shoulders.
2. With the back steady press both hands up and slightly ahead of the head.
3. Return slowly to a comfortable shoulder angle and park the lever.
Finish and reset: Return slowly to a comfortable shoulder angle and park the lever.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbows pointing slightly forward; Use direct supervision with a suitable lever direction and stop for neck tension
Quality criteria: Keep elbows pointing slightly forward. Use direct supervision with a suitable lever direction and stop for neck tension.
Common mistakes and corrections: Control is lost. → Keep elbows pointing slightly forward. Lower the handles less far.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with a suitable lever direction and stop for neck tension.
Prerequisites: Understand the stop signal. Use direct supervision with a suitable lever direction and stop for neck tension.
Fallback: Lower the handles less far
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Steep back support. Both handles at shoulders then press up slightly forward above head then return.'),
  ('named/chestnut/shrug-v1.png','4367e725a4d7e17e3f15e5cbb826a680a850b87bc66d202ddf1dd0e161f2a924',2149,732,'lever gripless shrug','0580','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d2090cff-1ff0-4d34-8c96-cb6ad1547109

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Trapezmuskel / Trapezius, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Schulterheben im Sitz mit seitlichen Parallelgriffen
Summary: Den oberen Trapezmuskel bei langen Armen einsetzen
Purpose: Den oberen Trapezmuskel bei langen Armen einsetzen
Setup: Aufrecht zwischen den Hebeln sitzen und mit einander zugewandten Handflächen die seitlichen Griffe nehmen.
Starting position: Aufrecht zwischen den Hebeln sitzen und mit einander zugewandten Handflächen die seitlichen Griffe nehmen.
Ordered execution: 1. Aufrecht zwischen den Hebeln sitzen und mit einander zugewandten Handflächen die seitlichen Griffe nehmen.
2. Beide Schultern gerade ein Stück nach oben ziehen und die Ellenbogen lang lassen.
3. Die Griffe mit sinkenden Schultern langsam zum Startpunkt führen.
Finish and reset: Die Griffe mit sinkenden Schultern langsam zum Startpunkt führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Kopf bleibt mittig ohne Schulterkreisen; Unter direkter Aufsicht bei passender Griffweite üben und bei Nackendruck stoppen
Quality criteria: Der Kopf bleibt mittig ohne Schulterkreisen. Unter direkter Aufsicht bei passender Griffweite üben und bei Nackendruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Kopf bleibt mittig ohne Schulterkreisen. Die Schultern weniger hoch ziehen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht bei passender Griffweite üben und bei Nackendruck stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht bei passender Griffweite üben und bei Nackendruck stoppen.
Fallback: Die Schultern weniger hoch ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated lever shrug with neutral side grips
Summary: Engage the upper trapezius with long arms
Purpose: Engage the upper trapezius with long arms
Setup: Sit upright between the levers taking the side handles with palms facing inward.
Starting position: Sit upright between the levers taking the side handles with palms facing inward.
Ordered execution: 1. Sit upright between the levers taking the side handles with palms facing inward.
2. Lift both shoulders straight up a short distance with long elbows.
3. Return the handles slowly by lowering the shoulders.
Finish and reset: Return the handles slowly by lowering the shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head centered and avoid rolling the shoulders; Use direct supervision with a fitting grip width and stop for neck pressure
Quality criteria: Keep the head centered and avoid rolling the shoulders. Use direct supervision with a fitting grip width and stop for neck pressure.
Common mistakes and corrections: Control is lost. → Keep the head centered and avoid rolling the shoulders. Lift the shoulders less.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with a fitting grip width and stop for neck pressure.
Prerequisites: Understand the stop signal. Use direct supervision with a fitting grip width and stop for neck pressure.
Fallback: Lift the shoulders less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on machine, straight arms low neutral grip by hips. Shrug shoulders up a little, then down.'),
  ('named/chestnut/front-v2.png','764cab931d889e1b29cd3f7c7403917c83fbbb43521152b50448156bc2a5cfc3',2172,724,'lever shrug','0604','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c2705249-2bfb-4cd3-958a-34dff81cfe00

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Trapezmuskel / Trapezius, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Schulterheben im Sitz mit vorderem Obergriff
Summary: Beide Schultern mit Griffen vor den Oberschenkeln anheben
Purpose: Beide Schultern mit Griffen vor den Oberschenkeln anheben
Setup: Am Rückenpolster sitzen und die tiefen Quergriffe vor den Oberschenkeln von oben greifen.
Starting position: Am Rückenpolster sitzen und die tiefen Quergriffe vor den Oberschenkeln von oben greifen.
Ordered execution: 1. Am Rückenpolster sitzen und die tiefen Quergriffe vor den Oberschenkeln von oben greifen.
2. Durch Schulterheben die Griffe wenige Zentimeter aufwärts führen und die Arme lang halten.
3. Mit ruhigem Kopf die Schultern gleichmäßig nach unten gleiten lassen.
Finish and reset: Mit ruhigem Kopf die Schultern gleichmäßig nach unten gleiten lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände folgen nur der Schulterbewegung; Nur unter direkter Aufsicht mit freier Griffbahn üben und bei Kopfvorschub anhalten
Quality criteria: Die Hände folgen nur der Schulterbewegung. Nur unter direkter Aufsicht mit freier Griffbahn üben und bei Kopfvorschub anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände folgen nur der Schulterbewegung. Den Hebel nur leicht anheben.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit freier Griffbahn üben und bei Kopfvorschub anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit freier Griffbahn üben und bei Kopfvorschub anhalten.
Fallback: Den Hebel nur leicht anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated machine shrug with front overhand grips
Summary: Lift both shoulders with handles in front of the thighs
Purpose: Lift both shoulders with handles in front of the thighs
Setup: Sit against the backrest and grasp the low horizontal grips in front of the thighs from above.
Starting position: Sit against the backrest and grasp the low horizontal grips in front of the thighs from above.
Ordered execution: 1. Sit against the backrest and grasp the low horizontal grips in front of the thighs from above.
2. Raise the grips a few centimeters by lifting the shoulders with arms long.
3. Keep the head still and let the shoulders glide down evenly.
Finish and reset: Keep the head still and let the shoulders glide down evenly.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Let the hands follow only the shoulder movement; Require direct supervision with a clear handle path and stop if the head moves forward
Quality criteria: Let the hands follow only the shoulder movement. Require direct supervision with a clear handle path and stop if the head moves forward.
Common mistakes and corrections: Control is lost. → Let the hands follow only the shoulder movement. Raise the lever just a little.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision with a clear handle path and stop if the head moves forward.
Prerequisites: Understand the stop signal. Require direct supervision with a clear handle path and stop if the head moves forward.
Fallback: Raise the lever just a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated holding overhand horizontal lever grips in front of thighs with long arms. Lift shoulders then release. Side three quarter view clearly showing a single horizontal bar ACROSS the front of the thighs, both straight arms holding this continuous bar in front with palms toward thighs. Shrug without bending elbows.'),
  ('named/chestnut/open-v1.png','6ddb742ed3421db2b5cc7a3713280c92f01bef09fd04ba7764fd4441cc1a1f4f',2172,724,'lever seated reverse fly','0602','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: bc7af8b4-6818-48f5-a641-3eeb72c00523

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Trapezmuskel / Trapezius, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Rückwärtiges Armöffnen am Hebel im Obergriff
Summary: Die hinteren Schultern beim Öffnen kräftigen
Purpose: Die hinteren Schultern beim Öffnen kräftigen
Setup: Mit Brustkontakt zum Polster die Quergriffe vor dem Körper im Obergriff nehmen.
Starting position: Mit Brustkontakt zum Polster die Quergriffe vor dem Körper im Obergriff nehmen.
Ordered execution: 1. Mit Brustkontakt zum Polster die Quergriffe vor dem Körper im Obergriff nehmen.
2. Die Arme mit weichen Ellenbogen bis knapp vor die Schulterlinie nach außen führen.
3. Die Hebel unter Spannung wieder vor der Brust zusammenführen.
Finish and reset: Die Hebel unter Spannung wieder vor der Brust zusammenführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben tief und der Brustkorb ruhig; Unter direkter Aufsicht mit angepasster Sitzhöhe üben und bei Schulterklemmen abbrechen
Quality criteria: Die Schultern bleiben tief und der Brustkorb ruhig. Unter direkter Aufsicht mit angepasster Sitzhöhe üben und bei Schulterklemmen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben tief und der Brustkorb ruhig. Nur den ersten Teil des Bogens nutzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit angepasster Sitzhöhe üben und bei Schulterklemmen abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit angepasster Sitzhöhe üben und bei Schulterklemmen abbrechen.
Fallback: Nur den ersten Teil des Bogens nutzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhand reverse lever fly
Summary: Strengthen the rear shoulders as the arms open
Purpose: Strengthen the rear shoulders as the arms open
Setup: Rest the chest against the pad and take the horizontal grips in front with palms down.
Starting position: Rest the chest against the pad and take the horizontal grips in front with palms down.
Ordered execution: 1. Rest the chest against the pad and take the horizontal grips in front with palms down.
2. Open the arms with soft elbows stopping just ahead of the shoulder line.
3. Guide the levers together again in front of the chest under tension.
Finish and reset: Guide the levers together again in front of the chest under tension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders low and the chest still; Use direct supervision with a fitted seat height and stop for shoulder pinching
Quality criteria: Keep the shoulders low and the chest still. Use direct supervision with a fitted seat height and stop for shoulder pinching.
Common mistakes and corrections: Control is lost. → Keep the shoulders low and the chest still. Use only the first part of the arc.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with a fitted seat height and stop for shoulder pinching.
Prerequisites: Understand the stop signal. Use direct supervision with a fitted seat height and stop for shoulder pinching.
Fallback: Use only the first part of the arc
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Chest supported, palms down on horizontal grips. Arms forward, open out to sides, close again.'),
  ('named/chestnut/parallel-v1.png','6d8a3106c4e6b998bbd20483953345998fe8c2176faf0a5a41f86a7ebd0fb32a',2172,724,'lever seated reverse fly (parallel grip)','0601','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a39dbcf6-8988-4894-af06-114c45e47958

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Trapezmuskel / Trapezius, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Rückwärtiges Armöffnen am Hebel mit senkrechten Griffen
Summary: Die hinteren Schultern im Neutralgriff belasten
Purpose: Die hinteren Schultern im Neutralgriff belasten
Setup: Mit aufliegender Brust die senkrechten Griffe vor den Schultern mit Daumen oben umfassen.
Starting position: Mit aufliegender Brust die senkrechten Griffe vor den Schultern mit Daumen oben umfassen.
Ordered execution: 1. Mit aufliegender Brust die senkrechten Griffe vor den Schultern mit Daumen oben umfassen.
2. Beide Hebel seitlich öffnen und die Arme leicht gebeugt knapp vor dem Rumpf halten.
3. Die Hände gebremst nach vorne bringen und die Griffe getrennt halten.
Finish and reset: Die Hände gebremst nach vorne bringen und die Griffe getrennt halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Daumen bleiben nach oben gerichtet; Nur unter direkter Aufsicht nach Begrenzung des Öffnungswegs üben und bei Schulterhochzug anhalten
Quality criteria: Die Daumen bleiben nach oben gerichtet. Nur unter direkter Aufsicht nach Begrenzung des Öffnungswegs üben und bei Schulterhochzug anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Daumen bleiben nach oben gerichtet. Die Hebel weniger weit öffnen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach Begrenzung des Öffnungswegs üben und bei Schulterhochzug anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach Begrenzung des Öffnungswegs üben und bei Schulterhochzug anhalten.
Fallback: Die Hebel weniger weit öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Reverse lever fly with vertical grips
Summary: Load the rear shoulders in a neutral grip
Purpose: Load the rear shoulders in a neutral grip
Setup: Support the chest and take the vertical handles in front of the shoulders with thumbs up.
Starting position: Support the chest and take the vertical handles in front of the shoulders with thumbs up.
Ordered execution: 1. Support the chest and take the vertical handles in front of the shoulders with thumbs up.
2. Open both levers sideways keeping the arms softly bent just ahead of the torso.
3. Brake the hands forward keeping the two grips apart.
Finish and reset: Brake the hands forward keeping the two grips apart.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the thumbs pointing up; Require direct supervision after limiting the opening range and stop if the shoulders shrug
Quality criteria: Keep the thumbs pointing up. Require direct supervision after limiting the opening range and stop if the shoulders shrug.
Common mistakes and corrections: Control is lost. → Keep the thumbs pointing up. Open the levers less.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision after limiting the opening range and stop if the shoulders shrug.
Prerequisites: Understand the stop signal. Require direct supervision after limiting the opening range and stop if the shoulders shrug.
Fallback: Open the levers less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Chest supported, thumbs up gripping vertical handles. Open arms sideways from in front, then return.'),
  ('named/chestnut/lat-v1.png','50170b8931e050082664ff490a049492e8fe8b61495b804034ca91037b3f4e6d',2148,732,'lever front pulldown','0579','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3dcd0d33-3db9-4547-9888-83901dedfe04

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Latzug im Obergriff vor der Brust am Hebel
Summary: Den breiten Rückenmuskel beim Abwärtszug einsetzen
Purpose: Den breiten Rückenmuskel beim Abwärtszug einsetzen
Setup: Mit gesicherten Oberschenkeln sitzen und die oberen Griffe etwas weiter als schulterbreit von oben fassen.
Starting position: Mit gesicherten Oberschenkeln sitzen und die oberen Griffe etwas weiter als schulterbreit von oben fassen.
Ordered execution: 1. Mit gesicherten Oberschenkeln sitzen und die oberen Griffe etwas weiter als schulterbreit von oben fassen.
2. Die Ellenbogen nach unten ziehen und die Griffe vor die obere Brust führen.
3. Die Arme kontrolliert nach oben öffnen und die Schultern aktiv führen.
Finish and reset: Die Arme kontrolliert nach oben öffnen und die Schultern aktiv führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Kopf bleibt hinter der Griffbahn; Unter direkter Aufsicht mit erreichbaren Griffen üben und bei Schwungholen stoppen
Quality criteria: Der Kopf bleibt hinter der Griffbahn. Unter direkter Aufsicht mit erreichbaren Griffen üben und bei Schwungholen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Kopf bleibt hinter der Griffbahn. Den Zugweg verkürzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit erreichbaren Griffen üben und bei Schwungholen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit erreichbaren Griffen üben und bei Schwungholen stoppen.
Fallback: Den Zugweg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Front overhand lever pulldown
Summary: Use the lats during a downward pull
Purpose: Use the lats during a downward pull
Setup: Sit with the thighs supported and take the overhead handles from above just wider than shoulder width.
Starting position: Sit with the thighs supported and take the overhead handles from above just wider than shoulder width.
Ordered execution: 1. Sit with the thighs supported and take the overhead handles from above just wider than shoulder width.
2. Draw the elbows down bringing the grips in front of the upper chest.
3. Let the arms rise under control with active shoulders.
Finish and reset: Let the arms rise under control with active shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head behind the grip path; Use direct supervision with reachable handles and stop if momentum takes over
Quality criteria: Keep the head behind the grip path. Use direct supervision with reachable handles and stop if momentum takes over.
Common mistakes and corrections: Control is lost. → Keep the head behind the grip path. Shorten the pull.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with reachable handles and stop if momentum takes over.
Prerequisites: Understand the stop signal. Use direct supervision with reachable handles and stop if momentum takes over.
Fallback: Shorten the pull
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated thighs under pads, overhand wide lever handles overhead, pull to upper chest then up.'),
  ('named/chestnut/across-v2.png','70e3a8706fd97f6c6974a854e865501d00c74a87333bd8d7e16461e4130dec42',2172,724,'lever one arm lateral wide pulldown','1347','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4b6b95d4-fefa-4e2c-b225-a85c3cfedfa8

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Einarmiger diagonaler Latzug von außen am Hebel
Summary: Den Rücken beim diagonalen Zug stabil belasten
Purpose: Den Rücken beim diagonalen Zug stabil belasten
Setup: Mit Brustkontakt aufrecht sitzen und den hoch außen liegenden Einzelgriff von oben fassen.
Starting position: Mit Brustkontakt aufrecht sitzen und den hoch außen liegenden Einzelgriff von oben fassen.
Ordered execution: 1. Mit Brustkontakt aufrecht sitzen und den hoch außen liegenden Einzelgriff von oben fassen.
2. Den Ellenbogen schräg nach unten zu den seitlichen Rippen ziehen und das Brustbein am Polster halten.
3. Den Hebel nach oben begleiten und vor dem Seitenwechsel absetzen.
Finish and reset: Den Hebel nach oben begleiten und vor dem Seitenwechsel absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben parallel zur Auflage; Nur unter direkter Aufsicht am unabhängigen Hebel üben und bei Rumpfdrehung stoppen
Quality criteria: Die Schultern bleiben parallel zur Auflage. Nur unter direkter Aufsicht am unabhängigen Hebel üben und bei Rumpfdrehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben parallel zur Auflage. Näher an der Mitte greifen lassen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht am unabhängigen Hebel üben und bei Rumpfdrehung stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht am unabhängigen Hebel üben und bei Rumpfdrehung stoppen.
Fallback: Näher an der Mitte greifen lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm diagonal lever pulldown from outside
Summary: Load the back steadily on a diagonal pull
Purpose: Load the back steadily on a diagonal pull
Setup: Sit upright with the chest supported and take the high outside handle from above.
Starting position: Sit upright with the chest supported and take the high outside handle from above.
Ordered execution: 1. Sit upright with the chest supported and take the high outside handle from above.
2. Pull the elbow diagonally down to the side ribs keeping the breastbone on the pad.
3. Follow the lever up and rest it before switching sides.
Finish and reset: Follow the lever up and rest it before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders square to the support; Require direct supervision with an independent lever and stop if the trunk rotates
Quality criteria: Keep the shoulders square to the support. Require direct supervision with an independent lever and stop if the trunk rotates.
Common mistakes and corrections: Control is lost. → Keep the shoulders square to the support. Have the grip set closer to center.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision with an independent lever and stop if the trunk rotates.
Prerequisites: Understand the stop signal. Require direct supervision with an independent lever and stop if the trunk rotates.
Fallback: Have the grip set closer to center
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated chest pad, one high outside handle, draw elbow down toward ribs then up. Strict side view, athlete faces right. Left hand remains hidden behind torso holding low grip. Only RIGHT arm visible. That same arm pulls from overhead to chest, then reaches back overhead.'),
  ('named/chestnut/under-v1.png','f10461aac261832f05af0fc5a7300079ac18676a2b633256dc9445568df110a8',2172,724,'squared reverse grip machine lat pulldown','0673','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 27af4d18-b4ae-4afd-8e53-cde68767c4ce

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Latzug im Untergriff am Hebelgerät
Summary: Die Rücken- und Armbeuger im Untergriff verbinden
Purpose: Die Rücken- und Armbeuger im Untergriff verbinden
Setup: Mit fixierten Oberschenkeln die oberen Griffe schulterbreit mit Handflächen zum Gesicht fassen.
Starting position: Mit fixierten Oberschenkeln die oberen Griffe schulterbreit mit Handflächen zum Gesicht fassen.
Ordered execution: 1. Mit fixierten Oberschenkeln die oberen Griffe schulterbreit mit Handflächen zum Gesicht fassen.
2. Die Ellenbogen dicht vor dem Körper abwärts führen und die Griffe Richtung Schlüsselbein ziehen.
3. Die Hebel langsam nach oben lassen und vor voller Streckung stabilisieren.
Finish and reset: Die Hebel langsam nach oben lassen und vor voller Streckung stabilisieren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Unter direkter Aufsicht mit bequemem Untergriff üben und bei Ellenbogenziehen abbrechen
Quality criteria: Die Handgelenke bleiben gerade. Unter direkter Aufsicht mit bequemem Untergriff üben und bei Ellenbogenziehen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Die untere Zugstrecke verkürzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit bequemem Untergriff üben und bei Ellenbogenziehen abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit bequemem Untergriff üben und bei Ellenbogenziehen abbrechen.
Fallback: Die untere Zugstrecke verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Underhand lever pulldown
Summary: Combine back and elbow flexor work with palms inward
Purpose: Combine back and elbow flexor work with palms inward
Setup: Secure the thighs and grasp the high grips at shoulder width with palms facing the face.
Starting position: Secure the thighs and grasp the high grips at shoulder width with palms facing the face.
Ordered execution: 1. Secure the thighs and grasp the high grips at shoulder width with palms facing the face.
2. Draw the elbows down close in front of the body and pull the grips toward the collarbones.
3. Allow the levers up slowly and steady just before full extension.
Finish and reset: Allow the levers up slowly and steady just before full extension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrists straight; Use direct supervision with a comfortable underhand grip and stop for pulling at the elbow
Quality criteria: Keep the wrists straight. Use direct supervision with a comfortable underhand grip and stop for pulling at the elbow.
Common mistakes and corrections: Control is lost. → Keep the wrists straight. Shorten the bottom of the pull.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with a comfortable underhand grip and stop for pulling at the elbow.
Prerequisites: Understand the stop signal. Use direct supervision with a comfortable underhand grip and stop for pulling at the elbow.
Fallback: Shorten the bottom of the pull
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated palms toward face, grips high shoulder width, pull to collarbones then return overhead.'),
  ('named/chestnut/pullover-v1.png','f8a845e1dcbcdbac4e2e16659de8f77d8c12ef438599c3e0f50375d2fb9c13ec',2172,724,'lever pullover','2285','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cb6bbf79-0a34-4576-bab0-461bfbf826f2

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Brust / Chest, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Ziehen / Pull

German exercise reference
Name: Überzug im Sitz am Schulterhebel
Summary: Den breiten Rückenmuskel bei fast festem Ellenbogenwinkel einsetzen
Purpose: Den breiten Rückenmuskel bei fast festem Ellenbogenwinkel einsetzen
Setup: Den Rücken anlegen und die Griffe am begrenzten oberen Anschlag vor dem Kopf mit leicht gebeugten Armen übernehmen.
Starting position: Den Rücken anlegen und die Griffe am begrenzten oberen Anschlag vor dem Kopf mit leicht gebeugten Armen übernehmen.
Ordered execution: 1. Den Rücken anlegen und die Griffe am begrenzten oberen Anschlag vor dem Kopf mit leicht gebeugten Armen übernehmen.
2. Die Hebel im Bogen vor dem Körper bis in Richtung Bauch ziehen und die Rippen ruhig halten.
3. Dem Bogen kontrolliert nach oben folgen und vor starkem Schulterzug stoppen.
Finish and reset: Dem Bogen kontrolliert nach oben folgen und vor starkem Schulterzug stoppen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Arme behalten ihre leichte Beugung; Nur unter direkter Aufsicht mit geübter Einstiegshilfe beginnen und bei abhebendem Rücken anhalten
Quality criteria: Die Arme behalten ihre leichte Beugung. Nur unter direkter Aufsicht mit geübter Einstiegshilfe beginnen und bei abhebendem Rücken anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Arme behalten ihre leichte Beugung. Den oberen Startwinkel verkleinern.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit geübter Einstiegshilfe beginnen und bei abhebendem Rücken anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit geübter Einstiegshilfe beginnen und bei abhebendem Rücken anhalten.
Fallback: Den oberen Startwinkel verkleinern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated shoulder-lever pullover
Summary: Engage the lats at a nearly fixed elbow angle
Purpose: Engage the lats at a nearly fixed elbow angle
Setup: Support the back and take the grips at the limited upper stop in front of the head with arms slightly bent.
Starting position: Support the back and take the grips at the limited upper stop in front of the head with arms slightly bent.
Ordered execution: 1. Support the back and take the grips at the limited upper stop in front of the head with arms slightly bent.
2. Sweep the levers down in front toward the abdomen keeping the ribs still.
3. Follow the arc upward under control stopping before a strong shoulder stretch.
Finish and reset: Follow the arc upward under control stopping before a strong shoulder stretch.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Retain a slight elbow bend; Require direct supervision with a rehearsed entry aid and stop if the back lifts away
Quality criteria: Retain a slight elbow bend. Require direct supervision with a rehearsed entry aid and stop if the back lifts away.
Common mistakes and corrections: Control is lost. → Retain a slight elbow bend. Reduce the top starting angle.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision with a rehearsed entry aid and stop if the back lifts away.
Prerequisites: Understand the stop signal. Require direct supervision with a rehearsed entry aid and stop if the back lifts away.
Fallback: Reduce the top starting angle
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated with backrest. Hands on lever grips above and forward, nearly straight arms sweep down toward belly and return.'),
  ('named/chestnut/high-v1.png','edab08a370b190f66247fd5254fc43a43d163e20c9a37ae6c6f9372a2ab203f0',2172,724,'lever high row','0581','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 603150ef-65d8-4329-87d0-0e094e2ed05c

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Latissimus / Lats, secondary: Hintere Schulter / Rear Deltoids

Movement patterns: Ziehen / Pull

German exercise reference
Name: Hohes Rudern mit Brustauflage am Hebel
Summary: Den oberen Rücken mit weiter Ellenbogenführung belasten
Purpose: Den oberen Rücken mit weiter Ellenbogenführung belasten
Setup: Den Brustkorb anlegen und die hohen Griffe im Obergriff etwas weiter als schulterbreit nehmen.
Starting position: Den Brustkorb anlegen und die hohen Griffe im Obergriff etwas weiter als schulterbreit nehmen.
Ordered execution: 1. Den Brustkorb anlegen und die hohen Griffe im Obergriff etwas weiter als schulterbreit nehmen.
2. Beide Ellenbogen schräg nach hinten außen führen und die Griffe zur oberen Brust ziehen.
3. Die Arme nach vorne öffnen und den Brustkontakt halten.
Finish and reset: Die Arme nach vorne öffnen und den Brustkontakt halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben unter den Schultern; Unter direkter Aufsicht mit passender Griffhöhe üben und bei Schulterdruck anhalten
Quality criteria: Die Ellenbogen bleiben unter den Schultern. Unter direkter Aufsicht mit passender Griffhöhe üben und bei Schulterdruck anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben unter den Schultern. Die Ellenbogen näher am Rumpf führen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit passender Griffhöhe üben und bei Schulterdruck anhalten.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit passender Griffhöhe üben und bei Schulterdruck anhalten.
Fallback: Die Ellenbogen näher am Rumpf führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Chest-supported high lever row
Summary: Load the upper back with a wider elbow path
Purpose: Load the upper back with a wider elbow path
Setup: Support the chest and take the high overhand grips slightly wider than shoulder width.
Starting position: Support the chest and take the high overhand grips slightly wider than shoulder width.
Ordered execution: 1. Support the chest and take the high overhand grips slightly wider than shoulder width.
2. Draw both elbows back and out on a diagonal pulling the grips toward the upper chest.
3. Open the arms forward maintaining chest contact.
Finish and reset: Open the arms forward maintaining chest contact.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbows below the shoulders; Use direct supervision with the grip height fitted and stop for shoulder pressure
Quality criteria: Keep the elbows below the shoulders. Use direct supervision with the grip height fitted and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the elbows below the shoulders. Keep the elbows closer to the torso.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with the grip height fitted and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Use direct supervision with the grip height fitted and stop for shoulder pressure.
Fallback: Keep the elbows closer to the torso
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated chest support, high wide handles. Pull both elbows out and back to upper chest then release.'),
  ('named/chestnut/close-v1.png','2dd0877e9f0741b2eafc2001f240d407d34408aab9e7849572a8afaaffe1ea7c',2172,724,'lever narrow grip seated row','0571','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 024338a8-bfaf-4b50-adec-79f05ecad498

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Enges Rudern mit Parallelgriffen am Sitzhebel
Summary: Mit körpernahen Ellenbogen zum Bauch ziehen
Purpose: Mit körpernahen Ellenbogen zum Bauch ziehen
Setup: Mit aufgestellten Füßen und leicht vorgeneigtem Rumpf die engen Parallelgriffe am Hebel nehmen.
Starting position: Mit aufgestellten Füßen und leicht vorgeneigtem Rumpf die engen Parallelgriffe am Hebel nehmen.
Ordered execution: 1. Mit aufgestellten Füßen und leicht vorgeneigtem Rumpf die engen Parallelgriffe am Hebel nehmen.
2. Beide Hände Richtung Bauch führen und die Ellenbogen dicht an den Rippen vorbeiziehen.
3. Die Arme gebremst nach vorne öffnen und den Rumpfwinkel halten.
Finish and reset: Die Arme gebremst nach vorne öffnen und den Rumpfwinkel halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handflächen zeigen zueinander; Unter direkter Aufsicht mit stabilem Sitz üben und bei Zurücklehnen stoppen
Quality criteria: Die Handflächen zeigen zueinander. Unter direkter Aufsicht mit stabilem Sitz üben und bei Zurücklehnen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handflächen zeigen zueinander. Den Griffweg verkürzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit stabilem Sitz üben und bei Zurücklehnen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit stabilem Sitz üben und bei Zurücklehnen stoppen.
Fallback: Den Griffweg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close neutral-grip seated lever row
Summary: Pull toward the abdomen with elbows close
Purpose: Pull toward the abdomen with elbows close
Setup: Plant the feet and take the close parallel lever handles with a slight forward lean.
Starting position: Plant the feet and take the close parallel lever handles with a slight forward lean.
Ordered execution: 1. Plant the feet and take the close parallel lever handles with a slight forward lean.
2. Draw both hands toward the abdomen moving the elbows close past the ribs.
3. Let the arms travel forward slowly at the same torso angle.
Finish and reset: Let the arms travel forward slowly at the same torso angle.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the palms facing each other; Use direct supervision with stable seating and stop if leaning back
Quality criteria: Keep the palms facing each other. Use direct supervision with stable seating and stop if leaning back.
Common mistakes and corrections: Control is lost. → Keep the palms facing each other. Shorten grip travel.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with stable seating and stop if leaning back.
Prerequisites: Understand the stop signal. Use direct supervision with stable seating and stop if leaning back.
Fallback: Shorten grip travel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated slight lean, parallel narrow grips. Row to belly elbows close then extend arms.'),
  ('named/chestnut/lateral-v2.png','c2ce5652bdebb869875673a6d8d6ebfcf03158ea50b84454c087f45900a087cc',2172,724,'lever one arm lateral high row','1356','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 29ed012e-3502-4be1-a9cc-469064325786

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einarmiges hohes Rudern am seitlichen Hebel
Summary: Seitlich von oben zur Rippe ziehen
Purpose: Seitlich von oben zur Rippe ziehen
Setup: Aufrecht vor dem Gerät sitzen und einen schräg vor der Schulter liegenden hohen Hebel fassen.
Starting position: Aufrecht vor dem Gerät sitzen und einen schräg vor der Schulter liegenden hohen Hebel fassen.
Ordered execution: 1. Aufrecht vor dem Gerät sitzen und einen schräg vor der Schulter liegenden hohen Hebel fassen.
2. Den Ellenbogen nach hinten unten führen und den Griff seitlich zur Brust ziehen.
3. Den Arm langsam nach vorne oben verlängern und vor dem Seitenwechsel ablegen.
Finish and reset: Den Arm langsam nach vorne oben verlängern und vor dem Seitenwechsel ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die freie Hand stabilisiert am festen Griff; Nur unter direkter Aufsicht bei sicherer Reichweite beginnen und bei Mitdrehen abbrechen
Quality criteria: Die freie Hand stabilisiert am festen Griff. Nur unter direkter Aufsicht bei sicherer Reichweite beginnen und bei Mitdrehen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die freie Hand stabilisiert am festen Griff. Den Hebel näher heranstellen lassen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht bei sicherer Reichweite beginnen und bei Mitdrehen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht bei sicherer Reichweite beginnen und bei Mitdrehen abbrechen.
Fallback: Den Hebel näher heranstellen lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm high row on a lateral lever
Summary: Pull diagonally from above toward the ribs
Purpose: Pull diagonally from above toward the ribs
Setup: Sit upright facing the machine and grasp a high lever diagonally in front of one shoulder.
Starting position: Sit upright facing the machine and grasp a high lever diagonally in front of one shoulder.
Ordered execution: 1. Sit upright facing the machine and grasp a high lever diagonally in front of one shoulder.
2. Drive the elbow down and back drawing the grip toward the side of the chest.
3. Slowly lengthen the arm forward and up and park the lever before switching sides.
Finish and reset: Slowly lengthen the arm forward and up and park the lever before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Use the fixed grip for support with the free hand; Require direct supervision with a safe reach and stop for torso rotation
Quality criteria: Use the fixed grip for support with the free hand. Require direct supervision with a safe reach and stop for torso rotation.
Common mistakes and corrections: Control is lost. → Use the fixed grip for support with the free hand. Have the lever set closer.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision with a safe reach and stop for torso rotation.
Prerequisites: Understand the stop signal. Require direct supervision with a safe reach and stop for torso rotation.
Fallback: Have the lever set closer
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated one high lateral lever. One arm reaches diagonally ahead, pull to side ribs, return. Consistent anatomical side. Near hand pulls the high handle in every panel; far hand ALWAYS on a fixed low side support. Camera on working side in profile. Only ONE arm moves, visibly same arm throughout.'),
  ('named/chestnut/low-v2.png','79f7730f5c3096519e5557d1d25e0b4b5469262ee1d1ab38710436b060a69920',2172,724,'lever reverse grip vertical row','1348','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f509f77a-3a36-45f8-8947-b3ac4189ab17

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Rudern im Untergriff mit Bruststütze am Gerät
Summary: Die Ellenbogen im Untergriff nach hinten führen
Purpose: Die Ellenbogen im Untergriff nach hinten führen
Setup: Mit gestützter Brust und aufgestellten Füßen beide Griffe von unten mit Handflächen nach oben nehmen.
Starting position: Mit gestützter Brust und aufgestellten Füßen beide Griffe von unten mit Handflächen nach oben nehmen.
Ordered execution: 1. Mit gestützter Brust und aufgestellten Füßen beide Griffe von unten mit Handflächen nach oben nehmen.
2. Die Griffe zur unteren Brust ziehen und dabei die Ellenbogen dicht nach hinten führen.
3. Die Arme ohne Schwung bis zu einer leichten Restbeugung nach vorne öffnen.
Finish and reset: Die Arme ohne Schwung bis zu einer leichten Restbeugung nach vorne öffnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben auf gleicher Höhe; Unter direkter Aufsicht mit freier Unterarmdrehung üben und bei Handgelenkdruck aufhören
Quality criteria: Die Schultern bleiben auf gleicher Höhe. Unter direkter Aufsicht mit freier Unterarmdrehung üben und bei Handgelenkdruck aufhören.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben auf gleicher Höhe. Den Zug früher wenden.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit freier Unterarmdrehung üben und bei Handgelenkdruck aufhören.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit freier Unterarmdrehung üben und bei Handgelenkdruck aufhören.
Fallback: Den Zug früher wenden
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Underhand machine row with chest support
Summary: Drive the elbows back in an underhand grip
Purpose: Drive the elbows back in an underhand grip
Setup: Support the chest and plant both feet taking the grips from below with palms up.
Starting position: Support the chest and plant both feet taking the grips from below with palms up.
Ordered execution: 1. Support the chest and plant both feet taking the grips from below with palms up.
2. Pull toward the lower chest drawing the elbows close and back.
3. Reach forward smoothly until the arms retain a slight bend.
Finish and reset: Reach forward smoothly until the arms retain a slight bend.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders level; Use direct supervision with free forearm rotation and stop for wrist pressure
Quality criteria: Keep the shoulders level. Use direct supervision with free forearm rotation and stop for wrist pressure.
Common mistakes and corrections: Control is lost. → Keep the shoulders level. Reverse the pull sooner.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with free forearm rotation and stop for wrist pressure.
Prerequisites: Understand the stop signal. Use direct supervision with free forearm rotation and stop for wrist pressure.
Fallback: Reverse the pull sooner
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated chest pad, palms facing ceiling, elbows tucked. Row to lower chest then release. Seated, thighs horizontal, both feet on footrests, chest against upright pad, showing palms facing UP beneath straight horizontal handles (supinated biceps curl style), elbows tucked low. No standing or leaning forward.'),
  ('named/chestnut/row-v1.png','29077e1340b813aae98a20638ee3c0fecdb3658b029f5573b6f746b2af8875bb',2172,724,'lever seated row','1350','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ac293c57-eed7-402f-884e-a37409f902b5

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Latissimus / Lats, secondary: Hintere Schulter / Rear Deltoids

Movement patterns: Ziehen / Pull

German exercise reference
Name: Schulterbreites Rudern im Obergriff am Sitzgerät
Summary: Die Schulterblätter beim geraden Zug führen
Purpose: Die Schulterblätter beim geraden Zug führen
Setup: Die Brust am Polster abstützen und die Griffe in Schulterbreite mit Handflächen nach unten nehmen.
Starting position: Die Brust am Polster abstützen und die Griffe in Schulterbreite mit Handflächen nach unten nehmen.
Ordered execution: 1. Die Brust am Polster abstützen und die Griffe in Schulterbreite mit Handflächen nach unten nehmen.
2. Beide Hebel waagerecht zum Rumpf ziehen und die Schulterblätter sanft zusammenführen.
3. Den Hebeln nach vorne folgen ohne die Brust vom Polster zu lösen.
Finish and reset: Den Hebeln nach vorne folgen ohne die Brust vom Polster zu lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme bleiben in Zugrichtung; Nur unter direkter Aufsicht bei passender Polstertiefe beginnen und bei ruckartigem Zug stoppen
Quality criteria: Die Unterarme bleiben in Zugrichtung. Nur unter direkter Aufsicht bei passender Polstertiefe beginnen und bei ruckartigem Zug stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme bleiben in Zugrichtung. Den Weg zur Brust verkürzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht bei passender Polstertiefe beginnen und bei ruckartigem Zug stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht bei passender Polstertiefe beginnen und bei ruckartigem Zug stoppen.
Fallback: Den Weg zur Brust verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shoulder-width overhand seated machine row
Summary: Control the shoulder blades on a straight pull
Purpose: Control the shoulder blades on a straight pull
Setup: Rest the chest on the pad and take the handles at shoulder width with palms down.
Starting position: Rest the chest on the pad and take the handles at shoulder width with palms down.
Ordered execution: 1. Rest the chest on the pad and take the handles at shoulder width with palms down.
2. Pull both levers horizontally toward the torso gently drawing the shoulder blades together.
3. Follow the levers forward without lifting the chest away from the pad.
Finish and reset: Follow the levers forward without lifting the chest away from the pad.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the forearms aligned with the pull; Require direct supervision with a fitted pad depth and stop for jerking
Quality criteria: Keep the forearms aligned with the pull. Require direct supervision with a fitted pad depth and stop for jerking.
Common mistakes and corrections: Control is lost. → Keep the forearms aligned with the pull. Shorten the pull toward the chest.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision with a fitted pad depth and stop for jerking.
Prerequisites: Understand the stop signal. Require direct supervision with a fitted pad depth and stop for jerking.
Fallback: Shorten the pull toward the chest
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated chest pad. Shoulder width overhand horizontal handles. Pull to ribs then reach forward.'),
  ('named/chestnut/tbar-v1.png','0ccd3c3dbf0f2bd5342d2bb87bbe38b8cc27205963aa9486448d7b8b47200a07',2172,724,'lever t bar row','0606','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 52034bc3-2fa4-405d-a35b-7df5f4ddb03f

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Latissimus / Lats, secondary: Hintere Schulter / Rear Deltoids

Movement patterns: Ziehen / Pull

German exercise reference
Name: Gestütztes T-Hebel-Rudern im Obergriff
Summary: Den oberen Rücken am gemeinsamen Querhebel kräftigen
Purpose: Den oberen Rücken am gemeinsamen Querhebel kräftigen
Setup: Die Brust an der schrägen Stütze ablegen und die breite Querstrebe des T-Hebels von oben fassen.
Starting position: Die Brust an der schrägen Stütze ablegen und die breite Querstrebe des T-Hebels von oben fassen.
Ordered execution: 1. Die Brust an der schrägen Stütze ablegen und die breite Querstrebe des T-Hebels von oben fassen.
2. Den gemeinsamen Hebel gleichmäßig zur Brust ziehen und die Ellenbogen schräg nach hinten führen.
3. Die Arme langsam öffnen und die Strebe kontrolliert einhängen.
Finish and reset: Die Arme langsam öffnen und die Strebe kontrolliert einhängen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße drücken fest in die Fußstützen; Nur unter direkter Aufsicht nach geübter Hebelübernahme üben und bei abhebender Brust stoppen
Quality criteria: Die Füße drücken fest in die Fußstützen. Nur unter direkter Aufsicht nach geübter Hebelübernahme üben und bei abhebender Brust stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße drücken fest in die Fußstützen. Mit unbeladenem Hebel verkürzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach geübter Hebelübernahme üben und bei abhebender Brust stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach geübter Hebelübernahme üben und bei abhebender Brust stoppen.
Fallback: Mit unbeladenem Hebel verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported overhand T-bar lever row
Summary: Strengthen the upper back on a shared crossbar
Purpose: Strengthen the upper back on a shared crossbar
Setup: Support the chest on the angled pad and grip the wide crosspiece of the T lever from above.
Starting position: Support the chest on the angled pad and grip the wide crosspiece of the T lever from above.
Ordered execution: 1. Support the chest on the angled pad and grip the wide crosspiece of the T lever from above.
2. Draw the shared lever evenly toward the chest moving the elbows diagonally back.
3. Open the arms slowly and dock the bar under control.
Finish and reset: Open the arms slowly and dock the bar under control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the feet firm on the footrests; Require direct supervision after rehearsing the pickup and stop if the chest lifts
Quality criteria: Keep the feet firm on the footrests. Require direct supervision after rehearsing the pickup and stop if the chest lifts.
Common mistakes and corrections: Control is lost. → Keep the feet firm on the footrests. Use a short unloaded lever path.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision after rehearsing the pickup and stop if the chest lifts.
Prerequisites: Understand the stop signal. Require direct supervision after rehearsing the pickup and stop if the chest lifts.
Fallback: Use a short unloaded lever path
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Inclined chest pad, both hands over wide crossbar of T-shaped lever. Row bar toward chest then lower.'),
  ('named/chestnut/arm-v1.png','c843d09906f29a146ef2df03abbfba904e760a9fa610be9c3f7c91e9c40600f3',2172,724,'lever unilateral row','1313','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4bdfe650-4ffc-4727-9f5b-a80e24cb64be

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Einarmiges waagerechtes Rudern am Sitzhebel
Summary: Einen Arm ohne Drehung zum Körper ziehen
Purpose: Einen Arm ohne Drehung zum Körper ziehen
Setup: Gerade vor den getrennten Hebeln sitzen und mit einer Hand den Griff auf Rippenhöhe von oben fassen.
Starting position: Gerade vor den getrennten Hebeln sitzen und mit einer Hand den Griff auf Rippenhöhe von oben fassen.
Ordered execution: 1. Gerade vor den getrennten Hebeln sitzen und mit einer Hand den Griff auf Rippenhöhe von oben fassen.
2. Den Griff waagerecht an die Körperseite ziehen und das Becken mittig halten.
3. Den Hebel langsam nach vorne bringen und vor dem Wechsel ruhen lassen.
Finish and reset: Den Hebel langsam nach vorne bringen und vor dem Wechsel ruhen lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die freie Hand bleibt am Stützgriff; Unter direkter Aufsicht nur bei stabiler Rumpfhaltung üben und bei Seitverschiebung abbrechen
Quality criteria: Die freie Hand bleibt am Stützgriff. Unter direkter Aufsicht nur bei stabiler Rumpfhaltung üben und bei Seitverschiebung abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die freie Hand bleibt am Stützgriff. Den Zug beidarmig vorbereiten.
Safety notes: Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nur bei stabiler Rumpfhaltung üben und bei Seitverschiebung abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nur bei stabiler Rumpfhaltung üben und bei Seitverschiebung abbrechen.
Fallback: Den Zug beidarmig vorbereiten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm horizontal seated lever row
Summary: Row one arm without turning
Purpose: Row one arm without turning
Setup: Sit square to the independent levers taking one grip at rib height from above.
Starting position: Sit square to the independent levers taking one grip at rib height from above.
Ordered execution: 1. Sit square to the independent levers taking one grip at rib height from above.
2. Pull horizontally to the side of the body keeping the pelvis centered.
3. Guide the lever forward slowly and rest it before switching sides.
Finish and reset: Guide the lever forward slowly and rest it before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the free hand on the support grip; Use direct supervision with a stable torso and stop if the body shifts sideways
Quality criteria: Keep the free hand on the support grip. Use direct supervision with a stable torso and stop if the body shifts sideways.
Common mistakes and corrections: Control is lost. → Keep the free hand on the support grip. Rehearse with both arms.
Safety notes: Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Use direct supervision with a stable torso and stop if the body shifts sideways.
Prerequisites: Understand the stop signal. Use direct supervision with a stable torso and stop if the body shifts sideways.
Fallback: Rehearse with both arms
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated one arm extended straight forward, pull one lever to ribs, return. Free hand on stationary handle.'),
  ('named/chestnut/vee-v1.png','131c60f73026b8362af740899ee78a751710a1d1378c5b81b3b465db61028bd9',2172,724,'precision style lever bent-over row with v-bar','3200','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4ec7f456-5190-435d-8746-d024b9a35f2d

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Hebelmaschine / Lever machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterer Rücken / Lower Back, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Vorgebeugtes Rudern am Bodenhebel mit V-Griff
Summary: Den Rücken beim Rudern in Vorlage stabilisieren
Purpose: Den Rücken beim Rudern in Vorlage stabilisieren
Setup: Über dem Bodenhebel mit weichen Knien aus der Hüfte vorbeugen und den V-Griff mit beiden Händen fassen.
Starting position: Über dem Bodenhebel mit weichen Knien aus der Hüfte vorbeugen und den V-Griff mit beiden Händen fassen.
Ordered execution: 1. Über dem Bodenhebel mit weichen Knien aus der Hüfte vorbeugen und den V-Griff mit beiden Händen fassen.
2. Den Griff zum Bauch ziehen und den langen Rücken im gleichen Winkel halten.
3. Die Arme langsam öffnen und den Hebel mit gebeugten Knien gesichert ablegen.
Finish and reset: Die Arme langsam öffnen und den Hebel mit gebeugten Knien gesichert ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen ziehen knapp am Rumpf vorbei; Nur unter direkter Aufsicht nach stabilem Hüftknick und sicherer Ablage üben und bei Rundung stoppen
Quality criteria: Die Ellenbogen ziehen knapp am Rumpf vorbei. Nur unter direkter Aufsicht nach stabilem Hüftknick und sicherer Ablage üben und bei Rundung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen ziehen knapp am Rumpf vorbei. Eine Bruststütze am passenden Gerät nutzen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Gerät an Körpergröße anpassen und Sicherungen prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Hüftknick und sicherer Ablage üben und bei Rundung stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Hüftknick und sicherer Ablage üben und bei Rundung stoppen.
Fallback: Eine Bruststütze am passenden Gerät nutzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent-over V-grip floor lever row
Summary: Stabilize the back during a hinged row
Purpose: Stabilize the back during a hinged row
Setup: Hinge over the floor lever with knees soft and grasp the V handle in both hands.
Starting position: Hinge over the floor lever with knees soft and grasp the V handle in both hands.
Ordered execution: 1. Hinge over the floor lever with knees soft and grasp the V handle in both hands.
2. Pull the grip toward the abdomen keeping the long back at the same angle.
3. Open the arms slowly and park the lever securely with bent knees.
Finish and reset: Open the arms slowly and park the lever securely with bent knees.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbows close as they pass the torso; Require direct supervision after a steady hinge and secure set-down and stop if the back rounds
Quality criteria: Keep the elbows close as they pass the torso. Require direct supervision after a steady hinge and secure set-down and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep the elbows close as they pass the torso. Use chest support on a compatible machine.
Safety notes: Adults only. Gym only after machine instruction. Adjust machine to fit the individual and check locks. Stop for pain, uncertainty or loss of control. Require direct supervision after a steady hinge and secure set-down and stop if the back rounds.
Prerequisites: Understand the stop signal. Require direct supervision after a steady hinge and secure set-down and stop if the back rounds.
Fallback: Use chest support on a compatible machine
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing straddling a hinged floor lever. Hip hinge throughout, two hands on close V grip. Row to belly then lower.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN import_proposals e ON e.original=m.import_name AND e.source_id=m.source_id
WHERE NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.storage_key=m.file_name);

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
INSERT INTO schema_migrations(version,name) VALUES (134,'gym_levers');

COMMIT;
