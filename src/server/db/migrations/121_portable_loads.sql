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
SELECT 'wrist-roller','Handgelenkroller mit Seil und Last','Wrist roller with cord and load',0
WHERE NOT EXISTS (SELECT 1 FROM equipment WHERE seed_key='wrist-roller')
  AND EXISTS (SELECT 1 FROM raw_imports WHERE canonical_name='wrist rollerer');

-- Match only known, unedited imports. A prior machine equipment conversion
-- is not approval of the new movement or its illustrations.
CREATE TEMP TABLE selected_imports AS
SELECT e.id,x.*
FROM raw_imports e JOIN (VALUES
  ('contracted kettlebell extended range one arm press on floor','59d71e9edb347a43f2c2135ec4de7e28ac3c08868bd197068f41cf53d435a9cd','j6uIfep','kettlebell','kettlebell','approved','kettlebell','low'),
  ('controlled wrist rollerer','1423431d3c75033797904bbb972863f0f8344f022ec90ea7dd381b328736b73a','MqNdIbe','external-weighted',NULL,'approved','sandbag','low'),
  ('intensified style kettlebell extended range one arm press on floor','74a4d3a3735487f4cf3d97d4a82b88d9c61d4cdf6df4b782129b4e614b2c45fa','o80Xu9C','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell advanced windmill','d9739257c9472c27e417253b2a3dae1eb44db5b2cd06205b98f827a9c8f64153','0517','kettlebell','kettlebell','approved','kettlebell','high'),
  ('kettlebell alternating hang clean','01c742b45a66957fe3a88a8096cc0bb274e87d863764f2582ee1b545e2a17d1c','0518','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell alternating press','1150911c82d096ce75c09169430ea8b28b0f957659b2b255de8ed97afe6fc1ff','0520','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell alternating press on floor','f0accb8f59a6f3a3a660dcaa6e95f87d8d95cbb84975ce297533d2e229aac86f','0519','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell alternating renegade row','ff0bf9f4ec748955b5e4b42bb7d6d8153f1d33aa301a57219bfd21680903c17a','0521','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell alternating row','0ed15ddf29b3ea3680f014c2a10cfc5f49d4e95c2d47d4f4d834b19b934d2281','0522','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell arnold press','cdf29013dca5f69fcaf94a93e580b11e7da30c6bdcd87fd1081326c59fad5f97','0523','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell bent press','782f835dd614055025e2ec4e1afcb18bf703a661bc22a4935ceeacc5a57efce1','0524','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell bottoms up clean from the hang position','daa6e644b961836ca42ea1fd4900d44c464e2233907f087daa3cf0fe33f399cc','0525','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell double alternating hang clean','04755c5d7953ebfc81f8adff9a2cb06b486245003e2106e511933bc74dcfe77b','0526','kettlebell','kettlebell','approved','kettlebell','high'),
  ('kettlebell double jerk','d68d6a4dd182bc5418efac8be19ad698699e753af3ae0ff805a5160663c05e3e','0527','kettlebell','kettlebell','approved','kettlebell','high'),
  ('kettlebell double push press','1a2daa3fdadab80aeba62dcbbc97624e95969c7cb68c377dea263fa59bf2471d','0528','kettlebell','kettlebell','approved','kettlebell','high'),
  ('kettlebell double snatch','890073023d05d7880e04542f0f5b7b80d47a286c5160952a81b7910169bcc779','0529','kettlebell','kettlebell','approved','kettlebell','high'),
  ('kettlebell double windmill','d1780add9105a16dda491ce81ab4d6cb2e40c62c1f9ad18755b3cb282931996c','0530','kettlebell','kettlebell','approved','kettlebell','high'),
  ('kettlebell figure 8','b263fd661bde1d8abc7ff9e193779f3ce7946a62091d94931d03b7a8f498c570','0532','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell front squat','ea09ab4b812c2c2b339f1964c5c28fb45d375a015737e59a84f1e6ace6a36e3c','0533','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell hang clean','40dee41d87d9c96e891e2e384562f2c11fc1c38471836e8a171f727011e0775a','0535','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell lunge pass through','102d68609c6424c95be5930ab00430fd85fe3143ac833a3bcde3ab52f9b42cd3','0536','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell one arm clean and jerk','158d87cdd7327ac6bc19737871c6739444723187f3904e1a29e6634e12fec2fd','0537','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell one arm floor press','e0207f1ddc1cc95de4a491e8f216b9f4771afec5d843e4992bdf26407e191b6b','1298','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell one arm jerk','785f751c906743a739bb5ad4d5159390a4b0edec63dee813dce3ff5d1faf8a87','0538','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell one arm military press to the side','e1a45d701e504059a4c8946811e1af95a848407e99a275b164949a214f31cbb4','0539','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell one arm push press','2283d834a3bb77edf860540936f8d0cf1aa2f04810cf6e7a14424db40547e32e','0540','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell one arm row','9b31e3757d054c895c5f0d6171f44c4bbc94648c346d77bd84092f2db0b51342','0541','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell one arm snatch','69e78f9196480069e4e1f255d0058d9dc50e7dece32528a5c9cb3e7d1af4f31f','0542','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell pirate supper legs','22e658b32801e5a38f94a7f5362b4467c373e7c909fcb3f1c3d0b0557b0a08ac','0543','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell pistol squat','e7fca863d689834e29763d2a6b0b217b9bdf2b37f4fb905dab3c1422ae64bb35','0544','kettlebell','kettlebell','approved','kettlebell','high'),
  ('kettlebell plyo push-up','8a2d451346be61c40e32887e243e2d58d8d8ac76b0a7a06df57e8bf6aad08577','0545','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell seated press','5ae1085f03563723ecbe2e994c651b4ea86a0f63e6e8da0bbfa29ee5381196ce','0546','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell seated press with high','146157d3561209d9bc9d55810372e954757d4501df410eac2b7037248ad9b9f1','89HVjEp','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell seesaw press','4114affecca2e62e357b19dd0adcea07c62b4b81b81faf927b5306540d088eda','0547','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell sumo high pull','05d4bc57de77f671e6226f6677a35b872fb74d36c44ea1f2b65a65170e95b3d2','0548','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell thruster','fd40c7ef8aa6e64965646a41be0e0ab31a5cb4867072596edc7bb8d26c080a0d','0550','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell turkish get up (squat style)','6fd25e0d881a2695ab527c26693800ac0c0232078d684706110e2a6afe9625e6','0551','kettlebell','kettlebell','approved','kettlebell','high'),
  ('kettlebell two arm clean','afb4cca2ca497ba15ce7b097d0e4d1953cbfdbff9fd80bd42131e3f32163b181','0552','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell two arm military press','78c1853bdebf5caa648ebaaa3807af3178ec526aa45df8edbcc9063ba84c1108','0553','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell two arm row','7344b01d50b25fb56294a3416a6adef0684b0425efc7c95c27b33319852a8479','1345','kettlebell','kettlebell','approved','kettlebell','low'),
  ('kettlebell windmill','bc731f7e7423c998e7ab6c4a5c6c9eae3cc5f32e32cd4f564c59e5ac8b9699a6','0554','kettlebell','kettlebell','approved','kettlebell','low'),
  ('macro style weighted one hand pull up','61ba5ec07d87d3d3371f1f05789710551ba55ad314dfe924a504246b998f68a3','G1qWW6M','external-weighted',NULL,'approved','sandbag','high'),
  ('sledge hammer','5cd2ee5964060006487e05218ce52b5c0b6978cd95ec6cb48050e34d74e8ca75','1496','external-hammer',NULL,'approved','kettlebell','low'),
  ('trap bar deadlift','d11797f679a58ff03d33507b4eb96976b38a8e16b41483c1806e53e9ef708378','0811','external-trap-bar',NULL,'approved','sandbag','low'),
  ('weighted cossack squats (male)','b19b84a05ff5b0d25766e9e406c83a22aa3f4c650e96f750a45adc3de32cb602','3643','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted crunch','e0d83c028b53b07b0d45af32e6e23ef32e3483d7ab048d79ae05b3882407dec6','0832','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted donkey calf raise','afc502392eb1c893cbdd2d8cd0f35706a72d40a103856c21fc06ef50123cf4c1','0833','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted drop push up','b6fcb7f3ce6eb6a9ebbb0152bcd1b3a3540204e9c87733175906be6060364051','1310','external-weighted',NULL,'approved','sandbag','high'),
  ('weighted front plank','746021b6912ac9a8902802e36de6611fb929b70e4ba470a311a2409a2b24382e','2135','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted front raise','16fbf8fc8c99243fae12afb92fe8946164bfa899c91e68c02def35583d860c25','0834','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted hanging leg-hip raise','f8671a5078983d4a70f8391b671e9821aa81b6b0bdcf33719e9a84e570d5ed4b','0866','external-weighted',NULL,'approved','sandbag','high'),
  ('weighted hyperextension (on stability ball)','c77b7f38de4c801adf96ccc6e5bbabd90f2c39b7a1a0a30f1606d87368752123','0835','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted kneeling step with swing','ef6f710f392052872bfe3f4822537175232e95b5cff54a7c19ceb19670d62d77','3641','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted lunge with swing twisted','ed6c0666c626f3611d1b8e43f146ebc8dbaf5fa6bab3181b9f2105a417fd586b','3644','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted one hand pull up fast','340b0314a1c54956f484a44e889985fa258bcad503651b1cb3bdb5fbb5f4c9c1','3290','external-weighted',NULL,'approved','sandbag','high'),
  ('weighted overhead crunch (on stability ball)','80dace50e5f54ce4bb2fb1de0685ba1abb83a8706a0a9beb3199c539f961c3a4','0840','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted round arm','18cc6f8c3d93fe5002f21613b89b9b69b5ce05944fe5e76b672a5ed253248b55','0844','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted russian twist','2de2dec9e966062de470ee502962698abb192ac94fc39df2c6db5af3489ed088','0846','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted russian twist (legs up)','25ccc7d515044fcc6aa4e80a3bd58d11d54241fcc5116159f95ac8ffcd3d7987','0845','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted seated twist (on stability ball)','ac150fe68758dc5876a037322d3b8a2f0ef9bfb78ccca341ee09850c928016ae','0849','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted side bend (on stability ball)','37c72b08ea3148cbdd9ece38ec1c8b10800387a848584ec1c4f0b9225e81b400','0850','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted squat','dbe35d71b2500d0e21490bbaaeb6826725f8e4a18ec1aacdb91e0b7755082066','0851','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted standing curl','f383ee4fffd6bc51c65fd0ffe0c03977eb6ecacb9af7ae2ddf7e41ac930b1534','0853','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted standing hand squeeze','1e15e9998daea17c8e2e28f1715fd10739dbba746778abcaa61ba0afad955001','0854','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted stretch lunge','34f712d37a382d3720f67920ab1f6463ad5293a46b4c6dcd241c8f1d956c9d10','13VW2VO','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted svend press','88ab2b8d381d91100ecef00dfa824bdb27afaac6efd39a561a4aced98e7c5963','0856','external-weighted',NULL,'approved','sandbag','low'),
  ('wrist rollerer','e698e2f5382297c4f0b4f4903438b5a263d3bb51a1bb428f42e46b45bcfdd73e','0859','external-weighted',NULL,'approved','sandbag','low'),
  ('dumbbell front raise v. 2','d4f1c7d5a3d3e315d527801395301073080f295791c46ef9cb67abd9c0e73fad','0309','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell rear fly','4be15cf85ea3bfb0bec84d27d509d1e80c24e3981a957b19385886710fed7deb','0378','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell standing biceps curl','a79d896a6fd3fa6fffba80aa3d0b0b3c3acb4ce825b90a6c76d50cefdaf8e7de','0416','external-dumbbell',NULL,'approved','kettlebell','low')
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
  ('Front Plank','26de606b50ce2b0630afa7a7ae29b3b49e182ffd0f54c7f4d8e23cb8e3841860','front-plank',8,'mat'),
  ('Hanging Straight-Leg Raise','082a646ef0a196d85c8b3d6a3ccbd812aadb86b45afb862fd69f50f01c505ce1','hanging-straight-leg-raise',14,'pullup-bar'),
  ('Kettlebell Goblet Squat','0731f80968adabe4cbc731f0e0e5eda79e8f11d1b3ae4e9443f7da42817d2bf2','kettlebell-goblet-squat',14,'kettlebell'),
  ('back extension on exercise ball','721f56f3b6d508432a1795fd94b8e4bf76b11df7b78b7cffdeb1674f1bf49cda',NULL,16,'external-stability-ball,wall'),
  ('forward lunge (male)','9ea17a489922a88cc8a4b9effcf1e7cecb2188a093a41c507442712c2b457112',NULL,10,''),
  ('standing calf raise (on a staircase)','cbb59c9290a9080edb5883fd83d48d4a1ffeae573042258257a14df82238035e',NULL,12,'box,wall')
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
  ('kettlebell one arm floor press','contracted kettlebell extended range one arm press on floor','Einarmiges Drücken in Rückenlage, Füße aufgestellt, Handfläche zu den Füßen. Die Anspannung beschreibt keinen zusätzlichen Bewegungsweg.'),
  ('kettlebell one arm floor press','intensified style kettlebell extended range one arm press on floor','Beide Anleitungen beschreiben dieselbe einarmige Bodenpresse. Eine höhere Intensität ergibt keine neue Technik.'),
  ('wrist rollerer','controlled wrist rollerer','Beide Anleitungen wickeln das Seil mit den Handgelenken auf und langsam wieder ab. Der Kontrollhinweis beschreibt denselben Ablauf.'),
  ('kettlebell seated press','kettlebell seated press with high','Gleicher Sitz auf der Bank, zwei Kugelhanteln und beidarmiges Drücken über Kopf. Kein anderer Griff oder Weg.'),
  ('weighted one hand pull up fast','macro style weighted one hand pull up','Gleicher einarmiger Zug zur Stange im Obergriff ohne beschriebene Zusatzlast. Die Zusätze betreffen das Tempo.'),
  ('standing calf raise (on a staircase)','weighted donkey calf raise','Beidbeiniges Fersenheben an der Kante einer Stufe mit fester Handstütze. Beide Quellen beschreiben weder Zusatzlast noch Partner.'),
  ('Front Plank','weighted front plank','Die Schritte nennen beidseitigen Unterarmstütz mit Bodenkontakt an den Zehen. In keiner Sprachfassung kommt eine Last hinzu.'),
  ('Hanging Straight-Leg Raise','weighted hanging leg-hip raise','Beide Anleitungen beschreiben das Heben langer Beine im Obergriff ohne Gewichte. Die geprüften Grenzen der Vereinsvariante bleiben erhalten.'),
  ('back extension on exercise ball','weighted hyperextension (on stability ball)','Bauchlage mit Füßen an der Wand und Aufrichten bis zur Körperlinie. Keine Zusatzlast beschrieben.'),
  ('forward lunge (male)','weighted stretch lunge','Abwechselnd einen Fuß vorsetzen, beide Knie beugen und zum Stand zurückkehren. Die Anleitung nennt weder Gewicht noch Dehnpause.'),
  ('Kettlebell Goblet Squat','kettlebell front squat','Der Ablauf fordert eine einzige Kugelhantel in beiden Händen vor der Brust. Das ist die vorhandene Goblet-Variante. Der Stuhl ist nur ein Vergleich.'),
  ('dumbbell front raise v. 2','weighted front raise','Gleichzeitiges Frontheben zweier Kurzhanteln im Obergriff bis Schulterhöhe mit kurzer Pause.'),
  ('dumbbell rear fly','weighted round arm','Beide Texte beschreiben vorgebeugtes Seitheben mit zwei Kurzhanteln und weichen Ellenbogen. Keine Armkreise.'),
  ('dumbbell standing biceps curl','weighted standing curl','Beide Fassungen beugen beide Arme im Stand mit zwei Kurzhanteln und nach vorn gerichteten Handflächen.')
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
  ('softgrip','0854','weighted standing hand squeeze','1e15e9998daea17c8e2e28f1715fd10739dbba746778abcaa61ba0afad955001',6,'warmup','skill','balance-agility','coordination,strength_endurance','brace','forearms-grip,upper-arms,shoulders','alternating','sagittal',1,'soft-play-ball','low','low','low'),
  ('palms','0856','weighted svend press','88ab2b8d381d91100ecef00dfa824bdb27afaac6efd39a561a4aced98e7c5963',9,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,forearms-grip','bilateral','sagittal',1,'soft-play-ball','low','low','low'),
  ('handwidth','1310','weighted drop push up','b6fcb7f3ce6eb6a9ebbb0152bcd1b3a3540204e9c87733175906be6060364051',14,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'mat','low','medium','high'),
  ('boxdrive','0545','kettlebell plyo push-up','8a2d451346be61c40e32887e243e2d58d8d8ac76b0a7a06df57e8bf6aad08577',16,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'box','low','medium','low'),
  ('offset','3290','weighted one hand pull up fast','340b0314a1c54956f484a44e889985fa258bcad503651b1cb3bdb5fbb5f4c9c1',18,'main','strength','grip-rig','grip,strength','pull,hang,brace','lats,forearms-grip,biceps,upper-back,core','unilateral','sagittal',1,'rings,mat','low','high','high'),
  ('windcord','0859','wrist rollerer','e698e2f5382297c4f0b4f4903438b5a263d3bb51a1bb428f42e46b45bcfdd73e',16,'main','strength','grip-rig','grip,strength','rotate,brace','forearms-grip,upper-arms,shoulders','bilateral','sagittal',1,'wrist-roller','low','medium','low'),
  ('mallet','1496','sledge hammer','5cd2ee5964060006487e05218ce52b5c0b6978cd95ec6cb48050e34d74e8ca75',18,'main','skill','ocr-skill','ocr_technique,coordination','hinge,rotate','obliques,core,shoulders,forearms-grip,glutes','alternating','multiplanar',1,'external-hammer,tire','low','high','low'),
  ('hex','0811','trap bar deadlift','d11797f679a58ff03d33507b4eb96976b38a8e16b41483c1806e53e9ef708378',18,'main','strength','carry-lift','grip,strength_endurance','hinge,brace','quadriceps,glutes,hamstrings,forearms-grip,lower-back,core','bilateral','sagittal',1,'external-trap-bar','low','high','low'),
  ('longside','3643','weighted cossack squats (male)','b19b84a05ff5b0d25766e9e406c83a22aa3f4c650e96f750a45adc3de32cb602',16,'main','strength','strength','strength','squat,balance','glutes,adductors,quadriceps,hips,core','alternating','frontal',1,'medicine-ball','low','medium','low'),
  ('ballcurl','0832','weighted crunch','e0d83c028b53b07b0d45af32e6e23ef32e3483d7ab048d79ae05b3882407dec6',14,'main','strength','core','strength_endurance,strength','brace','abs,core,hip-flexors','bilateral','sagittal',1,'medicine-ball,mat','low','medium','low'),
  ('kneelraise','3641','weighted kneeling step with swing','ef6f710f392052872bfe3f4822537175232e95b5cff54a7c19ceb19670d62d77',14,'main','strength','strength','strength','push,brace','shoulders,core,glutes,upper-back','bilateral','sagittal',1,'soft-play-ball,mat','low','medium','low'),
  ('stepraise','3644','weighted lunge with swing twisted','ed6c0666c626f3611d1b8e43f146ebc8dbaf5fa6bab3181b9f2105a417fd586b',16,'main','strength','strength','strength','lunge,balance','glutes,quadriceps,shoulders,core,hamstrings','alternating','sagittal',1,'medicine-ball','low','medium','low'),
  ('reachcurl','0840','weighted overhead crunch (on stability ball)','80dace50e5f54ce4bb2fb1de0685ba1abb83a8706a0a9beb3199c539f961c3a4',16,'main','strength','core','strength_endurance,strength','brace,push','abs,core,shoulders','bilateral','sagittal',1,'external-stability-ball,soft-play-ball,wall','low','medium','low'),
  ('turnlow','0846','weighted russian twist','2de2dec9e966062de470ee502962698abb192ac94fc39df2c6db5af3489ed088',14,'main','strength','core','strength_endurance,strength','rotate,brace','obliques,core,abs,shoulders','alternating','transverse',1,'mat,medicine-ball','low','medium','low'),
  ('turnheel','0845','weighted russian twist (legs up)','25ccc7d515044fcc6aa4e80a3bd58d11d54241fcc5116159f95ac8ffcd3d7987',16,'main','strength','core','strength_endurance,strength','rotate,balance','obliques,abs,hip-flexors,core','alternating','transverse',1,'mat,soft-play-ball','low','medium','low'),
  ('balltwist','0849','weighted seated twist (on stability ball)','ac150fe68758dc5876a037322d3b8a2f0ef9bfb78ccca341ee09850c928016ae',16,'main','strength','core','strength_endurance,strength','rotate,balance','obliques,core,hips','alternating','transverse',1,'external-stability-ball,wall,soft-play-ball','low','medium','low'),
  ('sideslide','0850','weighted side bend (on stability ball)','37c72b08ea3148cbdd9ece38ec1c8b10800387a848584ec1c4f0b9225e81b400',16,'main','strength','core','strength_endurance,strength','balance,brace','obliques,core,lower-back,hips','alternating','frontal',1,'external-stability-ball,wall,soft-play-ball','low','medium','low'),
  ('bagpause','0851','weighted squat','dbe35d71b2500d0e21490bbaaeb6826725f8e4a18ec1aacdb91e0b7755082066',14,'main','strength','strength','strength','squat,brace','quadriceps,glutes,core,upper-back','bilateral','sagittal',1,'sandbag','low','medium','low'),
  ('frontraise','0309','dumbbell front raise v. 2','d4f1c7d5a3d3e315d527801395301073080f295791c46ef9cb67abd9c0e73fad',16,'main','strength','strength','strength','push,brace','shoulders,chest,core,forearms-grip','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('rearwing','0378','dumbbell rear fly','4be15cf85ea3bfb0bec84d27d509d1e80c24e3981a957b19385886710fed7deb',16,'main','strength','strength','strength','pull,hinge','rear-delts,upper-back,shoulders,core','bilateral','frontal',1,'external-dumbbell','low','medium','low'),
  ('curlstand','0416','dumbbell standing biceps curl','a79d896a6fd3fa6fffba80aa3d0b0b3c3acb4ce825b90a6c76d50cefdaf8e7de',14,'main','strength','strength','strength','pull','biceps,upper-arms,forearms-grip','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('eight','0532','kettlebell figure 8','b263fd661bde1d8abc7ff9e193779f3ce7946a62091d94931d03b7a8f498c570',14,'main','skill','balance-agility','balance,coordination','hinge,rotate','core,obliques,forearms-grip,glutes,hips','alternating','multiplanar',1,'soft-play-ball','low','medium','low'),
  ('legpass','0536','kettlebell lunge pass through','102d68609c6424c95be5930ab00430fd85fe3143ac833a3bcde3ab52f9b42cd3',14,'main','skill','balance-agility','balance,coordination','lunge,balance','glutes,quadriceps,core,forearms-grip','alternating','multiplanar',1,'soft-play-ball','low','medium','low'),
  ('onebox','0544','kettlebell pistol squat','e7fca863d689834e29763d2a6b0b217b9bdf2b37f4fb905dab3c1422ae64bb35',18,'main','strength','strength','strength','squat,balance','quadriceps,glutes,core,ankles-feet','unilateral','sagittal',1,'box,kettlebell','low','high','high'),
  ('riseelbow','0551','kettlebell turkish get up (squat style)','6fd25e0d881a2695ab527c26693800ac0c0232078d684706110e2a6afe9625e6',18,'main','strength','core','strength_endurance,strength','rotate,brace','obliques,core,shoulders,glutes,hips','unilateral','multiplanar',1,'mat,soft-play-ball','low','high','high'),
  ('windlow','0554','kettlebell windmill','bc731f7e7423c998e7ab6c4a5c6c9eae3cc5f32e32cd4f564c59e5ac8b9699a6',16,'main','strength','strength','strength','hinge,rotate','obliques,glutes,hamstrings,hips,forearms-grip','unilateral','multiplanar',1,'kettlebell','low','medium','low'),
  ('windarms','0530','kettlebell double windmill','d1780add9105a16dda491ce81ab4d6cb2e40c62c1f9ad18755b3cb282931996c',18,'main','strength','core','strength_endurance,strength','hinge,rotate','obliques,core,shoulders,glutes,hips','unilateral','multiplanar',1,'soft-play-ball','low','high','high'),
  ('windhigh','0517','kettlebell advanced windmill','d9739257c9472c27e417253b2a3dae1eb44db5b2cd06205b98f827a9c8f64153',18,'main','strength','core','strength_endurance,strength','hinge,rotate','obliques,shoulders,glutes,hamstrings,core','unilateral','multiplanar',1,'kettlebell','low','high','high'),
  ('bentprep','0524','kettlebell bent press','782f835dd614055025e2ec4e1afcb18bf703a661bc22a4935ceeacc5a57efce1',18,'main','strength','strength','strength','push,hinge','shoulders,obliques,triceps,core,hips','unilateral','multiplanar',1,'soft-play-ball','low','high','low'),
  ('plankrow','0521','kettlebell alternating renegade row','ff0bf9f4ec748955b5e4b42bb7d6d8153f1d33aa301a57219bfd21680903c17a',18,'main','strength','strength','strength','pull,brace','upper-back,lats,biceps,obliques,core,shoulders','alternating','sagittal',1,'kettlebell,mat','low','high','low'),
  ('rowright','0541','kettlebell one arm row','9b31e3757d054c895c5f0d6171f44c4bbc94648c346d77bd84092f2db0b51342',16,'main','strength','strength','strength','pull,hinge','upper-back,lats,biceps,core,forearms-grip','unilateral','sagittal',1,'kettlebell','low','medium','low'),
  ('rowalt','0522','kettlebell alternating row','0ed15ddf29b3ea3680f014c2a10cfc5f49d4e95c2d47d4f4d834b19b934d2281',18,'main','strength','strength','strength','pull,hinge','upper-back,lats,obliques,biceps,forearms-grip','alternating','sagittal',1,'kettlebell','low','high','low'),
  ('rowpair','1345','kettlebell two arm row','7344b01d50b25fb56294a3416a6adef0684b0425efc7c95c27b33319852a8479',18,'main','strength','strength','strength','pull,hinge','upper-back,lats,biceps,core,forearms-grip','bilateral','sagittal',1,'kettlebell','low','high','low'),
  ('floorone','1298','kettlebell one arm floor press','e0207f1ddc1cc95de4a491e8f216b9f4771afec5d843e4992bdf26407e191b6b',16,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,forearms-grip','unilateral','sagittal',1,'kettlebell,mat','low','medium','low'),
  ('flooralt','0519','kettlebell alternating press on floor','f0accb8f59a6f3a3a660dcaa6e95f87d8d95cbb84975ce297533d2e229aac86f',18,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core,forearms-grip','alternating','sagittal',1,'kettlebell,mat','low','high','low'),
  ('pressone','0539','kettlebell one arm military press to the side','e1a45d701e504059a4c8946811e1af95a848407e99a275b164949a214f31cbb4',18,'main','strength','strength','strength','push,brace','shoulders,triceps,core,upper-back','unilateral','sagittal',1,'kettlebell','low','high','low'),
  ('presssit','0546','kettlebell seated press','5ae1085f03563723ecbe2e994c651b4ea86a0f63e6e8da0bbfa29ee5381196ce',18,'main','strength','strength','strength','push,brace','shoulders,triceps,core,upper-back','bilateral','sagittal',1,'kettlebell,box','low','high','low'),
  ('pressboth','0553','kettlebell two arm military press','78c1853bdebf5caa648ebaaa3807af3178ec526aa45df8edbcc9063ba84c1108',18,'main','strength','strength','strength','push,brace','shoulders,triceps,core,upper-back','bilateral','sagittal',1,'kettlebell','low','high','low'),
  ('pressalt','0520','kettlebell alternating press','1150911c82d096ce75c09169430ea8b28b0f957659b2b255de8ed97afe6fc1ff',18,'main','strength','strength','strength','push,brace','shoulders,triceps,obliques,core','alternating','sagittal',1,'kettlebell','low','high','low'),
  ('seesaw','0547','kettlebell seesaw press','4114affecca2e62e357b19dd0adcea07c62b4b81b81faf927b5306540d088eda',18,'main','strength','strength','strength','push,brace','shoulders,triceps,obliques,core','alternating','sagittal',1,'kettlebell','low','high','low'),
  ('turnpress','0523','kettlebell arnold press','cdf29013dca5f69fcaf94a93e580b11e7da30c6bdcd87fd1081326c59fad5f97',18,'main','strength','strength','strength','push,rotate','shoulders,triceps,upper-back,core','bilateral','multiplanar',1,'kettlebell','low','high','low'),
  ('driveone','0540','kettlebell one arm push press','2283d834a3bb77edf860540936f8d0cf1aa2f04810cf6e7a14424db40547e32e',18,'main','strength','strength','strength','push,squat','shoulders,triceps,quadriceps,glutes,core','unilateral','sagittal',1,'kettlebell','low','high','low'),
  ('driveboth','0528','kettlebell double push press','1a2daa3fdadab80aeba62dcbbc97624e95969c7cb68c377dea263fa59bf2471d',18,'main','strength','strength','strength','push,squat','shoulders,triceps,quadriceps,glutes,core','bilateral','sagittal',1,'kettlebell','low','high','high'),
  ('dipone','0538','kettlebell one arm jerk','785f751c906743a739bb5ad4d5159390a4b0edec63dee813dce3ff5d1faf8a87',18,'main','strength','strength','strength','push,squat,brace','shoulders,quadriceps,triceps,glutes,core','unilateral','sagittal',1,'kettlebell','low','high','low'),
  ('diptwo','0527','kettlebell double jerk','d68d6a4dd182bc5418efac8be19ad698699e753af3ae0ff805a5160663c05e3e',18,'main','strength','strength','strength','push,squat,brace','shoulders,quadriceps,triceps,glutes,core','bilateral','sagittal',1,'kettlebell','low','high','high'),
  ('thruster','0550','kettlebell thruster','fd40c7ef8aa6e64965646a41be0e0ab31a5cb4867072596edc7bb8d26c080a0d',18,'main','strength','strength','strength','squat,push','quadriceps,glutes,shoulders,triceps,core','bilateral','sagittal',1,'kettlebell','low','high','low'),
  ('sumopull','0548','kettlebell sumo high pull','05d4bc57de77f671e6226f6677a35b872fb74d36c44ea1f2b65a65170e95b3d2',18,'main','strength','strength','strength','hinge,pull','glutes,quadriceps,hamstrings,traps,shoulders,forearms-grip','bilateral','sagittal',1,'kettlebell','low','high','low'),
  ('cleanone','0535','kettlebell hang clean','40dee41d87d9c96e891e2e384562f2c11fc1c38471836e8a171f727011e0775a',18,'main','strength','strength','strength','hinge,pull','glutes,hamstrings,forearms-grip,upper-back,core','unilateral','sagittal',1,'kettlebell','low','high','low'),
  ('cleanhold','0552','kettlebell two arm clean','afb4cca2ca497ba15ce7b097d0e4d1953cbfdbff9fd80bd42131e3f32163b181',18,'main','strength','strength','strength','hinge,pull','glutes,hamstrings,quadriceps,biceps,core,forearms-grip','bilateral','sagittal',1,'kettlebell','low','high','low'),
  ('cleanalt','0518','kettlebell alternating hang clean','01c742b45a66957fe3a88a8096cc0bb274e87d863764f2582ee1b545e2a17d1c',18,'main','strength','strength','strength','hinge,pull','glutes,hamstrings,forearms-grip,obliques,upper-back','alternating','sagittal',1,'kettlebell','low','high','low'),
  ('cleanpair','0526','kettlebell double alternating hang clean','04755c5d7953ebfc81f8adff9a2cb06b486245003e2106e511933bc74dcfe77b',18,'main','strength','strength','strength','hinge,pull','glutes,hamstrings,forearms-grip,traps,core','bilateral','sagittal',1,'kettlebell','low','high','high'),
  ('invertprep','0525','kettlebell bottoms up clean from the hang position','daa6e644b961836ca42ea1fd4900d44c464e2233907f087daa3cf0fe33f399cc',18,'main','strength','grip-rig','grip,strength','brace,pull','forearms-grip,biceps,shoulders,core','unilateral','sagittal',1,'kettlebell','low','high','low'),
  ('cleanpress','0543','kettlebell pirate supper legs','22e658b32801e5a38f94a7f5362b4467c373e7c909fcb3f1c3d0b0557b0a08ac',18,'main','strength','strength','strength','hinge,pull,push','shoulders,triceps,glutes,hamstrings,core','unilateral','sagittal',1,'kettlebell','low','high','low'),
  ('cleanjerk','0537','kettlebell one arm clean and jerk','158d87cdd7327ac6bc19737871c6739444723187f3904e1a29e6634e12fec2fd',18,'main','strength','strength','strength','hinge,pull,push','shoulders,quadriceps,glutes,triceps,core','unilateral','sagittal',1,'kettlebell','low','high','low'),
  ('snatchone','0542','kettlebell one arm snatch','69e78f9196480069e4e1f255d0058d9dc50e7dece32528a5c9cb3e7d1af4f31f',18,'main','strength','strength','strength','hinge,pull,brace','glutes,hamstrings,shoulders,traps,forearms-grip,core','unilateral','sagittal',1,'kettlebell','low','high','low'),
  ('snatchpair','0529','kettlebell double snatch','890073023d05d7880e04542f0f5b7b80d47a286c5160952a81b7910169bcc779',18,'main','strength','strength','strength','hinge,pull,brace','glutes,hamstrings,shoulders,traps,forearms-grip,core','bilateral','sagittal',1,'kettlebell','low','high','high')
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
  ('softgrip','de','Kleinen Schaumstoffball abwechselnd drücken','Die Greifkraft dosieren und die Hand wieder öffnen','Im Stand einen kleinen weichen Schaumstoffball in die rechte Hand legen und den Ellenbogen locker am Körper halten.','Die Finger sanft um den Ball schließen, bis er etwas nachgibt.','Die Finger öffnen und den Ball in die linke Hand legen.','Das Handgelenk gerade halten','Nur leicht drücken und bei unangenehmem Zug sofort lockern','Beide Hände um den Ball legen','Auf ein Zeichen lösen'),
  ('softgrip','en','Alternating soft ball squeeze','Control grip pressure and release the fingers','Stand with a small soft foam ball in the right hand and the elbow relaxed beside the torso.','Close the fingers gently around the ball until it gives a little.','Open the fingers and pass the ball to the left hand.','Keep the wrist straight','Use light pressure and release immediately for discomfort','Cup the ball in both hands','Release on a signal'),
  ('palms','de','Ball zwischen den Handflächen zusammendrücken','Die Brustmuskulatur bei gleichmäßigem Druck einsetzen','Im Stand einen weichen Schaumstoffball vor dem Brustbein zwischen beide Handflächen legen.','Die Hände leicht zueinander drücken und den Ball unter gleichmäßigem Druck eine Handbreit vorschieben.','Den Ball zurückholen und den Druck mit beiden Händen gleichzeitig lösen.','Schultern und Nacken locker lassen','Einen weichen Ball verwenden und ohne Pressatmung nur leicht zusammendrücken','Ohne Vorschieben drücken','Einen Atemzug vorn halten'),
  ('palms','en','Palm squeeze with a short forward press','Apply even pressure through the chest muscles','Stand holding a soft foam ball between the palms in front of the sternum.','Gently squeeze inwards and maintain pressure while pressing the ball one hand span forwards.','Bring the ball back and release pressure evenly with both hands.','Relax shoulders and neck','Use a soft ball and only light pressure while breathing freely','Squeeze without reaching','Hold forward for one breath'),
  ('handwidth','de','Liegestütz mit einzelnem Umsetzen der Hände','Zwischen enger und breiter Stützposition wechseln','Auf einer rutschfesten Matte in den hohen Stütz gehen und die Hände schulterbreit aufsetzen.','Einen kleinen Liegestütz ausführen und oben zuerst eine Hand und dann die andere etwas weiter außen aufsetzen.','Im breiteren Stütz kurz stabilisieren und die Hände einzeln wieder nach innen setzen.','Das Becken ruhig halten','Erst nach sicheren Liegestützen üben und immer eine Hand am Boden lassen','Aus dem Kniestütz wechseln','Im breiten Stütz einen zweiten Liegestütz ergänzen'),
  ('handwidth','en','Push-up with a stepped hand-width change','Switch between narrow and wide support','Take a high plank on a non-slip mat with hands shoulder-width apart.','Perform a shallow push-up and at the top step one hand and then the other slightly wider.','Steady the wider plank and step the hands back in one at a time.','Keep the pelvis still','Master push-ups first and always keep one hand grounded','Change width from the knees','Add a second push-up in the wider position'),
  ('boxdrive','de','Zügiges Hochdrücken an der festen Box','Einen schnellen Druck bei durchgehendem Handkontakt üben','An einer rutschfesten kippsicheren Box mit beiden Händen schulterbreit in den schrägen Stütz gehen.','Den Körper langsam absenken und mit beiden Händen zügig in den Stütz zurückdrücken.','Oben ruhig anhalten und erst dann zur Box herantreten.','Brust und Hüfte bewegen sich gemeinsam','Erst nach sicherem Schrägliegestütz üben und die Hände durchgehend auf der Box lassen','Langsam hochdrücken','Vor dem Hochdrücken kurz bremsen'),
  ('boxdrive','en','Brisk press from a fixed box incline','Practise a quick push with continuous hand contact','Take an incline plank with both hands shoulder-width apart on a fixed non-slip box.','Lower the body slowly and press briskly back up with both hands.','Steady at the top before stepping towards the box.','Move chest and hips together','Master incline push-ups first and keep hands on the box throughout','Press slowly','Brake briefly before pressing'),
  ('offset','de','Einseitig betonter Ringzug mit Fußkontakt','Die Zuglast bei beidarmigem Griff gezielt verlagern','Zwei geprüfte Ringe auf Brusthöhe über einer festen Matte fassen und mit beiden Füßen am Boden leicht zurücklehnen.','Mit beiden Händen ziehen und den Brustkorb etwas näher an den rechten Ring führen.','Die Arme langsam strecken, aufstehen und die Seite wechseln.','Den Körper in einer Linie halten','Nur unter direkter Aufsicht nach stabilem Ringrudern mit beiden Händen und Füßen in Kontakt üben','Beide Ringe gleich belasten','Kurz am rechten Ring halten'),
  ('offset','en','Foot-supported ring row with a side emphasis','Shift pulling effort while keeping a two-hand grip','Grip two checked chest-height rings above a firm mat and lean back slightly with both feet grounded.','Pull with both hands and guide the chest a little closer to the right ring.','Extend the arms slowly, stand upright and switch sides.','Keep the body in line','Require direct supervision and a stable ring row with both hands and feet in contact','Load the rings equally','Pause briefly by the right ring'),
  ('windcord','de','Seil am Handgelenkroller aufwickeln','Den Griff beim Aufrollen und Abbremsen kontrollieren','Im Stand einen geprüften Handgelenkroller mit beiden Händen im Obergriff vor dem Bauch halten, die leichte Last hängt frei vor den Füßen.','Mit kleinen wechselnden Handbewegungen das Seil aufwickeln und die Last etwas anheben.','Das Seil langsam abwickeln und die Last sicher auf dem Boden absetzen.','Die Ellenbogen nah am Körper lassen','Seil und Befestigung prüfen und den Bereich unter der Last frei halten','Den Roller ohne Last drehen','Das Abwickeln verlangsamen'),
  ('windcord','en','Wind and unwind a wrist roller','Control grip while winding and braking','Stand with a checked wrist roller held overhand in both hands at waist level and the light load hanging clear in front of the feet.','Wind the cord with short alternating wrist movements to lift the load slightly.','Unwind the cord slowly and rest the load securely on the ground.','Keep elbows close to the torso','Check cord and attachment and keep the area below the load clear','Turn the roller without a load','Slow the unwinding'),
  ('mallet','de','Hammerführung zum Reifen ohne Schlag','Den Weg des Hammerkopfs kontrolliert abbremsen','Vor einem flach fixierten Reifen im freien abgesperrten Bereich stehen und einen leichten geprüften Trainingshammer beidhändig unter Brusthöhe halten.','Aus einer kleinen Hüftbeuge den Hammerkopf langsam auf die obere Reifenflanke führen und dort sanft auflegen.','Den Hammer ruhig zurückführen und erst nach sicherem Ablegen die Griffseite wechseln.','Die Hände bleiben am Stiel','Nur unter direkter Aufsicht mit freier Schutzzone arbeiten und weder ausholen noch zuschlagen','Die Bewegung mit leeren Händen nachzeichnen','Kurz vor dem Kontakt anhalten'),
  ('mallet','en','Controlled hammer placement on a tyre without striking','Brake the path of a hammer head','Face a tyre secured flat on the ground in a cordoned clear area and hold a checked light training hammer in both hands below chest level.','Hinge slightly and slowly guide the hammer head onto the upper sidewall of the tyre, resting it gently.','Return smoothly and set the hammer down securely before switching the grip.','Keep both hands on the handle','Require direct supervision and a clear exclusion zone with no backswing or impact','Trace the path empty-handed','Pause just before contact'),
  ('hex','de','Kreuzheben mit leerer Trap Bar und hohen Griffen','Beine und Hüfte beim Anheben gemeinsam strecken','Auf ebener fester Fläche mittig in eine geprüfte leere Trap Bar treten und mit gebeugten Knien und Hüften beide hohen Griffe fassen.','Die Füße gleichmäßig belasten und Knie und Hüften gemeinsam bis zum aufrechten Stand strecken.','Die Hüfte zurückführen, die Knie beugen und die Stange vor dem Loslassen vollständig absetzen.','Die Griffe bleiben auf gleicher Höhe','Nur unter direkter Aufsicht nach sicherem Kreuzheben und bei gut beherrschbarem Eigengewicht der Stange üben','Die Bewegung ohne Stange üben','Das Abstellen verlangsamen'),
  ('hex','en','Empty high-handle trap bar deadlift','Extend knees and hips together during a lift','On a firm level surface step inside a checked empty trap bar and bend knees and hips to take both raised handles.','Press evenly through the feet and extend knees and hips together to stand upright.','Send hips back, bend the knees and set the bar fully down before letting go.','Keep the handles level','Require direct supervision, sound deadlift technique and an easily manageable empty bar','Practise without the bar','Slow the set-down'),
  ('longside','de','Seitliche Kniebeuge im breiten Stand mit leichtem Ball','Die Hüfte seitlich über ein gebeugtes Bein verlagern','Im breiten Stand einen leichten Medizinball mit beiden Händen vor der Brust halten.','Das Gewicht nach rechts verlagern und das rechte Knie leicht beugen, das linke Bein bleibt lang.','Mit beiden Füßen am Boden zur Mitte zurückdrücken und die Seite wechseln.','Das gebeugte Knie zeigt in Fußrichtung','Erst nach sicherer seitlicher Kniebeuge ohne Last üben und die Tiefe frei wählen','Den Ball weglassen','Die seitliche Position kurz halten'),
  ('longside','en','Wide-stance side squat with a light ball','Shift the hips sideways over a bending leg','Take a wide stance holding a light medicine ball in both hands at chest level.','Shift to the right and bend the right knee slightly while keeping the left leg long.','Press back to centre with both feet planted and switch sides.','Track the bending knee towards the toes','Master an unloaded side squat first and choose a comfortable depth','Leave out the ball','Pause briefly to the side'),
  ('ballcurl','de','Kurzer Crunch mit Medizinball an der Brust','Den Oberkörper bei brustnaher Last leicht aufrollen','In Rückenlage auf der Matte beide Füße aufstellen und einen kleinen leichten Medizinball mit beiden Händen am Brustbein halten.','Ausatmen und die Schulterblätter ein kleines Stück anheben, der Ball bleibt an der Brust.','Langsam ablegen und den Ball mit beiden Händen zur Seite bringen.','Den Nacken lang lassen','Erst nach sicherem Aufrollen ohne Gewicht üben und den Ball immer unterhalb des Kinns festhalten','Ohne Ball aufrollen','Das Ablegen verlangsamen'),
  ('ballcurl','en','Short curl with a medicine ball at the chest','Curl the upper body slightly with a close load','Lie face up on a mat with feet planted and hold a small light medicine ball in both hands at the sternum.','Exhale and lift the shoulder blades a short way keeping the ball against the chest.','Lower slowly and move the ball to one side with both hands.','Keep the neck long','Master unweighted curls first and keep a firm hold below chin level throughout','Curl without the ball','Slow the return'),
  ('kneelraise','de','Ballheben im hohen Kniestand','Die Schultern bewegen und die Hüfte gestreckt halten','Auf der Matte aufrecht knien und einen leichten Schaumstoffball mit beiden Händen vor den Oberschenkeln halten.','Den Ball mit langen Armen ohne Schwung bis zur Schulterhöhe heben.','Langsam absenken und die Hüfte zu den Fersen führen.','Die Rippen bleiben über dem Becken','Nur bei stabilem Kniestand und ohne Ausweichen im Rücken üben','Nur bis zum Bauch heben','Auf Schulterhöhe kurz halten'),
  ('kneelraise','en','Ball lift in tall kneeling','Move the shoulders while keeping the hips extended','Kneel tall on a mat holding a light foam ball in both hands in front of the thighs.','Raise the ball smoothly to shoulder height with long arms and no swing.','Lower slowly and ease the hips towards the heels.','Keep ribs over the pelvis','Require stable kneeling and stop if the back starts to arch','Raise only to waist height','Pause at shoulder level'),
  ('stepraise','de','Kurzer Ausfallschritt mit Anheben des Balls','Schrittlänge und Armbewegung koordinieren','Im aufrechten Stand einen kleinen leichten Medizinball mit beiden Händen am Bauch halten.','Rechts kurz nach vorn steigen, beide Knie leicht beugen und den Ball langsam bis Brusthöhe anheben.','Den Ball zum Bauch senken, zurücksteigen und das Bein wechseln.','Das vordere Knie folgt der Fußrichtung','Erst nach sicheren Ausfallschritten ohne Last und ohne Schwung üben','Einen kleineren Schritt ohne Ball machen','In der Schrittstellung kurz halten'),
  ('stepraise','en','Short forward lunge with a ball lift','Coordinate stride and arm movement','Stand tall holding a small light medicine ball in both hands at waist level.','Take a short right step forwards, bend both knees slightly and raise the ball slowly to chest height.','Lower the ball to the waist, step back and switch legs.','Track the leading knee towards the toes','Master unloaded lunges first and move without swinging','Take a smaller step without the ball','Pause briefly in split stance'),
  ('reachcurl','de','Aufrollen am Gymnastikball mit schrägem Vorreichen','Das Aufrollen mit der Armführung verbinden','Am Boden sitzen, den Rücken an einen an der Wand gesicherten Gymnastikball lehnen und einen leichten Schaumstoffball an der Brust halten.','Mit beiden Händen schräg nach vorn oben reichen und den oberen Rücken leicht vom großen Ball lösen.','Den kleinen Ball zur Brust zurückführen und den Rücken wieder anlehnen.','Die Füße breit aufstellen','Nur bei sicherer Auflage üben und den kleinen Ball immer vor dem Körper und unter Augenhöhe halten','Den kleinen Ball weglassen','Den Rückweg verlangsamen'),
  ('reachcurl','en','Ball-supported curl with a diagonal forward reach','Combine curling with a forward arm reach','Sit on the ground with the back against a stability ball secured at a wall and hold a light foam ball at the chest.','Reach diagonally forwards and up with both hands while lifting the upper back slightly away from the large ball.','Return the small ball to the chest and lean back onto the support.','Plant the feet wide','Require steady support and keep the small ball in front below eye level throughout','Leave out the small ball','Slow the return'),
  ('turnlow','de','Sitzdrehung mit leichtem Medizinball an der Taille','Die Rumpfdrehung mit körpernaher Last abbremsen','Auf einer Matte aufrecht sitzen, beide Füße aufstellen und einen leichten Medizinball mit beiden Händen knapp über dem Schoß halten.','Den Brustkorb leicht nach rechts drehen und den Ball zur rechten Hüfte führen.','Mittig kurz anhalten und zur anderen Seite drehen.','Das Becken bleibt ruhig','Nur nach stabiler Sitzdrehung ohne Last üben und beide Füße am Boden lassen','Die Hände leer lassen','Die Drehung langsam zurückführen'),
  ('turnlow','en','Seated turn with a light medicine ball at waist level','Brake rotation with a close load','Sit tall on a mat with both feet planted and a light medicine ball held just above the lap in both hands.','Turn the chest slightly to the right guiding the ball towards the right hip.','Pause at centre before turning to the other side.','Keep the pelvis still','Master unloaded seated turns first and keep both feet grounded','Leave hands empty','Slow the return to centre'),
  ('turnheel','de','Sitzdrehung mit abwechselndem Fersenheben','Das Becken beim Wechsel der Fußbelastung stabilisieren','Auf der Matte mit aufgestellten Füßen sitzen und einen Schaumstoffball beidhändig vor der Brust halten.','Die rechte Ferse leicht lösen und den Brustkorb mit dem Ball ein kleines Stück nach links drehen.','Mittig die Ferse abstellen und danach die Seiten wechseln.','Die Fußspitzen bleiben unten','Erst nach ruhiger Sitzdrehung mit beiden Füßen am Boden üben und bei Wackeln absetzen','Die Fersen unten lassen','Kurz vor der Rückkehr innehalten'),
  ('turnheel','en','Seated turn with alternating heel lifts','Steady the pelvis while changing foot pressure','Sit on a mat with both feet planted holding a foam ball in both hands at chest level.','Lift the right heel slightly and turn the chest and ball a short way left.','Return to centre and set the heel down before changing sides.','Keep toes grounded','Master steady turns with both feet planted and lower the heel if balance shifts','Keep both heels down','Pause before returning'),
  ('balltwist','de','Sitzdrehung mit Schaumstoffball auf gesichertem Gymnastikball','Den Brustkorb über dem stabilen Sitz drehen','Auf einem an der Wand gesicherten Gymnastikball breitbeinig sitzen und einen kleinen Schaumstoffball an die Brust nehmen.','Den Brustkorb mit dem kleinen Ball behutsam nach rechts drehen und beide Füße belasten.','Zur Mitte zurückkehren und nach einem kurzen Halt nach links drehen.','Das Becken bleibt mittig','Erst nach sicherem Ballsitz üben und bei seitlicher Bewegung des Sitzballs stoppen','Den kleinen Ball weglassen','In der Mitte einen Atemzug halten'),
  ('balltwist','en','Seated foam ball turn on a secured stability ball','Turn the chest over a steady seat','Sit on a stability ball secured against a wall with feet planted wide and a small foam ball held at the chest.','Gently turn the chest and small ball to the right with pressure through both feet.','Return to centre, pause and then turn left.','Keep the pelvis centred','Master steady ball sitting first and stop if the seat drifts sideways','Leave out the small ball','Pause for one breath at centre'),
  ('sideslide','de','Seitliches Absenken eines Balls im gesicherten Ballsitz','Die seitliche Rumpfneigung kontrollieren','Auf einem an der Wand gesicherten Gymnastikball mit breitem Fußstand sitzen und einen kleinen Schaumstoffball rechts neben der Hüfte halten.','Den Ball seitlich eine Handbreit absenken und den Rumpf leicht nach rechts neigen.','Langsam aufrichten und den kleinen Ball vor dem Bauch in die linke Hand geben.','Beide Sitzbeine bleiben belastet','Nur bei stabilem Sitz und mit beiden Füßen am Boden üben, bei seitlichem Wegrollen stoppen','Beide Hände an die Hüften legen','Die Rückkehr verlangsamen'),
  ('sideslide','en','Small side dip with a foam ball seated on a secured stability ball','Control a small sideways trunk lean','Sit with feet wide on a stability ball secured against a wall and hold a small foam ball beside the right hip.','Lower the small ball one hand span at the side while tilting the trunk a little to the right.','Sit tall slowly and pass the small ball across the waist to the left hand.','Keep pressure on both sitting bones','Require stable sitting with both feet planted and stop if the seat rolls sideways','Place both hands on the hips','Slow the return'),
  ('bagpause','de','Kniebeuge mit Brustgriff am Sandsack und Zwischenhalt','Die Beinachse in der kurzen Haltephase stabilisieren','Einen leichten geschlossenen Sandsack mit beiden Armen eng vor der Brust halten und schulterbreit stehen.','Die Hüfte nach hinten führen, beide Knie bequem beugen und kurz ruhig halten.','Über beide Füße aufstehen und den Sandsack mit gebeugten Knien kontrolliert ablegen.','Die Knie zeigen zu den Fußspitzen','Erst nach sicherer Kniebeuge ohne Last üben und die Sicht über den Sandsack frei halten','Die Kniebeuge ohne Sack üben','Den Zwischenhalt um einen Atemzug verlängern'),
  ('bagpause','en','Paused bear-hug sandbag squat','Steady knee alignment during a brief pause','Stand shoulder-width apart hugging a light sealed sandbag close to the chest in both arms.','Send hips back, bend both knees to a comfortable depth and pause briefly.','Stand through both feet and set the bag down under control with bent knees.','Track knees towards toes','Master an unloaded squat first and keep vision clear above the bag','Squat without the bag','Add one breath to the pause'),
  ('frontraise','de','Gleichzeitiges Frontheben mit zwei Kurzhanteln','Die Arme ohne Rumpfschwung nach vorn heben','Im hüftbreiten Stand zwei leichte Kurzhanteln vor den Oberschenkeln halten, die Handflächen zeigen zu den Beinen.','Beide Arme mit weichen Ellenbogen gemeinsam nach vorn bis höchstens Schulterhöhe heben.','Die Hanteln langsam vor die Oberschenkel zurückführen.','Die Schultern tief lassen','Nur bei freier schmerzloser Armbewegung und ohne Rücklage üben','Die Bewegung mit leeren Händen üben','Das Absenken verlangsamen'),
  ('frontraise','en','Simultaneous two-dumbbell front raise','Raise the arms forwards without trunk swing','Stand hip-width apart holding two light dumbbells in front of the thighs with palms facing the legs.','Lift both arms forwards together with soft elbows no higher than shoulder level.','Slowly lower the dumbbells to the front of the thighs.','Keep shoulders down','Require pain-free arm movement and stop if leaning back','Practise with empty hands','Slow the descent'),
  ('rearwing','de','Vorgebeugtes Seitheben mit zwei Kurzhanteln','Die hinteren Schultern beim seitlichen Öffnen einsetzen','Mit einer leichten Kurzhantel in jeder Hand die Knie leicht beugen und den Oberkörper aus der Hüfte nach vorn neigen.','Beide Arme mit leicht gebeugten Ellenbogen seitlich bis höchstens auf Rumpfhöhe heben.','Die Hanteln langsam unter die Schultern senken und erst dann aufrichten.','Den Nacken lang halten','Nur bei sicherer Hüftbeuge mit ruhigem Rücken üben und bei Schwung abbrechen','Ohne Hanteln öffnen','In der offenen Position kurz halten'),
  ('rearwing','en','Bent-over reverse fly with two dumbbells','Use the rear shoulders to open the arms sideways','With a light dumbbell in each hand bend the knees slightly and hinge forward from the hips.','Lift both arms sideways with elbows slightly bent no higher than the torso.','Lower the weights slowly beneath the shoulders before standing tall.','Keep the neck long','Master a stable hinge with a steady spine and stop if momentum takes over','Open arms without weights','Pause with arms open'),
  ('curlstand','de','Beidarmiger Kurzhantelcurl im Stand','Die Ellenbogen mit ruhigen Oberarmen beugen','Aufrecht stehen und zwei leichte Kurzhanteln seitlich mit nach vorn gerichteten Handflächen halten.','Beide Ellenbogen gleichzeitig beugen und die Hanteln zu den Schultern führen.','Die Unterarme langsam bis neben die Hüften senken.','Die Handgelenke gerade halten','Nur mit sicherem Griff und ohne Schwung aus dem Rücken üben','Die Bewegung ohne Hanteln üben','Auf halbem Weg kurz anhalten'),
  ('curlstand','en','Standing two-dumbbell palms-up curl','Bend both elbows with steady upper arms','Stand tall with two light dumbbells at the sides and palms facing forward.','Bend both elbows together and bring the weights towards the shoulders.','Lower the forearms slowly until hands are beside the hips.','Keep wrists straight','Require a secure grip and avoid swinging the back','Practise without weights','Pause halfway down'),
  ('eight','de','Achterübergabe mit weichem Ball im breiten Stand','Den Handwechsel zwischen den Beinen koordinieren','Mit einem kleinen Schaumstoffball in der rechten Hand breit stehen und die Hüfte mit gebeugten Knien etwas nach hinten führen.','Den Ball zwischen den Beinen an die linke Hand geben und außen um den linken Oberschenkel nach vorn führen.','Durch die Mitte nach rechts übergeben und den Kreis um das rechte Bein schließen.','Den Rücken lang halten','Nur einen weichen Ball verwenden und bei Verlust erst aufrichten und neu beginnen','Den Ball nur um ein Bein führen','Die Richtung wechseln'),
  ('eight','en','Soft ball figure eight in wide stance','Coordinate hand changes between the legs','Stand wide holding a small foam ball in the right hand and ease the hips back with knees bent.','Pass the ball between the legs to the left hand and bring it around the outside of the left thigh to the front.','Pass through the middle to the right hand and complete the loop around the right leg.','Keep the spine long','Use a soft ball only and stand up to reset if it slips','Circle one leg only','Reverse the direction'),
  ('legpass','de','Ballübergabe unter dem Oberschenkel im Ausfallschritt','Den Stand bei einer tiefen Übergabe halten','Einen kleinen Schaumstoffball rechts halten und den rechten Fuß in einen kurzen Ausfallschritt setzen.','Beide Knie etwas beugen und den Ball unter dem rechten Oberschenkel von rechts nach links übergeben.','Den Ball vor den Bauch holen, aufstehen und die Seite wechseln.','Den vorderen Fuß flach halten','Nur mit sicherem Ausfallschritt und weichem Ball üben, bei zu wenig Platz vor dem Knie übergeben','Vor dem Oberschenkel übergeben','Vor dem Aufstehen kurz halten'),
  ('legpass','en','Foam ball pass under the thigh in a lunge','Steady the stance during a low handover','Hold a small foam ball on the right and step the right foot into a short lunge.','Bend both knees slightly and pass the ball under the right thigh from right to left.','Bring the ball in front of the waist, stand up and switch sides.','Keep the front foot flat','Require a steady lunge and a soft ball and pass in front of the knee if clearance is limited','Pass in front of the thigh','Pause before standing'),
  ('onebox','de','Einbeinige Kniebeuge zur hohen Box mit Kugelhantel','Das Absenken auf einem Bein unter kleiner Last bremsen','Vor einer kippsicheren hohen Box eine leichte Kugelhantel mit beiden Händen vor der Brust halten und das Gewicht auf den rechten Fuß verlagern.','Den linken Fuß leicht nach vorn lösen und das rechte Knie beugen, bis das Gesäß die Box kurz berührt.','Über den rechten Fuß aufstehen und vor dem Seitenwechsel beide Füße sicher aufstellen.','Das Standknie folgt den Zehen','Nur unter direkter Aufsicht nach sicherer einbeiniger Boxkniebeuge ohne Last und mit freier Ablagefläche üben','Die Kugelhantel weglassen','Die Abwärtsbewegung verlangsamen'),
  ('onebox','en','Single-leg squat to a high box with a kettlebell','Brake the single-leg descent under light load','Stand in front of a stable high box holding a light kettlebell in both hands at chest level and shift weight onto the right foot.','Float the left foot slightly forward and bend the right knee until the hips briefly touch the box.','Stand through the right foot and steady both feet before changing sides.','Track the supporting knee towards the toes','Require direct supervision, a steady unloaded single-leg box squat and a clear set-down area','Leave out the kettlebell','Slow the descent'),
  ('riseelbow','de','Aufstehen vorbereiten mit Ball bis zum Unterarmstütz','Die erste Phase des Turkish Get-up kontrollieren','Auf der Matte in Rückenlage den rechten Fuß aufstellen, einen kleinen Schaumstoffball rechts über der Schulter halten und den linken Arm seitlich ablegen.','Über den rechten Fuß und den linken Unterarm schräg aufrollen und den Ball über der rechten Schulter halten.','Langsam über den linken Unterarm zurücklegen und erst in Rückenlage wechseln.','Die rechte Hand bleibt über der Schulter','Nur unter direkter Aufsicht nach sicherem Aufrollen ohne Gerät und mit einem weichen Ball üben','Mit leerer Hand aufrollen','Am Unterarm kurz stabilisieren'),
  ('riseelbow','en','Turkish get-up preparation to forearm with a foam ball','Control the first phase of a Turkish get-up','Lie face up on a mat with the right foot planted, a small foam ball in the right hand above the shoulder and the left arm out to the side.','Press through the right foot and roll diagonally onto the left forearm keeping the ball above the right shoulder.','Return slowly via the left forearm and change sides only once lying down.','Keep the right hand stacked over the shoulder','Require direct supervision, a controlled empty-hand roll-up and a soft ball only','Roll up empty-handed','Steady briefly on the forearm'),
  ('windlow','de','Tiefe Handposition bei der Windmühle mit Kugelhantel','Die Hüfte seitlich zurückführen und den Rumpf stabilisieren','Im breiten Stand die Fußspitzen leicht nach links richten, eine leichte Kugelhantel links neben dem Oberschenkel halten und die rechte Hand an die Hüfte legen.','Die Hüfte nach rechts hinten schieben und die Hantel mit langem Rücken am linken Bein bis knapp über das Knie führen.','Die Hüfte strecken, aufrichten und nach sicherem Abstellen die Seite wechseln.','Beide Füße bleiben fest am Boden','Nur nach sicherer Hüftbeuge ohne Gewicht üben und bei Rundung des Rückens stoppen','Die Bewegung ohne Last üben','Am tiefsten Punkt kurz halten'),
  ('windlow','en','Low-hand kettlebell windmill','Guide the hips back and sideways with a steady trunk','Stand wide with toes angled slightly left, a light kettlebell beside the left thigh and right hand on hip.','Shift the hips back to the right and guide the weight down the left leg to just above the knee with a long back.','Extend the hips, stand upright and set the weight down securely before switching.','Keep both feet firmly down','Master an unloaded hinge first and stop if the back rounds','Practise without a load','Pause at the lowest point'),
  ('windarms','de','Windmühle mit gegenläufigen Armen und Schaumstoffball','Die beiden Armwege bei einer seitlichen Hüftbeuge trennen','Im breiten Stand mit leicht nach links gedrehten Füßen einen kleinen Schaumstoffball rechts über der Schulter halten.','Die Hüfte nach rechts hinten führen und die linke Hand am linken Oberschenkel abwärts schieben, der Ball bleibt senkrecht über der Schulter.','Die Hüfte strecken, den Ball an die Brust holen und die Seite wechseln.','Den oberen Arm ruhig halten','Nur unter direkter Aufsicht nach sicherer tiefer Handposition und bei frei beweglicher Schulter üben','Mit leeren Händen üben','Am Umkehrpunkt kurz halten'),
  ('windarms','en','Opposing-arm windmill with a foam ball','Separate the two arm paths during a lateral hinge','Stand wide with feet slightly angled left holding a small foam ball above the right shoulder.','Guide hips back to the right and slide the left hand down the left thigh keeping the ball vertically above the shoulder.','Extend the hips, bring the ball to the chest and switch sides.','Keep the top arm steady','Require direct supervision, a steady low-hand windmill and comfortable shoulder mobility','Practise empty-handed','Pause briefly at the turn'),
  ('windhigh','de','Kurze Windmühle mit Kugelhantel über der Schulter','Eine leichte Überkopflast bei seitlicher Hüftbeuge stabilisieren','Im breiten Stand die Füße leicht nach links ausrichten und eine leichte Kugelhantel rechts mit langem Arm über der Schulter stabilisieren.','Die Hüfte etwas nach rechts hinten führen und die linke Hand am Oberschenkel abwärts gleiten lassen, bis kurz vor das Knie.','Langsam aufrichten und die Hantel über die Schulter kontrolliert absetzen, dann wechseln.','Das Handgelenk bleibt über der Schulter','Nur unter direkter Aufsicht nach sicherem Überkopfhalten und unbelasteter Windmühle mit freier Schutzzone üben','Die Bewegung ohne Hantel ausführen','Auf halbem Weg kurz stoppen'),
  ('windhigh','en','Short-range overhead kettlebell windmill','Steady a light overhead load during a lateral hip hinge','Stand wide with feet slightly angled left and stabilise a light kettlebell above the right shoulder with a long arm.','Guide the hips slightly back to the right and slide the left hand down the thigh stopping above the knee.','Rise slowly and lower the bell under control via the shoulder before changing sides.','Keep the wrist over the shoulder','Require direct supervision, a steady overhead hold, an unloaded windmill and clear space all around','Practise without the bell','Pause halfway down'),
  ('bentprep','de','Seitliches Untertauchen mit Schaumstoffball','Die Schulter beim seitlichen Untertauchen führen','Im breiten Stand einen kleinen Schaumstoffball rechts auf Schulterhöhe halten und den Ellenbogen an die Flanke nehmen.','Die Hüfte wenig nach rechts hinten führen und den Oberkörper leicht nach links neigen, während sich der rechte Arm unter dem Ball streckt.','Mit gestrecktem Arm wieder aufrichten, den Ball zur Schulter senken und wechseln.','Die Hand bleibt über dem Ellenbogen','Nur mit weichem Ball unter direkter Aufsicht nach sicherer Windmühle ohne Last üben','Das Untertauchen ohne Ball andeuten','In der geneigten Position kurz halten'),
  ('bentprep','en','Bent press rehearsal with a foam ball','Guide the shoulder as the body moves sideways under the hand','Stand wide with a small foam ball at right shoulder level and elbow close to the side.','Send hips slightly back to the right and incline the torso a little left as the right arm straightens under the ball.','Stand tall with the arm long, lower the ball to shoulder level and switch.','Keep the hand above the elbow','Use a soft ball only under direct supervision after a steady unloaded windmill','Rehearse a smaller dip empty-handed','Pause briefly in the inclined position'),
  ('plankrow','de','Rudern im Kniestütz mit einer Kugelhantel','Das Becken gegen die einseitige Zuglast stabilisieren','Auf der Matte im Kniestütz mit breiten Knien die linke Hand aufsetzen und rechts eine leichte Kugelhantel neben der Schulter am Boden fassen.','Die Hantel nah am Körper zu den rechten Rippen ziehen und die Hüften parallel zum Boden halten.','Die Hantel ruhig abstellen und die Hände erst nach sicherem Absetzen für die Gegenseite umsetzen.','Die Stützhand liegt flach auf der Matte','Nur unter direkter Aufsicht nach sicherem Dreipunktstütz üben und nie auf dem Griff abstützen','Den Ellenbogen ohne Hantel zurückziehen','Die Hantel etwas langsamer abstellen'),
  ('plankrow','en','Kneeling plank row with one kettlebell','Resist hip rotation under a one-sided pull','Take a wide-knee plank on a mat, plant the left hand and grip a light kettlebell on the ground by the right shoulder.','Draw the bell close to the right ribs keeping hips parallel to the ground.','Set it down gently and reposition hands for the other side only once the weight is stable.','Plant the supporting palm flat on the mat','Require direct supervision and a steady three-point support and never lean on the handle','Draw the elbow back with no weight','Set down more slowly'),
  ('rowright','de','Einarmiges Rudern mit Kugelhantel im versetzten Stand','Die Schulter kontrolliert nach hinten führen','Mit linkem Fuß vorn aus der Hüfte vorbeugen, links am Oberschenkel abstützen und eine leichte Kugelhantel rechts unter der Schulter halten.','Den rechten Ellenbogen nah am Rumpf nach hinten ziehen und die Hantel zu den unteren Rippen führen.','Langsam senken und die Hantel mit gebeugten Knien abstellen, dann wechseln.','Beide Schultern zeigen zum Boden','Nur bei stabiler Hüftbeuge und festem Griff üben, bei Rumpfdrehung stoppen','Ohne Hantel rudern','Den Zug oben kurz halten'),
  ('rowright','en','Staggered single-arm kettlebell row','Guide the shoulder back under control','With left foot forward hinge at the hips, brace the left hand on the thigh and hold a light kettlebell below the right shoulder.','Draw the right elbow back close to the torso and lift the bell to the lower ribs.','Lower slowly and set the weight down with knees bent before changing sides.','Keep both shoulders square to the ground','Require a steady hinge and secure grip and stop if the trunk turns','Row without the weight','Hold briefly at the top'),
  ('rowalt','de','Vorgebeugtes Rudern mit zwei Kugelhanteln im Wechsel','Die Rumpfdrehung beim wechselnden Rudern verhindern','Mit je einer leichten Kugelhantel in beiden Händen aus der Hüfte vorbeugen, die Arme hängen unter den Schultern.','Die rechte Hantel zu den Rippen ziehen und die linke ruhig hängen lassen.','Rechts langsam senken, links wiederholen und beide Hanteln sicher abstellen.','Das Becken bleibt waagerecht','Nur unter direkter Aufsicht nach sicherem einarmigem Rudern und ohne Schwung üben','Nur eine Hantel mit Abstützen verwenden','Vor dem Armwechsel unten kurz warten'),
  ('rowalt','en','Alternating bent-over row with two kettlebells','Resist trunk rotation during alternating rows','Hold one light kettlebell in each hand and hinge at the hips with arms hanging below the shoulders.','Row the right bell to the ribs while the left one hangs still.','Lower slowly on the right, repeat on the left and set both weights down securely.','Keep the pelvis level','Require direct supervision and a steady single-arm row without swinging','Use one weight and support the free hand','Pause at the bottom between sides'),
  ('rowpair','de','Gleichzeitiges Rudern mit zwei Kugelhanteln','Beide Schulterblätter beim Zug gemeinsam führen','Hüftbreit stehen und mit einer leichten Kugelhantel in jeder Hand die Hüfte bei weichen Knien nach hinten schieben.','Mit langem Rücken beide Hanteln gleichzeitig zu den unteren Rippen ziehen.','Beide Hanteln langsam unter die Schultern senken und mit gebeugten Knien abstellen.','Die Handgelenke bleiben gerade','Nur unter direkter Aufsicht und mit sicherer Hüftbeuge üben, bei Rundung des Rückens stoppen','Einarmig mit Abstützen rudern','Das Absenken verlangsamen'),
  ('rowpair','en','Simultaneous bent-over row with two kettlebells','Guide both shoulder blades together during a pull','Stand hip-width apart with a light kettlebell in each hand and hinge back with soft knees.','Keep a long back and draw both bells to the lower ribs together.','Lower them slowly below the shoulders and set them down with bent knees.','Keep wrists straight','Require direct supervision and a stable hinge and stop if the back rounds','Row one side at a time with support','Slow the descent'),
  ('floorone','de','Einarmiges Brustdrücken am Boden mit Kugelhantel','Die Schulter beim einseitigen Drücken stabilisieren','In Rückenlage auf der Matte die Füße aufstellen und eine leichte Kugelhantel rechts mit beiden Händen über dem abgestützten Ellenbogen sichern.','Den rechten Arm über der rechten Schulter strecken, die linke Hand liegt seitlich auf der Matte.','Den Oberarm langsam ablegen und die Hantel mit beiden Händen zur Seite bringen, dann wechseln.','Der Unterarm bleibt senkrecht','Nur nach sicherem Drücken ohne Last und mit sicherer Übergabe üben, die Hantel bleibt seitlich vom Gesicht','Mit leerer Hand drücken','Den Oberarm sanft und langsam ablegen'),
  ('floorone','en','Single-arm kettlebell floor press','Stabilise the shoulder during a one-sided press','Lie face up on a mat with feet planted and use both hands to steady a light kettlebell above the grounded right elbow.','Extend the right arm over the right shoulder with the left hand flat beside the torso.','Rest the upper arm down slowly and guide the bell to the side with both hands before switching.','Keep the forearm vertical','Master unloaded pressing and safe handover first and keep the weight clear of the face','Press empty-handed','Lower the upper arm gently and slowly'),
  ('flooralt','de','Wechselndes Brustdrücken am Boden mit zwei Kugelhanteln','Einen Arm beim Drücken der Gegenseite stabilisieren','In Rückenlage auf einer Matte mit aufgestellten Füßen nach sicherer Übergabe zwei leichte Kugelhanteln über den Schultern stabilisieren.','Den rechten Oberarm bis auf die Matte senken, während die linke Hand über der Schulter bleibt.','Rechts wieder hochdrücken, links wiederholen und beide Hanteln gesichert abgeben.','Die Handgelenke bleiben über den Ellenbogen','Nur unter direkter Aufsicht nach sicherem einarmigem Bodendrücken und mit gesicherter Übergabe üben','Nur eine Hantel verwenden','Am Boden kurz halten'),
  ('flooralt','en','Alternating floor press with two kettlebells','Steady one arm while pressing with the other','Lie face up on a mat with feet planted and after a safe handover stabilise two light kettlebells over the shoulders.','Lower the right upper arm to the mat keeping the left hand over the shoulder.','Press up on the right, repeat on the left and return both weights with an assisted handover.','Keep wrists over elbows','Require direct supervision, a steady single-arm floor press and an assisted handover','Use one bell only','Pause briefly on the floor'),
  ('pressone','de','Strenges Schulterdrücken mit einer Kugelhantel','Die Schulter ohne Beineinsatz über Kopf führen','Im stabilen Stand eine leichte Kugelhantel rechts vor der Schulter halten, der Ellenbogen zeigt schräg nach vorn.','Die Hantel ohne Schwung nach oben drücken und die Hand über der Schulter stabilisieren.','Langsam zur Schulter zurückführen, sicher abstellen und die Seite wechseln.','Die Rippen bleiben über dem Becken','Nur unter direkter Aufsicht mit schmerzfreier Überkopfbewegung und freiem Raum über dem Kopf üben','Den Arm ohne Last heben','Die Rückkehr verlangsamen'),
  ('pressone','en','Single kettlebell strict overhead press','Press overhead without leg drive','Stand steady with a light kettlebell at the front of the right shoulder and elbow angled forwards.','Press up without momentum and steady the hand above the shoulder.','Lower slowly to the shoulder and set down securely before switching.','Keep ribs over the pelvis','Require direct supervision, pain-free overhead reach and clear headroom','Raise the arm without a load','Slow the return'),
  ('presssit','de','Schulterdrücken im Boxsitz mit zwei Kugelhanteln','Im Sitz mit beiden Armen gleichmäßig drücken','Auf einer kippsicheren Box mit beiden Füßen am Boden sitzen und zwei leichte Kugelhanteln vor den Schultern halten.','Beide Hanteln gleichzeitig nach oben drücken und über den Schultern stabilisieren.','Beide Hanteln kontrolliert zu den Schultern senken und gesichert abgeben.','Die Füße bleiben fest am Boden','Nur unter direkter Aufsicht nach stabilem einarmigem Drücken und mit gesicherter Übergabe und freier Höhe üben','Die Arme ohne Last heben','Den Rückweg verlangsamen'),
  ('presssit','en','Seated two-kettlebell press on a box','Press evenly with both arms from a steady seat','Sit on a solid box with feet planted holding two light kettlebells in front of the shoulders.','Press both weights up together and steady them over the shoulders.','Lower both bells under control to the shoulders and hand them back securely.','Keep both feet firmly down','Require direct supervision, a steady single-arm press, safe handover and clear headroom','Lift the arms without a load','Slow the return'),
  ('pressboth','de','Strenges Schulterdrücken im Stand mit zwei Kugelhanteln','Beide Arme ohne Beinschwung strecken','Im schulterbreiten Stand zwei leichte Kugelhanteln eng vor den Schultern halten.','Beide Arme bei ruhigen Beinen nach oben strecken und über den Schultern stabilisieren.','Beide Hanteln gleichzeitig zur Schulterhöhe senken und kontrolliert abstellen.','Die Lendenwirbelsäule bleibt ruhig','Nur unter direkter Aufsicht nach sicherem einarmigem Schulterdrücken und mit freier Höhe üben','Einarmig mit leichter Last drücken','Oben kurz stabilisieren'),
  ('pressboth','en','Standing double kettlebell strict press','Extend both arms without leg drive','Stand shoulder-width apart with two light kettlebells close in front of the shoulders.','Keep the legs still and press both arms upwards until steady over the shoulders.','Lower both bells to shoulder height together and set them down under control.','Keep the lower back steady','Require direct supervision, a steady single-arm overhead press and clear headroom','Press one light bell at a time','Steady briefly at the top'),
  ('pressalt','de','Wechselndes Schulterdrücken mit Halt an den Schultern','Eine Schulter stabilisieren und die andere strecken','Im festen Stand zwei leichte Kugelhanteln vor den Schultern halten.','Rechts über Kopf drücken, die linke Hantel bleibt an der Schulter.','Die rechte Hantel vollständig zur Schulter senken und erst nach einer Pause links drücken.','Der Rumpf bleibt mittig','Nur unter direkter Aufsicht nach sicherem beidarmigem Drücken und mit freier Höhe üben','Einarmig mit nur einer Hantel üben','An beiden Schultern einen Atemzug warten'),
  ('pressalt','en','Alternating kettlebell press with a shoulder reset','Steady one shoulder while extending the other','Stand firmly with two light kettlebells at the fronts of the shoulders.','Press the right bell overhead keeping the left one at the shoulder.','Lower the right bell fully to the shoulder and pause before pressing left.','Keep the trunk centred','Require direct supervision, a steady two-arm press and clear headroom','Practise with one bell only','Pause for a breath at both shoulders'),
  ('seesaw','de','Gegenläufiges Schulterdrücken mit zwei Kugelhanteln','Heben und Senken beider Arme zeitlich koppeln','Im Stand nach sicherem Anheben rechts eine leichte Kugelhantel über der Schulter und links eine zweite auf Schulterhöhe halten.','Die rechte Hantel langsam senken und gleichzeitig die linke Hantel nach oben drücken.','Mit links oben und rechts an der Schulter stabilisieren, dann beide Hanteln sicher zurückführen.','Der Oberkörper bleibt aufrecht','Nur unter direkter Aufsicht nach sicherem Wechsel mit Zwischenhalt und bei freier Höhe üben, bei Kippen stoppen','Zwischen den Seiten an beiden Schultern pausieren','Den Wechsel verlangsamen'),
  ('seesaw','en','Two-kettlebell seesaw press','Coordinate the rising and lowering arms','After a controlled lift stand with one light bell overhead on the right and a second at the left shoulder.','Lower the right bell slowly while pressing the left one up at the same time.','Steady with the left bell up and right at the shoulder, then return both bells securely.','Stay upright','Require direct supervision, steady alternating presses with a pause and clear headroom and stop for leaning','Pause at both shoulders between sides','Slow the exchange'),
  ('turnpress','de','Schulterdrücken mit sanfter Griffdrehung und zwei Kugelhanteln','Die Unterarme beim Drücken kontrolliert drehen','Aufrecht stehen und zwei leichte Kugelhanteln mit einwärts gerichteten Handflächen vor den Schultern halten.','Beide Hanteln langsam nach oben drücken und die Handflächen nur im bequemen Bereich etwas nach vorn drehen.','Auf dem Rückweg die Handflächen wieder nach innen drehen und die Hanteln sicher absetzen.','Die Handgelenke bleiben gerade','Nur unter direkter Aufsicht nach sicherem Schulterdrücken mit freier Höhe und schmerzloser Drehung üben','Die Drehung ohne Hanteln üben','Den Rückweg verlangsamen'),
  ('turnpress','en','Double kettlebell press with gentle grip rotation','Control forearm rotation during the press','Stand tall with two light kettlebells in front of the shoulders and palms facing inwards.','Press both weights up slowly turning the palms a little forwards only within a comfortable range.','Turn palms back inwards on the return and set down safely.','Keep wrists straight','Require direct supervision, steady overhead presses, clear headroom and pain-free rotation','Rehearse rotation without weights','Slow the return'),
  ('driveone','de','Einarmiges Schwungdrücken mit Kugelhantel','Den Beinschub in einen einarmigen Druck übertragen','Eine leichte Kugelhantel an der rechten Schulter halten und die Knie bei aufrechtem Rumpf kurz beugen.','Die Beine strecken und mit dem Schub die Hantel über die Schulter drücken, die Beine bleiben oben lang.','Kontrolliert zur Schulter senken und vor dem Seitenwechsel sicher abstellen.','Der Druck geht gerade nach oben','Nur unter direkter Aufsicht nach stabilem einarmigem Schulterdrücken und mit freier Höhe üben','Den Schub ohne Hantel üben','Oben kurz stabilisieren'),
  ('driveone','en','Single kettlebell push press','Transfer leg drive into a one-arm press','Hold a light kettlebell at the right shoulder and dip the knees slightly with the torso vertical.','Extend the legs and use the drive to press overhead keeping the legs long at the top.','Lower under control to the shoulder and set down securely before switching.','Drive straight up','Require direct supervision, a steady single-arm press and clear headroom','Rehearse the drive empty-handed','Steady briefly at the top'),
  ('driveboth','de','Beidarmiges Schwungdrücken mit zwei Kugelhanteln','Beide Arme mit einem gemeinsamen Beinschub strecken','Zwei leichte Kugelhanteln vor den Schultern halten und bei aufrechtem Oberkörper die Knie leicht beugen.','Mit beiden Beinen nach oben drücken und beide Hanteln über den Schultern bei gestreckten Beinen stabilisieren.','Die Hanteln langsam zurück zu den Schultern führen und sicher abstellen.','Die Hände steigen gleichmäßig','Nur unter direkter Aufsicht nach sicherem einarmigem Schwungdrücken und beidarmigem Schulterdrücken mit freier Höhe üben','Den Ablauf ohne Hanteln üben','Oben vor dem Absenken kurz warten'),
  ('driveboth','en','Double kettlebell push press','Extend both arms with one coordinated leg drive','Hold two light kettlebells in front of the shoulders and make a shallow knee dip with the torso upright.','Drive up through both legs and steady both bells over the shoulders with legs extended.','Lower slowly to the shoulders and set both weights down securely.','Raise both hands evenly','Require direct supervision, clear headroom and steady single push presses and double strict presses','Practise without weights','Pause briefly overhead before lowering'),
  ('dipone','de','Einarmiges Ausstoßen mit zweiter Kniebeugung','Die Kugelhantel nach dem Beinschub mit weichen Knien aufnehmen','Eine leichte Kugelhantel rechts an der Schulter stabilisieren und bei aufrechtem Oberkörper kurz in die Knie gehen.','Die Beine zügig strecken, den Arm nach oben führen und die Hantel mit erneut leicht gebeugten Knien am langen Arm stabilisieren.','Erst sicher aufstehen, dann zur Schulter absenken und nach dem Abstellen wechseln.','Die Last bleibt über der Schulter','Nur unter direkter Aufsicht nach sicherem Schwungdrücken und geübtem Abfangen ohne Last mit freier Höhe üben','Die beiden Kniebeugen mit leerer Hand verbinden','Vor dem Aufrichten kurz stabilisieren'),
  ('dipone','en','Single kettlebell jerk with a second dip','Receive the bell on soft knees after the drive','Steady a light kettlebell at the right shoulder and dip briefly with an upright torso.','Extend the legs briskly, guide the arm up and bend the knees slightly again to receive the bell on a long arm.','Stand securely before lowering to the shoulder and set down before switching.','Keep the load above the shoulder','Require direct supervision, clear headroom, a steady push press and a rehearsed unloaded catch','Rehearse both dips empty-handed','Steady briefly before standing'),
  ('diptwo','de','Beidarmiges Ausstoßen mit zwei Kugelhanteln','Beide Hanteln nach dem Beinschub gleichzeitig abfangen','Zwei leichte Kugelhanteln an den Schultern stabilisieren und mit aufrechtem Rumpf die Knie kurz beugen.','Die Beine strecken, beide Hanteln nach oben führen und mit einer zweiten kleinen Kniebeuge unter den gestreckten Armen abfangen.','Mit ruhigen Händen aufrichten, dann die Hanteln an die Schultern zurückführen und sicher abstellen.','Beide Ellenbogen strecken gleichzeitig','Nur unter direkter Aufsicht nach sicherem einarmigem Ausstoßen und doppeltem Schwungdrücken mit freier Höhe üben','Die Bewegung ohne Hanteln üben','Die zweite Beugung kurz stabilisieren'),
  ('diptwo','en','Double kettlebell jerk','Receive both bells together after the drive','Steady two light bells at the shoulders and dip the knees briefly keeping the torso upright.','Extend the legs, guide both bells upwards and make a second shallow dip under the straight arms to receive them.','Stand up with steady hands, then return both bells to the shoulders and set down securely.','Straighten both elbows together','Require direct supervision, clear headroom, a steady single jerk and a double push press','Rehearse with empty hands','Steady briefly in the second dip'),
  ('thruster','de','Kniebeuge mit anschließendem Kugelhanteldrücken','Aus der Kniebeuge fließend in den Druck wechseln','Eine leichte Kugelhantel mit beiden Händen seitlich am Griff vor der Brust halten und eine kontrollierte Kniebeuge einnehmen.','Die Beine strecken und die Hantel mit beiden Händen in einer fließenden Bewegung über den Kopf drücken.','Den Stand stabilisieren, die Hantel zur Brust zurückführen und sicher abstellen.','Das Gewicht bleibt mittig über den Füßen','Nur unter direkter Aufsicht nach sicherer Goblet-Kniebeuge und sicherem Überkopfdrücken mit ausreichend freier Höhe üben','Kniebeuge und Armheben ohne Last verbinden','Oben kurz stabilisieren'),
  ('thruster','en','Two-hand kettlebell thruster','Link a squat smoothly into a press','Hold a light kettlebell by both sides of the handle at chest level and settle into a controlled squat.','Extend the legs and press the bell overhead in one smooth movement with both hands.','Steady the stance, return the weight to the chest and set it down safely.','Centre the load over the feet','Require direct supervision, a steady goblet squat and overhead press and clear headroom','Link the squat and arm lift without a load','Steady briefly at the top'),
  ('sumopull','de','Begrenzter Zug aus dem breiten Stand mit Kugelhantel','Den Hüftschub in einen körpernahen Zug übertragen','Im breiten Stand mit gebeugten Hüften und Knien eine leichte Kugelhantel mit beiden Händen mittig zwischen den Beinen fassen.','Knie und Hüften strecken und die Hantel eng am Körper nur bis zu den unteren Rippen führen.','Die Arme strecken und die Hantel mit gebeugten Knien kontrolliert abstellen.','Die Ellenbogen bleiben unter den Schultern','Nur unter direkter Aufsicht nach sicherem breitem Kreuzheben mit freier Zugbahn und ohne Schulterbeschwerden üben','Beim Aufstehen die Arme lang lassen','Die Rückkehr verlangsamen'),
  ('sumopull','en','Limited-range kettlebell sumo pull','Transfer hip drive into a close pull','Take a wide stance and bend hips and knees to grasp one light kettlebell between the legs in both hands.','Extend the knees and hips guiding the bell close to the body only to the lower ribs.','Extend the arms and set the bell down under control with bent knees.','Keep elbows below the shoulders','Require direct supervision, a stable wide deadlift, a clear pulling path and pain-free shoulders','Stand with the arms long','Slow the return'),
  ('cleanone','de','Einarmiges Umsetzen aus dem Hang','Die Kugelhantel körpernah an der Schulter aufnehmen','Eine leichte Kugelhantel rechts aus einer kleinen Hüftbeuge zwischen den Beinen hängen lassen.','Die Hüfte strecken, die Hantel nah am Körper führen und die Hand durch den Griff schieben, bis die Kugel weich außen am Unterarm ruht.','An der Schulter stabilisieren und über die Hüftbeuge sicher absetzen, dann wechseln.','Das Handgelenk bleibt gerade','Nur unter direkter Aufsicht nach sicherem Hüftschwung und geübter Schulterablage mit freier Schutzzone arbeiten, bei Aufprall stoppen','Die Schulterablage mit beiden Händen einrichten','Die Schulterposition kurz halten'),
  ('cleanone','en','Single kettlebell hang clean','Guide the bell close into the shoulder rack','Hinge slightly with a light kettlebell hanging between the legs in the right hand.','Extend the hips, guide the bell close and slide the hand through the handle until the bell settles softly outside the forearm.','Steady at the shoulder and hinge to set down safely before changing sides.','Keep the wrist straight','Require direct supervision, a steady hip swing, a practised rack and a clear zone and stop if the bell hits the forearm','Set the rack with both hands','Pause in the rack'),
  ('cleanhold','de','Beidhändiges Umsetzen einer Kugelhantel vor die Brust','Den Hüftschub in eine sichere Brustposition führen','Mit gebeugten Hüften und Knien den Griff einer leichten Kugelhantel mittig mit beiden Händen fassen.','Die Beine und Hüften strecken und die Hantel nah am Körper bis vor die Brust führen, beide Hände bleiben am Griff.','Den Brustgriff stabilisieren und mit einer Hüftbeuge kontrolliert abstellen.','Die Ellenbogen bleiben dicht an den Rippen','Nur unter direkter Aufsicht nach sicherem Kreuzheben und bei durchgehend sicherem Griff üben','Nur bis zum Stand anheben','Den Brustgriff kurz halten'),
  ('cleanhold','en','Two-hand single kettlebell clean to chest','Guide hip drive into a secure chest hold','Bend hips and knees and grasp the handle of a light kettlebell centrally with both hands.','Extend the legs and hips and draw the bell close to chest level with both hands remaining on the handle.','Steady the chest hold and hinge to set the bell down under control.','Keep elbows close to ribs','Require direct supervision, a steady deadlift and a continuous secure grip','Lift only to standing','Pause at the chest'),
  ('cleanalt','de','Einarmiges Umsetzen mit Wechsel nach dem Abstellen','Die Schulterablage auf beiden Seiten neu einrichten','Vor einer leichten Kugelhantel die Hüften und Knie beugen und den Griff mit der rechten Hand fassen.','Die Hüfte strecken, die Hand durch den Griff führen und die Kugel weich außen am rechten Unterarm an der Schulter aufnehmen.','Kontrolliert auf dem Boden abstellen und erst dann für den nächsten Zug links greifen.','Die Hand wechselt nur bei ruhender Hantel','Nur unter direkter Aufsicht nach sicherem einarmigem Umsetzen und mit freier Schutzzone üben, bei Aufprall abbrechen','Nur die Griffwechsel am Boden üben','Vor dem Wechsel vollständig neu ausrichten'),
  ('cleanalt','en','Alternating single kettlebell cleans with a floor reset','Set the shoulder rack afresh on each side','Bend hips and knees in front of a light kettlebell and take the handle in the right hand.','Extend the hips, slide the hand through the handle and receive the bell softly outside the right forearm at the shoulder.','Set it down under control and only then take the handle in the left hand for the next pull.','Change hands only with the weight at rest','Require direct supervision, a steady single clean and a clear zone and stop for impact','Practise only the grip changes on the ground','Reset fully between sides'),
  ('cleanpair','de','Gleichzeitiges Umsetzen mit zwei Kugelhanteln','Zwei Kugelhanteln gleichzeitig an den Schultern aufnehmen','Im ausreichend breiten Stand mit gebeugten Hüften zwei leichte Kugelhanteln zwischen den Beinen hängen lassen.','Die Hüfte strecken, beide Hanteln körpernah führen und die Hände durch die Griffe schieben, bis beide Kugeln weich außen an den Unterarmen ruhen.','An beiden Schultern stabilisieren und die Hanteln über die Hüftbeuge kontrolliert abstellen.','Abstand zwischen den Kugeln und den Knien halten','Nur unter direkter Aufsicht nach sicherem einarmigem Umsetzen mit freier Schutzzone üben und bei Kontakt der Hanteln abbrechen','Einarmig mit einer Hantel üben','An beiden Schultern kurz halten'),
  ('cleanpair','en','Simultaneous double kettlebell clean','Receive two kettlebells together at the shoulders','Hinge in a wide enough stance with two light kettlebells hanging between the legs.','Extend the hips, keep both bells close and slide the hands through the handles to receive both bells softly outside the forearms.','Steady at both shoulders and hinge to set both weights down under control.','Keep clearance between the bells and the knees','Require direct supervision, a steady single clean and a clear zone and stop if the bells collide','Use one bell at a time','Pause at both shoulders'),
  ('invertprep','de','Beidhändig gesichertes Halten der umgedrehten Kugelhantel','Die Griffstabilität vor dem Umsetzen mit umgedrehter Kugel prüfen','Im stabilen Stand eine sehr leichte Kugelhantel mit beiden Händen vor dem Bauch sichern, die rechte Hand fasst den Griff und die linke stützt die Kugel.','Mit beiden Händen die Kugel über den Griff drehen und unter Brusthöhe bei aufrechtem rechtem Unterarm kurz halten.','Mit beiden Händen zurückdrehen und sicher abstellen, dann wechseln.','Die freie Hand bleibt an der Kugel','Nur unter direkter Sicherung mit sehr leichter Last und freier Ablagefläche üben und bei Kippen sofort beidhändig zurückführen','Die normale Griffposition beibehalten','Den gesicherten Halt um einen Atemzug verlängern'),
  ('invertprep','en','Two-hand supported bottoms-up kettlebell hold','Check grip stability before a bottoms-up clean','Stand steady securing a very light kettlebell at the waist with the right hand on the handle and left hand supporting the bell.','Use both hands to rotate the bell above the handle and pause below chest height with the right forearm upright.','Rotate back with both hands and set down securely before changing sides.','Keep the assisting hand on the bell','Require direct spotting, a very light load and a clear set-down area and use both hands to return immediately if tilting','Keep the usual grip position','Add one breath to the supported hold'),
  ('cleanpress','de','Einarmiges Umsetzen und strenges Drücken','Die Schulterablage vor dem Drücken stabilisieren','Eine leichte Kugelhantel rechts aus der Hüftbeuge körpernah umsetzen und an der Schulter weich außen am Unterarm ablegen.','Nach einem ruhigen Halt die Hantel ohne Beinschwung senkrecht über die Schulter drücken.','Langsam zur Schulter zurückführen, mit einer Hüftbeuge sicher abstellen und wechseln.','Die Knie bleiben beim Drücken ruhig','Nur unter direkter Aufsicht nach sicherem Umsetzen und Schulterdrücken mit freier Schutzzone und Höhe üben','Nur das Umsetzen ausführen','Die Pause vor dem Drücken verlängern'),
  ('cleanpress','en','Single kettlebell clean and strict press','Stabilise the shoulder rack before pressing','Hinge and clean a light kettlebell close to the right shoulder, resting it softly outside the forearm.','Pause steadily and press straight above the shoulder without leg drive.','Slowly return to the shoulder, hinge and set down safely before changing sides.','Keep knees steady during the press','Require direct supervision, a steady clean and press, clear space and headroom','Practise the clean alone','Extend the pause before pressing'),
  ('cleanjerk','de','Einarmiges Umsetzen mit anschließendem Ausstoßen','Die Schulterablage und das Abfangen über Kopf verbinden','Eine leichte Kugelhantel rechts aus der Hüftbeuge umsetzen und vor der Schulter stabilisieren.','Mit aufrechtem Rumpf kurz in die Knie gehen, den Beinschub nutzen und mit einer zweiten kleinen Beugung unter dem gestreckten Arm abfangen.','Sicher aufstehen, über die Schulter kontrolliert absetzen und die Seite wechseln.','Vor dem Ausstoßen die Schulterablage sichern','Nur unter direkter Aufsicht nach sicherem Umsetzen und Ausstoßen als Einzelbewegungen mit freier Schutzzone und Höhe üben','Die beiden Phasen ohne Last verbinden','Vor dem Ausstoßen kurz pausieren'),
  ('cleanjerk','en','Single kettlebell clean and jerk','Link the shoulder rack to an overhead catch','Hinge to clean a light kettlebell on the right and steady it at the shoulder.','Dip briefly with an upright trunk, drive with the legs and receive the weight with a second shallow dip under the long arm.','Stand securely, lower via the shoulder under control and change sides.','Secure the rack before the jerk','Require direct supervision, a steady clean and jerk as separate skills, clear space and headroom','Link both phases without a load','Pause before the jerk'),
  ('snatchone','de','Einarmiges Reißen mit Absenken über die Schulter','Die Kugelhantel in einem Zug über Kopf stabilisieren','Im sicheren Stand eine leichte Kugelhantel rechts mit einer kleinen Hüftbeuge zwischen den Beinen zurückführen.','Aus der Hüfte strecken, die Hantel nah am Körper aufwärts führen und die Hand durch den Griff schieben, bis die Hantel ruhig über der Schulter steht.','Die Hantel zuerst an die Schulter führen und dann kontrolliert abstellen, vor dem Wechsel neu ausrichten.','Die Kugel legt sich weich an den Unterarm','Nur unter direkter Aufsicht nach sicherem hohem Zug und Überkopfhalten mit freier Schutzzone und Höhe üben, bei Aufprall stoppen','Nur den Zug bis unter Brusthöhe üben','Oben kurz stabilisieren'),
  ('snatchone','en','Single kettlebell snatch with a shoulder return','Steady a kettlebell overhead in one pull','Stand securely and hinge a little to guide a light kettlebell back between the legs on the right.','Extend from the hips, guide the bell up close and slide the hand through the handle until the weight is steady over the shoulder.','Lower to the shoulder first and then set down under control, resetting before changing sides.','Let the bell settle softly against the forearm','Require direct supervision, a steady high pull and overhead hold, clear space and headroom and stop for impact','Rehearse only the pull below chest height','Steady briefly at the top'),
  ('snatchpair','de','Vorbereitung zum beidarmigen Reißen mit zwei Kugelhanteln','Den gleichzeitigen Zug vor dem Überkopfeinsatz kontrollieren','In breitem Stand die Hüfte beugen und zwei leichte Kugelhanteln mit ausreichend Abstand zwischen den Beinen hängen lassen.','Die Hüfte strecken, die Ellenbogen nach hinten führen und beide Kugelhanteln eng am Körper nur bis zu den unteren Rippen ziehen.','Beide Hanteln ruhig absenken und mit gebeugten Knien getrennt abstellen.','Die Hanteln bleiben unter Brusthöhe','Nur unter direkter Aufsicht nach sicherem doppeltem Umsetzen und einarmigem hohem Zug mit freier Schutzzone üben, bei Kontakt abbrechen','Mit nur einer Hantel ziehen','Beide Hanteln besonders ruhig abstellen'),
  ('snatchpair','en','Double kettlebell snatch preparation below chest height','Control a simultaneous pull before moving overhead','Hinge in a wide stance with two light kettlebells hanging between the legs with adequate clearance.','Extend the hips, draw the elbows back and pull both bells close only to the lower ribs.','Lower both weights smoothly and set them down apart with knees bent.','Keep both bells below chest height','Require direct supervision, a steady double clean, a single high pull and a clear zone and stop if the bells touch','Pull with one weight only','Set both bells down particularly softly')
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
    WHEN q.seed_key='external-dumbbell' AND p.code IN ('frontraise','rearwing','curlstand') THEN 2
    WHEN q.seed_key='kettlebell' AND p.code IN ('rowalt','rowpair','flooralt','presssit','pressboth','pressalt','seesaw','turnpress','driveboth','diptwo','cleanpair','snatchpair') THEN 2
    ELSE 1 END
  FROM import_proposals p JOIN equipment q ON NOT q.archived AND list_contains(string_split(p.material,','),q.seed_key);
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,CASE
    WHEN q.seed_key='external-dumbbell' AND p.code IN ('frontraise','rearwing','curlstand') THEN 2
    WHEN q.seed_key='kettlebell' AND p.code IN ('rowalt','rowpair','flooralt','presssit','pressboth','pressalt','seesaw','turnpress','driveboth','diptwo','cleanpair','snatchpair') THEN 2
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
  ('named/pine/softgrip-v1.png','6147f4cdae636ec7ba9d5ef58aaeff3d6ff483052b6f3635f4ba13371f548c59',2172,724,'weighted standing hand squeeze','0854','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e9f7f5e7-284f-4674-bf6b-5e8984dd6bfd

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders, secondary: Oberarme / Upper Arms

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kleinen Schaumstoffball abwechselnd drücken
Summary: Die Greifkraft dosieren und die Hand wieder öffnen
Purpose: Die Greifkraft dosieren und die Hand wieder öffnen
Setup: Im Stand einen kleinen weichen Schaumstoffball in die rechte Hand legen und den Ellenbogen locker am Körper halten.
Starting position: Im Stand einen kleinen weichen Schaumstoffball in die rechte Hand legen und den Ellenbogen locker am Körper halten.
Ordered execution: 1. Im Stand einen kleinen weichen Schaumstoffball in die rechte Hand legen und den Ellenbogen locker am Körper halten.
2. Die Finger sanft um den Ball schließen, bis er etwas nachgibt.
3. Die Finger öffnen und den Ball in die linke Hand legen.
Finish and reset: Die Finger öffnen und den Ball in die linke Hand legen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Handgelenk gerade halten; Nur leicht drücken und bei unangenehmem Zug sofort lockern
Quality criteria: Das Handgelenk gerade halten. Nur leicht drücken und bei unangenehmem Zug sofort lockern.
Common mistakes and corrections: Kontrolle geht verloren. → Das Handgelenk gerade halten. Beide Hände um den Ball legen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur leicht drücken und bei unangenehmem Zug sofort lockern.
Prerequisites: Stoppsignal verstehen. Nur leicht drücken und bei unangenehmem Zug sofort lockern.
Fallback: Beide Hände um den Ball legen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating soft ball squeeze
Summary: Control grip pressure and release the fingers
Purpose: Control grip pressure and release the fingers
Setup: Stand with a small soft foam ball in the right hand and the elbow relaxed beside the torso.
Starting position: Stand with a small soft foam ball in the right hand and the elbow relaxed beside the torso.
Ordered execution: 1. Stand with a small soft foam ball in the right hand and the elbow relaxed beside the torso.
2. Close the fingers gently around the ball until it gives a little.
3. Open the fingers and pass the ball to the left hand.
Finish and reset: Open the fingers and pass the ball to the left hand.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrist straight; Use light pressure and release immediately for discomfort
Quality criteria: Keep the wrist straight. Use light pressure and release immediately for discomfort.
Common mistakes and corrections: Control is lost. → Keep the wrist straight. Cup the ball in both hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use light pressure and release immediately for discomfort.
Prerequisites: Understand the stop signal. Use light pressure and release immediately for discomfort.
Fallback: Cup the ball in both hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One SMALL soft foam ball that fits in one palm. Close right fingers gently then transfer to left palm. Clearly show hands at waist.'),
  ('named/pine/palms-v1.png','dc0145de2225af2937fb6fdd75162096f1d594f04b01b9727e8effb790901f5c',1995,788,'weighted svend press','0856','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3a1a7965-ea88-442a-9fe0-925433469f22

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Ball zwischen den Handflächen zusammendrücken
Summary: Die Brustmuskulatur bei gleichmäßigem Druck einsetzen
Purpose: Die Brustmuskulatur bei gleichmäßigem Druck einsetzen
Setup: Im Stand einen weichen Schaumstoffball vor dem Brustbein zwischen beide Handflächen legen.
Starting position: Im Stand einen weichen Schaumstoffball vor dem Brustbein zwischen beide Handflächen legen.
Ordered execution: 1. Im Stand einen weichen Schaumstoffball vor dem Brustbein zwischen beide Handflächen legen.
2. Die Hände leicht zueinander drücken und den Ball unter gleichmäßigem Druck eine Handbreit vorschieben.
3. Den Ball zurückholen und den Druck mit beiden Händen gleichzeitig lösen.
Finish and reset: Den Ball zurückholen und den Druck mit beiden Händen gleichzeitig lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern und Nacken locker lassen; Einen weichen Ball verwenden und ohne Pressatmung nur leicht zusammendrücken
Quality criteria: Schultern und Nacken locker lassen. Einen weichen Ball verwenden und ohne Pressatmung nur leicht zusammendrücken.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern und Nacken locker lassen. Ohne Vorschieben drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Einen weichen Ball verwenden und ohne Pressatmung nur leicht zusammendrücken.
Prerequisites: Stoppsignal verstehen. Einen weichen Ball verwenden und ohne Pressatmung nur leicht zusammendrücken.
Fallback: Ohne Vorschieben drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Palm squeeze with a short forward press
Summary: Apply even pressure through the chest muscles
Purpose: Apply even pressure through the chest muscles
Setup: Stand holding a soft foam ball between the palms in front of the sternum.
Starting position: Stand holding a soft foam ball between the palms in front of the sternum.
Ordered execution: 1. Stand holding a soft foam ball between the palms in front of the sternum.
2. Gently squeeze inwards and maintain pressure while pressing the ball one hand span forwards.
3. Bring the ball back and release pressure evenly with both hands.
Finish and reset: Bring the ball back and release pressure evenly with both hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Relax shoulders and neck; Use a soft ball and only light pressure while breathing freely
Quality criteria: Relax shoulders and neck. Use a soft ball and only light pressure while breathing freely.
Common mistakes and corrections: Control is lost. → Relax shoulders and neck. Squeeze without reaching.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a soft ball and only light pressure while breathing freely.
Prerequisites: Understand the stop signal. Use a soft ball and only light pressure while breathing freely.
Fallback: Squeeze without reaching
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both palms squeeze a soft ball at chest, small forward press while squeezing and return. Ball visible at all times.'),
  ('named/pine/handwidth-v1.png','46dc6b52cd77bb191dfdf3f19c3ee1e7b857beb490d841bf1d8add07caf2b852',2172,724,'weighted drop push up','1310','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0560d668-5bd3-4129-bdb7-7fc4a12ff248

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Liegestütz mit einzelnem Umsetzen der Hände
Summary: Zwischen enger und breiter Stützposition wechseln
Purpose: Zwischen enger und breiter Stützposition wechseln
Setup: Auf einer rutschfesten Matte in den hohen Stütz gehen und die Hände schulterbreit aufsetzen.
Starting position: Auf einer rutschfesten Matte in den hohen Stütz gehen und die Hände schulterbreit aufsetzen.
Ordered execution: 1. Auf einer rutschfesten Matte in den hohen Stütz gehen und die Hände schulterbreit aufsetzen.
2. Einen kleinen Liegestütz ausführen und oben zuerst eine Hand und dann die andere etwas weiter außen aufsetzen.
3. Im breiteren Stütz kurz stabilisieren und die Hände einzeln wieder nach innen setzen.
Finish and reset: Im breiteren Stütz kurz stabilisieren und die Hände einzeln wieder nach innen setzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken ruhig halten; Erst nach sicheren Liegestützen üben und immer eine Hand am Boden lassen
Quality criteria: Das Becken ruhig halten. Erst nach sicheren Liegestützen üben und immer eine Hand am Boden lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken ruhig halten. Aus dem Kniestütz wechseln.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicheren Liegestützen üben und immer eine Hand am Boden lassen.
Prerequisites: Stoppsignal verstehen. Erst nach sicheren Liegestützen üben und immer eine Hand am Boden lassen.
Fallback: Aus dem Kniestütz wechseln
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Push-up with a stepped hand-width change
Summary: Switch between narrow and wide support
Purpose: Switch between narrow and wide support
Setup: Take a high plank on a non-slip mat with hands shoulder-width apart.
Starting position: Take a high plank on a non-slip mat with hands shoulder-width apart.
Ordered execution: 1. Take a high plank on a non-slip mat with hands shoulder-width apart.
2. Perform a shallow push-up and at the top step one hand and then the other slightly wider.
3. Steady the wider plank and step the hands back in one at a time.
Finish and reset: Steady the wider plank and step the hands back in one at a time.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis still; Master push-ups first and always keep one hand grounded
Quality criteria: Keep the pelvis still. Master push-ups first and always keep one hand grounded.
Common mistakes and corrections: Control is lost. → Keep the pelvis still. Change width from the knees.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master push-ups first and always keep one hand grounded.
Prerequisites: Understand the stop signal. Master push-ups first and always keep one hand grounded.
Fallback: Change width from the knees
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Three-quarter front view, hands on mat, bend elbows then step one hand at a time into wider support. NO air phase.'),
  ('named/pine/boxdrive-v1.png','44ae2e03c645ce0e95792c48a8a065a0c542ce01acfde7e44ca44e5959fb08c3',2172,724,'kettlebell plyo push-up','0545','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0316d393-65d8-4c8b-9aa8-d47800a0dedd

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Zügiges Hochdrücken an der festen Box
Summary: Einen schnellen Druck bei durchgehendem Handkontakt üben
Purpose: Einen schnellen Druck bei durchgehendem Handkontakt üben
Setup: An einer rutschfesten kippsicheren Box mit beiden Händen schulterbreit in den schrägen Stütz gehen.
Starting position: An einer rutschfesten kippsicheren Box mit beiden Händen schulterbreit in den schrägen Stütz gehen.
Ordered execution: 1. An einer rutschfesten kippsicheren Box mit beiden Händen schulterbreit in den schrägen Stütz gehen.
2. Den Körper langsam absenken und mit beiden Händen zügig in den Stütz zurückdrücken.
3. Oben ruhig anhalten und erst dann zur Box herantreten.
Finish and reset: Oben ruhig anhalten und erst dann zur Box herantreten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Brust und Hüfte bewegen sich gemeinsam; Erst nach sicherem Schrägliegestütz üben und die Hände durchgehend auf der Box lassen
Quality criteria: Brust und Hüfte bewegen sich gemeinsam. Erst nach sicherem Schrägliegestütz üben und die Hände durchgehend auf der Box lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Brust und Hüfte bewegen sich gemeinsam. Langsam hochdrücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Schrägliegestütz üben und die Hände durchgehend auf der Box lassen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Schrägliegestütz üben und die Hände durchgehend auf der Box lassen.
Fallback: Langsam hochdrücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Brisk press from a fixed box incline
Summary: Practise a quick push with continuous hand contact
Purpose: Practise a quick push with continuous hand contact
Setup: Take an incline plank with both hands shoulder-width apart on a fixed non-slip box.
Starting position: Take an incline plank with both hands shoulder-width apart on a fixed non-slip box.
Ordered execution: 1. Take an incline plank with both hands shoulder-width apart on a fixed non-slip box.
2. Lower the body slowly and press briskly back up with both hands.
3. Steady at the top before stepping towards the box.
Finish and reset: Steady at the top before stepping towards the box.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Move chest and hips together; Master incline push-ups first and keep hands on the box throughout
Quality criteria: Move chest and hips together. Master incline push-ups first and keep hands on the box throughout.
Common mistakes and corrections: Control is lost. → Move chest and hips together. Press slowly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master incline push-ups first and keep hands on the box throughout.
Prerequisites: Understand the stop signal. Master incline push-ups first and keep hands on the box throughout.
Fallback: Press slowly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Both palms on TOP of a broad fixed box throughout, incline push-up down and back up. No jumping.'),
  ('named/pine/offset-v2.png','fe65861146eeaf638fea9c43ba5d71f2aea0d8738c8c78a7f81b36d1c5b9c6f1',2172,724,'weighted one hand pull up fast','3290','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0132c46c-cab8-4c65-8a64-727a2324f963

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Einseitig betonter Ringzug mit Fußkontakt
Summary: Die Zuglast bei beidarmigem Griff gezielt verlagern
Purpose: Die Zuglast bei beidarmigem Griff gezielt verlagern
Setup: Zwei geprüfte Ringe auf Brusthöhe über einer festen Matte fassen und mit beiden Füßen am Boden leicht zurücklehnen.
Starting position: Zwei geprüfte Ringe auf Brusthöhe über einer festen Matte fassen und mit beiden Füßen am Boden leicht zurücklehnen.
Ordered execution: 1. Zwei geprüfte Ringe auf Brusthöhe über einer festen Matte fassen und mit beiden Füßen am Boden leicht zurücklehnen.
2. Mit beiden Händen ziehen und den Brustkorb etwas näher an den rechten Ring führen.
3. Die Arme langsam strecken, aufstehen und die Seite wechseln.
Finish and reset: Die Arme langsam strecken, aufstehen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Körper in einer Linie halten; Nur unter direkter Aufsicht nach stabilem Ringrudern mit beiden Händen und Füßen in Kontakt üben
Quality criteria: Den Körper in einer Linie halten. Nur unter direkter Aufsicht nach stabilem Ringrudern mit beiden Händen und Füßen in Kontakt üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Körper in einer Linie halten. Beide Ringe gleich belasten.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Ringrudern mit beiden Händen und Füßen in Kontakt üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Ringrudern mit beiden Händen und Füßen in Kontakt üben.
Fallback: Beide Ringe gleich belasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Foot-supported ring row with a side emphasis
Summary: Shift pulling effort while keeping a two-hand grip
Purpose: Shift pulling effort while keeping a two-hand grip
Setup: Grip two checked chest-height rings above a firm mat and lean back slightly with both feet grounded.
Starting position: Grip two checked chest-height rings above a firm mat and lean back slightly with both feet grounded.
Ordered execution: 1. Grip two checked chest-height rings above a firm mat and lean back slightly with both feet grounded.
2. Pull with both hands and guide the chest a little closer to the right ring.
3. Extend the arms slowly, stand upright and switch sides.
Finish and reset: Extend the arms slowly, stand upright and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the body in line; Require direct supervision and a stable ring row with both hands and feet in contact
Quality criteria: Keep the body in line. Require direct supervision and a stable ring row with both hands and feet in contact.
Common mistakes and corrections: Control is lost. → Keep the body in line. Load the rings equally.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable ring row with both hands and feet in contact.
Prerequisites: Understand the stop signal. Require direct supervision and a stable ring row with both hands and feet in contact.
Fallback: Load the rings equally
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two chest-height rings on separate straps, both hands stay gripping, feet on the floor throughout. Leaned back, row towards right ring, return. Maintain consistent three-quarter side view. Each hand firmly grips its own ring, feet remain fixed on mat throughout, lean a little backwards then pull torso towards right ring and extend arms again, no sideways sway.'),
  ('named/pine/windcord-v1.png','de8fa16366801df4e55889686f66d46f53f004141e42727a3ff37e3ae0db388a',2172,724,'wrist rollerer','0859','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c0b0eed4-5e86-4c71-b5fc-e9da7e1496f1

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Handgelenkroller mit Seil und Last / Wrist roller with cord and load (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders, secondary: Oberarme / Upper Arms

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Seil am Handgelenkroller aufwickeln
Summary: Den Griff beim Aufrollen und Abbremsen kontrollieren
Purpose: Den Griff beim Aufrollen und Abbremsen kontrollieren
Setup: Im Stand einen geprüften Handgelenkroller mit beiden Händen im Obergriff vor dem Bauch halten, die leichte Last hängt frei vor den Füßen.
Starting position: Im Stand einen geprüften Handgelenkroller mit beiden Händen im Obergriff vor dem Bauch halten, die leichte Last hängt frei vor den Füßen.
Ordered execution: 1. Im Stand einen geprüften Handgelenkroller mit beiden Händen im Obergriff vor dem Bauch halten, die leichte Last hängt frei vor den Füßen.
2. Mit kleinen wechselnden Handbewegungen das Seil aufwickeln und die Last etwas anheben.
3. Das Seil langsam abwickeln und die Last sicher auf dem Boden absetzen.
Finish and reset: Das Seil langsam abwickeln und die Last sicher auf dem Boden absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen nah am Körper lassen; Seil und Befestigung prüfen und den Bereich unter der Last frei halten
Quality criteria: Die Ellenbogen nah am Körper lassen. Seil und Befestigung prüfen und den Bereich unter der Last frei halten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen nah am Körper lassen. Den Roller ohne Last drehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Seil und Befestigung prüfen und den Bereich unter der Last frei halten.
Prerequisites: Stoppsignal verstehen. Seil und Befestigung prüfen und den Bereich unter der Last frei halten.
Fallback: Den Roller ohne Last drehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wind and unwind a wrist roller
Summary: Control grip while winding and braking
Purpose: Control grip while winding and braking
Setup: Stand with a checked wrist roller held overhand in both hands at waist level and the light load hanging clear in front of the feet.
Starting position: Stand with a checked wrist roller held overhand in both hands at waist level and the light load hanging clear in front of the feet.
Ordered execution: 1. Stand with a checked wrist roller held overhand in both hands at waist level and the light load hanging clear in front of the feet.
2. Wind the cord with short alternating wrist movements to lift the load slightly.
3. Unwind the cord slowly and rest the load securely on the ground.
Finish and reset: Unwind the cord slowly and rest the load securely on the ground.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbows close to the torso; Check cord and attachment and keep the area below the load clear
Quality criteria: Keep elbows close to the torso. Check cord and attachment and keep the area below the load clear.
Common mistakes and corrections: Control is lost. → Keep elbows close to the torso. Turn the roller without a load.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check cord and attachment and keep the area below the load clear.
Prerequisites: Understand the stop signal. Check cord and attachment and keep the area below the load clear.
Fallback: Turn the roller without a load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One horizontal short wrist roller gripped by both hands. A thin cord wound at centre hangs vertically with ONE small weight at the bottom, well in front of toes. Raise slightly then lower.'),
  ('named/pine/mallet-v1.png','5c3453e11da9eaf54073d7eb5c6b220c7ed2d2100f6121035f1585be77c05379',2172,724,'sledge hammer','1496','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 762dc016-35c3-4649-8504-e9d8f01de9cd

Category and type: ocr-skill; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Hammer / Hammer (quantity 1), Reifen / Tire (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders

Movement patterns: Hüftbeuge / Hinge, Rotieren / Rotate

German exercise reference
Name: Hammerführung zum Reifen ohne Schlag
Summary: Den Weg des Hammerkopfs kontrolliert abbremsen
Purpose: Den Weg des Hammerkopfs kontrolliert abbremsen
Setup: Vor einem flach fixierten Reifen im freien abgesperrten Bereich stehen und einen leichten geprüften Trainingshammer beidhändig unter Brusthöhe halten.
Starting position: Vor einem flach fixierten Reifen im freien abgesperrten Bereich stehen und einen leichten geprüften Trainingshammer beidhändig unter Brusthöhe halten.
Ordered execution: 1. Vor einem flach fixierten Reifen im freien abgesperrten Bereich stehen und einen leichten geprüften Trainingshammer beidhändig unter Brusthöhe halten.
2. Aus einer kleinen Hüftbeuge den Hammerkopf langsam auf die obere Reifenflanke führen und dort sanft auflegen.
3. Den Hammer ruhig zurückführen und erst nach sicherem Ablegen die Griffseite wechseln.
Finish and reset: Den Hammer ruhig zurückführen und erst nach sicherem Ablegen die Griffseite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände bleiben am Stiel; Nur unter direkter Aufsicht mit freier Schutzzone arbeiten und weder ausholen noch zuschlagen
Quality criteria: Die Hände bleiben am Stiel. Nur unter direkter Aufsicht mit freier Schutzzone arbeiten und weder ausholen noch zuschlagen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände bleiben am Stiel. Die Bewegung mit leeren Händen nachzeichnen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit freier Schutzzone arbeiten und weder ausholen noch zuschlagen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit freier Schutzzone arbeiten und weder ausholen noch zuschlagen.
Fallback: Die Bewegung mit leeren Händen nachzeichnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Controlled hammer placement on a tyre without striking
Summary: Brake the path of a hammer head
Purpose: Brake the path of a hammer head
Setup: Face a tyre secured flat on the ground in a cordoned clear area and hold a checked light training hammer in both hands below chest level.
Starting position: Face a tyre secured flat on the ground in a cordoned clear area and hold a checked light training hammer in both hands below chest level.
Ordered execution: 1. Face a tyre secured flat on the ground in a cordoned clear area and hold a checked light training hammer in both hands below chest level.
2. Hinge slightly and slowly guide the hammer head onto the upper sidewall of the tyre, resting it gently.
3. Return smoothly and set the hammer down securely before switching the grip.
Finish and reset: Return smoothly and set the hammer down securely before switching the grip.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both hands on the handle; Require direct supervision and a clear exclusion zone with no backswing or impact
Quality criteria: Keep both hands on the handle. Require direct supervision and a clear exclusion zone with no backswing or impact.
Common mistakes and corrections: Control is lost. → Keep both hands on the handle. Trace the path empty-handed.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a clear exclusion zone with no backswing or impact.
Prerequisites: Understand the stop signal. Require direct supervision and a clear exclusion zone with no backswing or impact.
Fallback: Trace the path empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Tyre lying FLAT on ground, both hands on handle of one small training sledgehammer, head LOW touching top sidewall gently, never raised above chest.'),
  ('named/pine/hex-v1.png','b434f414de457e5eeb438fd6a4d545be6c8ccdb70c42a90174594f87e5e961b5',2172,724,'trap bar deadlift','0811','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a463fa6b-cca8-43fa-a032-967bba5070c8

Category and type: carry-lift; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Sechskantstange / Trap bar (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Kreuzheben mit leerer Trap Bar und hohen Griffen
Summary: Beine und Hüfte beim Anheben gemeinsam strecken
Purpose: Beine und Hüfte beim Anheben gemeinsam strecken
Setup: Auf ebener fester Fläche mittig in eine geprüfte leere Trap Bar treten und mit gebeugten Knien und Hüften beide hohen Griffe fassen.
Starting position: Auf ebener fester Fläche mittig in eine geprüfte leere Trap Bar treten und mit gebeugten Knien und Hüften beide hohen Griffe fassen.
Ordered execution: 1. Auf ebener fester Fläche mittig in eine geprüfte leere Trap Bar treten und mit gebeugten Knien und Hüften beide hohen Griffe fassen.
2. Die Füße gleichmäßig belasten und Knie und Hüften gemeinsam bis zum aufrechten Stand strecken.
3. Die Hüfte zurückführen, die Knie beugen und die Stange vor dem Loslassen vollständig absetzen.
Finish and reset: Die Hüfte zurückführen, die Knie beugen und die Stange vor dem Loslassen vollständig absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Griffe bleiben auf gleicher Höhe; Nur unter direkter Aufsicht nach sicherem Kreuzheben und bei gut beherrschbarem Eigengewicht der Stange üben
Quality criteria: Die Griffe bleiben auf gleicher Höhe. Nur unter direkter Aufsicht nach sicherem Kreuzheben und bei gut beherrschbarem Eigengewicht der Stange üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Griffe bleiben auf gleicher Höhe. Die Bewegung ohne Stange üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Kreuzheben und bei gut beherrschbarem Eigengewicht der Stange üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Kreuzheben und bei gut beherrschbarem Eigengewicht der Stange üben.
Fallback: Die Bewegung ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Empty high-handle trap bar deadlift
Summary: Extend knees and hips together during a lift
Purpose: Extend knees and hips together during a lift
Setup: On a firm level surface step inside a checked empty trap bar and bend knees and hips to take both raised handles.
Starting position: On a firm level surface step inside a checked empty trap bar and bend knees and hips to take both raised handles.
Ordered execution: 1. On a firm level surface step inside a checked empty trap bar and bend knees and hips to take both raised handles.
2. Press evenly through the feet and extend knees and hips together to stand upright.
3. Send hips back, bend the knees and set the bar fully down before letting go.
Finish and reset: Send hips back, bend the knees and set the bar fully down before letting go.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the handles level; Require direct supervision, sound deadlift technique and an easily manageable empty bar
Quality criteria: Keep the handles level. Require direct supervision, sound deadlift technique and an easily manageable empty bar.
Common mistakes and corrections: Control is lost. → Keep the handles level. Practise without the bar.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, sound deadlift technique and an easily manageable empty bar.
Prerequisites: Understand the stop signal. Require direct supervision, sound deadlift technique and an easily manageable empty bar.
Fallback: Practise without the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Single bare hexagonal trap bar with two high parallel handles and no plates. Athlete stands INSIDE the hexagon, hands beside thighs at both sides. Lift then set down.'),
  ('named/pine/longside-v1.png','d9be1166bd8e4b3151839e4177e51442af690c377cc6c2676e610020b9451621',2172,724,'weighted cossack squats (male)','3643','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 94dd1bc2-c726-49d7-9384-2c51c3df6b74

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Medizinball / Medicine Ball (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Adduktoren / Adductors, secondary: Core / Core, secondary: Hüfte / Hips, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Kniebeuge / Squat

German exercise reference
Name: Seitliche Kniebeuge im breiten Stand mit leichtem Ball
Summary: Die Hüfte seitlich über ein gebeugtes Bein verlagern
Purpose: Die Hüfte seitlich über ein gebeugtes Bein verlagern
Setup: Im breiten Stand einen leichten Medizinball mit beiden Händen vor der Brust halten.
Starting position: Im breiten Stand einen leichten Medizinball mit beiden Händen vor der Brust halten.
Ordered execution: 1. Im breiten Stand einen leichten Medizinball mit beiden Händen vor der Brust halten.
2. Das Gewicht nach rechts verlagern und das rechte Knie leicht beugen, das linke Bein bleibt lang.
3. Mit beiden Füßen am Boden zur Mitte zurückdrücken und die Seite wechseln.
Finish and reset: Mit beiden Füßen am Boden zur Mitte zurückdrücken und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das gebeugte Knie zeigt in Fußrichtung; Erst nach sicherer seitlicher Kniebeuge ohne Last üben und die Tiefe frei wählen
Quality criteria: Das gebeugte Knie zeigt in Fußrichtung. Erst nach sicherer seitlicher Kniebeuge ohne Last üben und die Tiefe frei wählen.
Common mistakes and corrections: Kontrolle geht verloren. → Das gebeugte Knie zeigt in Fußrichtung. Den Ball weglassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherer seitlicher Kniebeuge ohne Last üben und die Tiefe frei wählen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherer seitlicher Kniebeuge ohne Last üben und die Tiefe frei wählen.
Fallback: Den Ball weglassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide-stance side squat with a light ball
Summary: Shift the hips sideways over a bending leg
Purpose: Shift the hips sideways over a bending leg
Setup: Take a wide stance holding a light medicine ball in both hands at chest level.
Starting position: Take a wide stance holding a light medicine ball in both hands at chest level.
Ordered execution: 1. Take a wide stance holding a light medicine ball in both hands at chest level.
2. Shift to the right and bend the right knee slightly while keeping the left leg long.
3. Press back to centre with both feet planted and switch sides.
Finish and reset: Press back to centre with both feet planted and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track the bending knee towards the toes; Master an unloaded side squat first and choose a comfortable depth
Quality criteria: Track the bending knee towards the toes. Master an unloaded side squat first and choose a comfortable depth.
Common mistakes and corrections: Control is lost. → Track the bending knee towards the toes. Leave out the ball.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master an unloaded side squat first and choose a comfortable depth.
Prerequisites: Understand the stop signal. Master an unloaded side squat first and choose a comfortable depth.
Fallback: Leave out the ball
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view, ball held tightly in both hands at chest. Wide stance. Side squat on right knee then return.'),
  ('named/pine/ballcurl-v1.png','18561183730ebe9f10ff52c8405cc61d21f9a1ad282f1e6d291cc66e8e611e10',2172,724,'weighted crunch','0832','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2a16cbda-0640-476f-b5b2-fc3d51913a23

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Medizinball / Medicine Ball (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kurzer Crunch mit Medizinball an der Brust
Summary: Den Oberkörper bei brustnaher Last leicht aufrollen
Purpose: Den Oberkörper bei brustnaher Last leicht aufrollen
Setup: In Rückenlage auf der Matte beide Füße aufstellen und einen kleinen leichten Medizinball mit beiden Händen am Brustbein halten.
Starting position: In Rückenlage auf der Matte beide Füße aufstellen und einen kleinen leichten Medizinball mit beiden Händen am Brustbein halten.
Ordered execution: 1. In Rückenlage auf der Matte beide Füße aufstellen und einen kleinen leichten Medizinball mit beiden Händen am Brustbein halten.
2. Ausatmen und die Schulterblätter ein kleines Stück anheben, der Ball bleibt an der Brust.
3. Langsam ablegen und den Ball mit beiden Händen zur Seite bringen.
Finish and reset: Langsam ablegen und den Ball mit beiden Händen zur Seite bringen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken lang lassen; Erst nach sicherem Aufrollen ohne Gewicht üben und den Ball immer unterhalb des Kinns festhalten
Quality criteria: Den Nacken lang lassen. Erst nach sicherem Aufrollen ohne Gewicht üben und den Ball immer unterhalb des Kinns festhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken lang lassen. Ohne Ball aufrollen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Aufrollen ohne Gewicht üben und den Ball immer unterhalb des Kinns festhalten.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Aufrollen ohne Gewicht üben und den Ball immer unterhalb des Kinns festhalten.
Fallback: Ohne Ball aufrollen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short curl with a medicine ball at the chest
Summary: Curl the upper body slightly with a close load
Purpose: Curl the upper body slightly with a close load
Setup: Lie face up on a mat with feet planted and hold a small light medicine ball in both hands at the sternum.
Starting position: Lie face up on a mat with feet planted and hold a small light medicine ball in both hands at the sternum.
Ordered execution: 1. Lie face up on a mat with feet planted and hold a small light medicine ball in both hands at the sternum.
2. Exhale and lift the shoulder blades a short way keeping the ball against the chest.
3. Lower slowly and move the ball to one side with both hands.
Finish and reset: Lower slowly and move the ball to one side with both hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Master unweighted curls first and keep a firm hold below chin level throughout
Quality criteria: Keep the neck long. Master unweighted curls first and keep a firm hold below chin level throughout.
Common mistakes and corrections: Control is lost. → Keep the neck long. Curl without the ball.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master unweighted curls first and keep a firm hold below chin level throughout.
Prerequisites: Understand the stop signal. Master unweighted curls first and keep a firm hold below chin level throughout.
Fallback: Curl without the ball
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying on mat feet planted. Small medicine ball held at chest, short curl, lower back down.'),
  ('named/pine/kneelraise-v1.png','8b27aafcd239ccbe3b4eaaead543cf32b5b2b966db253c09c98db61b41a66237',2172,724,'weighted kneeling step with swing','3641','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7ca9bc74-161e-4881-a291-09ce82e16d61

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Ballheben im hohen Kniestand
Summary: Die Schultern bewegen und die Hüfte gestreckt halten
Purpose: Die Schultern bewegen und die Hüfte gestreckt halten
Setup: Auf der Matte aufrecht knien und einen leichten Schaumstoffball mit beiden Händen vor den Oberschenkeln halten.
Starting position: Auf der Matte aufrecht knien und einen leichten Schaumstoffball mit beiden Händen vor den Oberschenkeln halten.
Ordered execution: 1. Auf der Matte aufrecht knien und einen leichten Schaumstoffball mit beiden Händen vor den Oberschenkeln halten.
2. Den Ball mit langen Armen ohne Schwung bis zur Schulterhöhe heben.
3. Langsam absenken und die Hüfte zu den Fersen führen.
Finish and reset: Langsam absenken und die Hüfte zu den Fersen führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben über dem Becken; Nur bei stabilem Kniestand und ohne Ausweichen im Rücken üben
Quality criteria: Die Rippen bleiben über dem Becken. Nur bei stabilem Kniestand und ohne Ausweichen im Rücken üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben über dem Becken. Nur bis zum Bauch heben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei stabilem Kniestand und ohne Ausweichen im Rücken üben.
Prerequisites: Stoppsignal verstehen. Nur bei stabilem Kniestand und ohne Ausweichen im Rücken üben.
Fallback: Nur bis zum Bauch heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Ball lift in tall kneeling
Summary: Move the shoulders while keeping the hips extended
Purpose: Move the shoulders while keeping the hips extended
Setup: Kneel tall on a mat holding a light foam ball in both hands in front of the thighs.
Starting position: Kneel tall on a mat holding a light foam ball in both hands in front of the thighs.
Ordered execution: 1. Kneel tall on a mat holding a light foam ball in both hands in front of the thighs.
2. Raise the ball smoothly to shoulder height with long arms and no swing.
3. Lower slowly and ease the hips towards the heels.
Finish and reset: Lower slowly and ease the hips towards the heels.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs over the pelvis; Require stable kneeling and stop if the back starts to arch
Quality criteria: Keep ribs over the pelvis. Require stable kneeling and stop if the back starts to arch.
Common mistakes and corrections: Control is lost. → Keep ribs over the pelvis. Raise only to waist height.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require stable kneeling and stop if the back starts to arch.
Prerequisites: Understand the stop signal. Require stable kneeling and stop if the back starts to arch.
Fallback: Raise only to waist height
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Kneeling on mat, two hands hold ONE foam ball. Lift to shoulder level then lower and sit back towards heels.'),
  ('named/pine/stepraise-v1.png','1d39c92b7d280507f1413d1d0295d88ef84bceaf33ff62dbdcd23eb675a6808c',2149,732,'weighted lunge with swing twisted','3644','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c567c144-f653-4253-8e7b-aa4380553b9b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Medizinball / Medicine Ball (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Kurzer Ausfallschritt mit Anheben des Balls
Summary: Schrittlänge und Armbewegung koordinieren
Purpose: Schrittlänge und Armbewegung koordinieren
Setup: Im aufrechten Stand einen kleinen leichten Medizinball mit beiden Händen am Bauch halten.
Starting position: Im aufrechten Stand einen kleinen leichten Medizinball mit beiden Händen am Bauch halten.
Ordered execution: 1. Im aufrechten Stand einen kleinen leichten Medizinball mit beiden Händen am Bauch halten.
2. Rechts kurz nach vorn steigen, beide Knie leicht beugen und den Ball langsam bis Brusthöhe anheben.
3. Den Ball zum Bauch senken, zurücksteigen und das Bein wechseln.
Finish and reset: Den Ball zum Bauch senken, zurücksteigen und das Bein wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das vordere Knie folgt der Fußrichtung; Erst nach sicheren Ausfallschritten ohne Last und ohne Schwung üben
Quality criteria: Das vordere Knie folgt der Fußrichtung. Erst nach sicheren Ausfallschritten ohne Last und ohne Schwung üben.
Common mistakes and corrections: Kontrolle geht verloren. → Das vordere Knie folgt der Fußrichtung. Einen kleineren Schritt ohne Ball machen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicheren Ausfallschritten ohne Last und ohne Schwung üben.
Prerequisites: Stoppsignal verstehen. Erst nach sicheren Ausfallschritten ohne Last und ohne Schwung üben.
Fallback: Einen kleineren Schritt ohne Ball machen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short forward lunge with a ball lift
Summary: Coordinate stride and arm movement
Purpose: Coordinate stride and arm movement
Setup: Stand tall holding a small light medicine ball in both hands at waist level.
Starting position: Stand tall holding a small light medicine ball in both hands at waist level.
Ordered execution: 1. Stand tall holding a small light medicine ball in both hands at waist level.
2. Take a short right step forwards, bend both knees slightly and raise the ball slowly to chest height.
3. Lower the ball to the waist, step back and switch legs.
Finish and reset: Lower the ball to the waist, step back and switch legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track the leading knee towards the toes; Master unloaded lunges first and move without swinging
Quality criteria: Track the leading knee towards the toes. Master unloaded lunges first and move without swinging.
Common mistakes and corrections: Control is lost. → Track the leading knee towards the toes. Take a smaller step without the ball.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master unloaded lunges first and move without swinging.
Prerequisites: Understand the stop signal. Master unloaded lunges first and move without swinging.
Fallback: Take a smaller step without the ball
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Small ball held by both hands. Short forward lunge raising ball to chest height then step back.'),
  ('named/pine/reachcurl-v1.png','7d1ffff70b671073889898923200bde619130758a6ae4bdfd82da6a2ed07e85b',2172,724,'weighted overhead crunch (on stability ball)','0840','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2d1f1173-18d3-42bc-abd9-67e7b7dcefc5

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Aufrollen am Gymnastikball mit schrägem Vorreichen
Summary: Das Aufrollen mit der Armführung verbinden
Purpose: Das Aufrollen mit der Armführung verbinden
Setup: Am Boden sitzen, den Rücken an einen an der Wand gesicherten Gymnastikball lehnen und einen leichten Schaumstoffball an der Brust halten.
Starting position: Am Boden sitzen, den Rücken an einen an der Wand gesicherten Gymnastikball lehnen und einen leichten Schaumstoffball an der Brust halten.
Ordered execution: 1. Am Boden sitzen, den Rücken an einen an der Wand gesicherten Gymnastikball lehnen und einen leichten Schaumstoffball an der Brust halten.
2. Mit beiden Händen schräg nach vorn oben reichen und den oberen Rücken leicht vom großen Ball lösen.
3. Den kleinen Ball zur Brust zurückführen und den Rücken wieder anlehnen.
Finish and reset: Den kleinen Ball zur Brust zurückführen und den Rücken wieder anlehnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße breit aufstellen; Nur bei sicherer Auflage üben und den kleinen Ball immer vor dem Körper und unter Augenhöhe halten
Quality criteria: Die Füße breit aufstellen. Nur bei sicherer Auflage üben und den kleinen Ball immer vor dem Körper und unter Augenhöhe halten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße breit aufstellen. Den kleinen Ball weglassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherer Auflage üben und den kleinen Ball immer vor dem Körper und unter Augenhöhe halten.
Prerequisites: Stoppsignal verstehen. Nur bei sicherer Auflage üben und den kleinen Ball immer vor dem Körper und unter Augenhöhe halten.
Fallback: Den kleinen Ball weglassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Ball-supported curl with a diagonal forward reach
Summary: Combine curling with a forward arm reach
Purpose: Combine curling with a forward arm reach
Setup: Sit on the ground with the back against a stability ball secured at a wall and hold a light foam ball at the chest.
Starting position: Sit on the ground with the back against a stability ball secured at a wall and hold a light foam ball at the chest.
Ordered execution: 1. Sit on the ground with the back against a stability ball secured at a wall and hold a light foam ball at the chest.
2. Reach diagonally forwards and up with both hands while lifting the upper back slightly away from the large ball.
3. Return the small ball to the chest and lean back onto the support.
Finish and reset: Return the small ball to the chest and lean back onto the support.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Plant the feet wide; Require steady support and keep the small ball in front below eye level throughout
Quality criteria: Plant the feet wide. Require steady support and keep the small ball in front below eye level throughout.
Common mistakes and corrections: Control is lost. → Plant the feet wide. Leave out the small ball.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require steady support and keep the small ball in front below eye level throughout.
Prerequisites: Understand the stop signal. Require steady support and keep the small ball in front below eye level throughout.
Fallback: Leave out the small ball
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated ON FLOOR throughout. TWO DIFFERENT balls: large grey ball on floor between back and wall, small red foam ball held in hands. Curl slightly reaching forward with small ball below eye level.'),
  ('named/pine/turnlow-v1.png','3d329ad99e15041a15a8daecc31bd62e5460cfc77384c1998ba2f8dc08a3953a',2172,724,'weighted russian twist','0846','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b98cd4cf-b692-4d65-9af6-81a49ad6716c

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Medizinball / Medicine Ball (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Sitzdrehung mit leichtem Medizinball an der Taille
Summary: Die Rumpfdrehung mit körpernaher Last abbremsen
Purpose: Die Rumpfdrehung mit körpernaher Last abbremsen
Setup: Auf einer Matte aufrecht sitzen, beide Füße aufstellen und einen leichten Medizinball mit beiden Händen knapp über dem Schoß halten.
Starting position: Auf einer Matte aufrecht sitzen, beide Füße aufstellen und einen leichten Medizinball mit beiden Händen knapp über dem Schoß halten.
Ordered execution: 1. Auf einer Matte aufrecht sitzen, beide Füße aufstellen und einen leichten Medizinball mit beiden Händen knapp über dem Schoß halten.
2. Den Brustkorb leicht nach rechts drehen und den Ball zur rechten Hüfte führen.
3. Mittig kurz anhalten und zur anderen Seite drehen.
Finish and reset: Mittig kurz anhalten und zur anderen Seite drehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt ruhig; Nur nach stabiler Sitzdrehung ohne Last üben und beide Füße am Boden lassen
Quality criteria: Das Becken bleibt ruhig. Nur nach stabiler Sitzdrehung ohne Last üben und beide Füße am Boden lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt ruhig. Die Hände leer lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach stabiler Sitzdrehung ohne Last üben und beide Füße am Boden lassen.
Prerequisites: Stoppsignal verstehen. Nur nach stabiler Sitzdrehung ohne Last üben und beide Füße am Boden lassen.
Fallback: Die Hände leer lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated turn with a light medicine ball at waist level
Summary: Brake rotation with a close load
Purpose: Brake rotation with a close load
Setup: Sit tall on a mat with both feet planted and a light medicine ball held just above the lap in both hands.
Starting position: Sit tall on a mat with both feet planted and a light medicine ball held just above the lap in both hands.
Ordered execution: 1. Sit tall on a mat with both feet planted and a light medicine ball held just above the lap in both hands.
2. Turn the chest slightly to the right guiding the ball towards the right hip.
3. Pause at centre before turning to the other side.
Finish and reset: Pause at centre before turning to the other side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis still; Master unloaded seated turns first and keep both feet grounded
Quality criteria: Keep the pelvis still. Master unloaded seated turns first and keep both feet grounded.
Common mistakes and corrections: Control is lost. → Keep the pelvis still. Leave hands empty.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master unloaded seated turns first and keep both feet grounded.
Prerequisites: Understand the stop signal. Master unloaded seated turns first and keep both feet grounded.
Fallback: Leave hands empty
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit on mat, both feet planted. Small medicine ball moves close to waist towards hip then centre.'),
  ('named/pine/turnheel-v1.png','042749e0afa18231344b2a4be974f7e634bdc2f7d7d00c52090ad2c835768f64',2172,724,'weighted russian twist (legs up)','0845','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2ae1d5c3-04e3-42fc-8d2d-5a95c3ff79cf

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Balancieren / Balance, Rotieren / Rotate

German exercise reference
Name: Sitzdrehung mit abwechselndem Fersenheben
Summary: Das Becken beim Wechsel der Fußbelastung stabilisieren
Purpose: Das Becken beim Wechsel der Fußbelastung stabilisieren
Setup: Auf der Matte mit aufgestellten Füßen sitzen und einen Schaumstoffball beidhändig vor der Brust halten.
Starting position: Auf der Matte mit aufgestellten Füßen sitzen und einen Schaumstoffball beidhändig vor der Brust halten.
Ordered execution: 1. Auf der Matte mit aufgestellten Füßen sitzen und einen Schaumstoffball beidhändig vor der Brust halten.
2. Die rechte Ferse leicht lösen und den Brustkorb mit dem Ball ein kleines Stück nach links drehen.
3. Mittig die Ferse abstellen und danach die Seiten wechseln.
Finish and reset: Mittig die Ferse abstellen und danach die Seiten wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Fußspitzen bleiben unten; Erst nach ruhiger Sitzdrehung mit beiden Füßen am Boden üben und bei Wackeln absetzen
Quality criteria: Die Fußspitzen bleiben unten. Erst nach ruhiger Sitzdrehung mit beiden Füßen am Boden üben und bei Wackeln absetzen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Fußspitzen bleiben unten. Die Fersen unten lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach ruhiger Sitzdrehung mit beiden Füßen am Boden üben und bei Wackeln absetzen.
Prerequisites: Stoppsignal verstehen. Erst nach ruhiger Sitzdrehung mit beiden Füßen am Boden üben und bei Wackeln absetzen.
Fallback: Die Fersen unten lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated turn with alternating heel lifts
Summary: Steady the pelvis while changing foot pressure
Purpose: Steady the pelvis while changing foot pressure
Setup: Sit on a mat with both feet planted holding a foam ball in both hands at chest level.
Starting position: Sit on a mat with both feet planted holding a foam ball in both hands at chest level.
Ordered execution: 1. Sit on a mat with both feet planted holding a foam ball in both hands at chest level.
2. Lift the right heel slightly and turn the chest and ball a short way left.
3. Return to centre and set the heel down before changing sides.
Finish and reset: Return to centre and set the heel down before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep toes grounded; Master steady turns with both feet planted and lower the heel if balance shifts
Quality criteria: Keep toes grounded. Master steady turns with both feet planted and lower the heel if balance shifts.
Common mistakes and corrections: Control is lost. → Keep toes grounded. Keep both heels down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master steady turns with both feet planted and lower the heel if balance shifts.
Prerequisites: Understand the stop signal. Master steady turns with both feet planted and lower the heel if balance shifts.
Fallback: Keep both heels down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit with knees bent. Both toes stay down. Turn slightly left with right heel slightly raised. Foam ball at chest.'),
  ('named/pine/balltwist-v1.png','afcf2a3ce76c8c3a75d959d7279ed85f491bd3e37723b4af9b8bfe787fd58a39',2172,724,'weighted seated twist (on stability ball)','0849','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5dcdfef6-b2d6-4c91-8d23-00041dccdb7d

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Hüfte / Hips

Movement patterns: Balancieren / Balance, Rotieren / Rotate

German exercise reference
Name: Sitzdrehung mit Schaumstoffball auf gesichertem Gymnastikball
Summary: Den Brustkorb über dem stabilen Sitz drehen
Purpose: Den Brustkorb über dem stabilen Sitz drehen
Setup: Auf einem an der Wand gesicherten Gymnastikball breitbeinig sitzen und einen kleinen Schaumstoffball an die Brust nehmen.
Starting position: Auf einem an der Wand gesicherten Gymnastikball breitbeinig sitzen und einen kleinen Schaumstoffball an die Brust nehmen.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball breitbeinig sitzen und einen kleinen Schaumstoffball an die Brust nehmen.
2. Den Brustkorb mit dem kleinen Ball behutsam nach rechts drehen und beide Füße belasten.
3. Zur Mitte zurückkehren und nach einem kurzen Halt nach links drehen.
Finish and reset: Zur Mitte zurückkehren und nach einem kurzen Halt nach links drehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt mittig; Erst nach sicherem Ballsitz üben und bei seitlicher Bewegung des Sitzballs stoppen
Quality criteria: Das Becken bleibt mittig. Erst nach sicherem Ballsitz üben und bei seitlicher Bewegung des Sitzballs stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt mittig. Den kleinen Ball weglassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Ballsitz üben und bei seitlicher Bewegung des Sitzballs stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Ballsitz üben und bei seitlicher Bewegung des Sitzballs stoppen.
Fallback: Den kleinen Ball weglassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated foam ball turn on a secured stability ball
Summary: Turn the chest over a steady seat
Purpose: Turn the chest over a steady seat
Setup: Sit on a stability ball secured against a wall with feet planted wide and a small foam ball held at the chest.
Starting position: Sit on a stability ball secured against a wall with feet planted wide and a small foam ball held at the chest.
Ordered execution: 1. Sit on a stability ball secured against a wall with feet planted wide and a small foam ball held at the chest.
2. Gently turn the chest and small ball to the right with pressure through both feet.
3. Return to centre, pause and then turn left.
Finish and reset: Return to centre, pause and then turn left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis centred; Master steady ball sitting first and stop if the seat drifts sideways
Quality criteria: Keep the pelvis centred. Master steady ball sitting first and stop if the seat drifts sideways.
Common mistakes and corrections: Control is lost. → Keep the pelvis centred. Leave out the small ball.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master steady ball sitting first and stop if the seat drifts sideways.
Prerequisites: Understand the stop signal. Master steady ball sitting first and stop if the seat drifts sideways.
Fallback: Leave out the small ball
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on ONE large grey ball secured at wall, feet planted. TWO hands hold small red ball at chest. Slight right then left turn.'),
  ('named/pine/sideslide-v1.png','09282d57e64c66ee8637f8d46a1808e3eceacdc40c997bc5f2530c9883c45f78',2172,724,'weighted side bend (on stability ball)','0850','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 358fe88d-88f3-427b-8a6f-9c02bb124af1

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Gymnastikball / Stability ball (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Hüfte / Hips, secondary: Unterer Rücken / Lower Back

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Seitliches Absenken eines Balls im gesicherten Ballsitz
Summary: Die seitliche Rumpfneigung kontrollieren
Purpose: Die seitliche Rumpfneigung kontrollieren
Setup: Auf einem an der Wand gesicherten Gymnastikball mit breitem Fußstand sitzen und einen kleinen Schaumstoffball rechts neben der Hüfte halten.
Starting position: Auf einem an der Wand gesicherten Gymnastikball mit breitem Fußstand sitzen und einen kleinen Schaumstoffball rechts neben der Hüfte halten.
Ordered execution: 1. Auf einem an der Wand gesicherten Gymnastikball mit breitem Fußstand sitzen und einen kleinen Schaumstoffball rechts neben der Hüfte halten.
2. Den Ball seitlich eine Handbreit absenken und den Rumpf leicht nach rechts neigen.
3. Langsam aufrichten und den kleinen Ball vor dem Bauch in die linke Hand geben.
Finish and reset: Langsam aufrichten und den kleinen Ball vor dem Bauch in die linke Hand geben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Sitzbeine bleiben belastet; Nur bei stabilem Sitz und mit beiden Füßen am Boden üben, bei seitlichem Wegrollen stoppen
Quality criteria: Beide Sitzbeine bleiben belastet. Nur bei stabilem Sitz und mit beiden Füßen am Boden üben, bei seitlichem Wegrollen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Sitzbeine bleiben belastet. Beide Hände an die Hüften legen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei stabilem Sitz und mit beiden Füßen am Boden üben, bei seitlichem Wegrollen stoppen.
Prerequisites: Stoppsignal verstehen. Nur bei stabilem Sitz und mit beiden Füßen am Boden üben, bei seitlichem Wegrollen stoppen.
Fallback: Beide Hände an die Hüften legen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small side dip with a foam ball seated on a secured stability ball
Summary: Control a small sideways trunk lean
Purpose: Control a small sideways trunk lean
Setup: Sit with feet wide on a stability ball secured against a wall and hold a small foam ball beside the right hip.
Starting position: Sit with feet wide on a stability ball secured against a wall and hold a small foam ball beside the right hip.
Ordered execution: 1. Sit with feet wide on a stability ball secured against a wall and hold a small foam ball beside the right hip.
2. Lower the small ball one hand span at the side while tilting the trunk a little to the right.
3. Sit tall slowly and pass the small ball across the waist to the left hand.
Finish and reset: Sit tall slowly and pass the small ball across the waist to the left hand.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep pressure on both sitting bones; Require stable sitting with both feet planted and stop if the seat rolls sideways
Quality criteria: Keep pressure on both sitting bones. Require stable sitting with both feet planted and stop if the seat rolls sideways.
Common mistakes and corrections: Control is lost. → Keep pressure on both sitting bones. Place both hands on the hips.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require stable sitting with both feet planted and stop if the seat rolls sideways.
Prerequisites: Understand the stop signal. Require stable sitting with both feet planted and stop if the seat rolls sideways.
Fallback: Place both hands on the hips
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on large grey ball against wall, holding a small red foam ball beside hip in one hand. Tilt to that side slightly. Two feet flat.'),
  ('named/pine/bagpause-v1.png','9a7eab29116f17e9c8416299d4a90dc15c4d5e51a064f02c40d52329238ff6da',2172,724,'weighted squat','0851','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2a9faf07-3070-4122-815d-728971f4c466

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Kniebeuge mit Brustgriff am Sandsack und Zwischenhalt
Summary: Die Beinachse in der kurzen Haltephase stabilisieren
Purpose: Die Beinachse in der kurzen Haltephase stabilisieren
Setup: Einen leichten geschlossenen Sandsack mit beiden Armen eng vor der Brust halten und schulterbreit stehen.
Starting position: Einen leichten geschlossenen Sandsack mit beiden Armen eng vor der Brust halten und schulterbreit stehen.
Ordered execution: 1. Einen leichten geschlossenen Sandsack mit beiden Armen eng vor der Brust halten und schulterbreit stehen.
2. Die Hüfte nach hinten führen, beide Knie bequem beugen und kurz ruhig halten.
3. Über beide Füße aufstehen und den Sandsack mit gebeugten Knien kontrolliert ablegen.
Finish and reset: Über beide Füße aufstehen und den Sandsack mit gebeugten Knien kontrolliert ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie zeigen zu den Fußspitzen; Erst nach sicherer Kniebeuge ohne Last üben und die Sicht über den Sandsack frei halten
Quality criteria: Die Knie zeigen zu den Fußspitzen. Erst nach sicherer Kniebeuge ohne Last üben und die Sicht über den Sandsack frei halten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie zeigen zu den Fußspitzen. Die Kniebeuge ohne Sack üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherer Kniebeuge ohne Last üben und die Sicht über den Sandsack frei halten.
Prerequisites: Stoppsignal verstehen. Erst nach sicherer Kniebeuge ohne Last üben und die Sicht über den Sandsack frei halten.
Fallback: Die Kniebeuge ohne Sack üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Paused bear-hug sandbag squat
Summary: Steady knee alignment during a brief pause
Purpose: Steady knee alignment during a brief pause
Setup: Stand shoulder-width apart hugging a light sealed sandbag close to the chest in both arms.
Starting position: Stand shoulder-width apart hugging a light sealed sandbag close to the chest in both arms.
Ordered execution: 1. Stand shoulder-width apart hugging a light sealed sandbag close to the chest in both arms.
2. Send hips back, bend both knees to a comfortable depth and pause briefly.
3. Stand through both feet and set the bag down under control with bent knees.
Finish and reset: Stand through both feet and set the bag down under control with bent knees.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees towards toes; Master an unloaded squat first and keep vision clear above the bag
Quality criteria: Track knees towards toes. Master an unloaded squat first and keep vision clear above the bag.
Common mistakes and corrections: Control is lost. → Track knees towards toes. Squat without the bag.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master an unloaded squat first and keep vision clear above the bag.
Prerequisites: Understand the stop signal. Master an unloaded squat first and keep vision clear above the bag.
Fallback: Squat without the bag
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sealed sandbag hugged at chest with both arms. Squat, pause, rise. No other equipment.'),
  ('named/pine/frontraise-v1.png','5bb507b6f9c07b8401bce4b734aea1983b46453b7f212caadd06412ef60e0d4e',2146,733,'dumbbell front raise v. 2','0309','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 594c3f4a-0ebb-4ff3-b1cd-bf99490959ee

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Brust / Chest, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Gleichzeitiges Frontheben mit zwei Kurzhanteln
Summary: Die Arme ohne Rumpfschwung nach vorn heben
Purpose: Die Arme ohne Rumpfschwung nach vorn heben
Setup: Im hüftbreiten Stand zwei leichte Kurzhanteln vor den Oberschenkeln halten, die Handflächen zeigen zu den Beinen.
Starting position: Im hüftbreiten Stand zwei leichte Kurzhanteln vor den Oberschenkeln halten, die Handflächen zeigen zu den Beinen.
Ordered execution: 1. Im hüftbreiten Stand zwei leichte Kurzhanteln vor den Oberschenkeln halten, die Handflächen zeigen zu den Beinen.
2. Beide Arme mit weichen Ellenbogen gemeinsam nach vorn bis höchstens Schulterhöhe heben.
3. Die Hanteln langsam vor die Oberschenkel zurückführen.
Finish and reset: Die Hanteln langsam vor die Oberschenkel zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern tief lassen; Nur bei freier schmerzloser Armbewegung und ohne Rücklage üben
Quality criteria: Die Schultern tief lassen. Nur bei freier schmerzloser Armbewegung und ohne Rücklage üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern tief lassen. Die Bewegung mit leeren Händen üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei freier schmerzloser Armbewegung und ohne Rücklage üben.
Prerequisites: Stoppsignal verstehen. Nur bei freier schmerzloser Armbewegung und ohne Rücklage üben.
Fallback: Die Bewegung mit leeren Händen üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Simultaneous two-dumbbell front raise
Summary: Raise the arms forwards without trunk swing
Purpose: Raise the arms forwards without trunk swing
Setup: Stand hip-width apart holding two light dumbbells in front of the thighs with palms facing the legs.
Starting position: Stand hip-width apart holding two light dumbbells in front of the thighs with palms facing the legs.
Ordered execution: 1. Stand hip-width apart holding two light dumbbells in front of the thighs with palms facing the legs.
2. Lift both arms forwards together with soft elbows no higher than shoulder level.
3. Slowly lower the dumbbells to the front of the thighs.
Finish and reset: Slowly lower the dumbbells to the front of the thighs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders down; Require pain-free arm movement and stop if leaning back
Quality criteria: Keep shoulders down. Require pain-free arm movement and stop if leaning back.
Common mistakes and corrections: Control is lost. → Keep shoulders down. Practise with empty hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require pain-free arm movement and stop if leaning back.
Prerequisites: Understand the stop signal. Require pain-free arm movement and stop if leaning back.
Fallback: Practise with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two small dumbbells palms towards thighs. Arms extend straight forwards to shoulder level then down.'),
  ('named/pine/rearwing-v1.png','d0ebfc7fd00fda48045b269543ac6111c5d190ec2a71c67c89a0685b7910e14c',2172,724,'dumbbell rear fly','0378','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 874f8b1d-0c3a-40f2-87d1-d859f0036125

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Vorgebeugtes Seitheben mit zwei Kurzhanteln
Summary: Die hinteren Schultern beim seitlichen Öffnen einsetzen
Purpose: Die hinteren Schultern beim seitlichen Öffnen einsetzen
Setup: Mit einer leichten Kurzhantel in jeder Hand die Knie leicht beugen und den Oberkörper aus der Hüfte nach vorn neigen.
Starting position: Mit einer leichten Kurzhantel in jeder Hand die Knie leicht beugen und den Oberkörper aus der Hüfte nach vorn neigen.
Ordered execution: 1. Mit einer leichten Kurzhantel in jeder Hand die Knie leicht beugen und den Oberkörper aus der Hüfte nach vorn neigen.
2. Beide Arme mit leicht gebeugten Ellenbogen seitlich bis höchstens auf Rumpfhöhe heben.
3. Die Hanteln langsam unter die Schultern senken und erst dann aufrichten.
Finish and reset: Die Hanteln langsam unter die Schultern senken und erst dann aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken lang halten; Nur bei sicherer Hüftbeuge mit ruhigem Rücken üben und bei Schwung abbrechen
Quality criteria: Den Nacken lang halten. Nur bei sicherer Hüftbeuge mit ruhigem Rücken üben und bei Schwung abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken lang halten. Ohne Hanteln öffnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherer Hüftbeuge mit ruhigem Rücken üben und bei Schwung abbrechen.
Prerequisites: Stoppsignal verstehen. Nur bei sicherer Hüftbeuge mit ruhigem Rücken üben und bei Schwung abbrechen.
Fallback: Ohne Hanteln öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent-over reverse fly with two dumbbells
Summary: Use the rear shoulders to open the arms sideways
Purpose: Use the rear shoulders to open the arms sideways
Setup: With a light dumbbell in each hand bend the knees slightly and hinge forward from the hips.
Starting position: With a light dumbbell in each hand bend the knees slightly and hinge forward from the hips.
Ordered execution: 1. With a light dumbbell in each hand bend the knees slightly and hinge forward from the hips.
2. Lift both arms sideways with elbows slightly bent no higher than the torso.
3. Lower the weights slowly beneath the shoulders before standing tall.
Finish and reset: Lower the weights slowly beneath the shoulders before standing tall.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Master a stable hinge with a steady spine and stop if momentum takes over
Quality criteria: Keep the neck long. Master a stable hinge with a steady spine and stop if momentum takes over.
Common mistakes and corrections: Control is lost. → Keep the neck long. Open arms without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master a stable hinge with a steady spine and stop if momentum takes over.
Prerequisites: Understand the stop signal. Master a stable hinge with a steady spine and stop if momentum takes over.
Fallback: Open arms without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front angled view. Stay hinged and lift two small dumbbells OUT TO THE SIDES with elbows almost straight then lower.'),
  ('named/pine/curlstand-v1.png','57ac5352d264dc891f7c8f9680896ce6b36a7974d5e61e2497e498a0551320b2',2172,724,'dumbbell standing biceps curl','0416','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8cedc64d-560d-4a6d-a47f-fba04ebb767a

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Kurzhantelcurl im Stand
Summary: Die Ellenbogen mit ruhigen Oberarmen beugen
Purpose: Die Ellenbogen mit ruhigen Oberarmen beugen
Setup: Aufrecht stehen und zwei leichte Kurzhanteln seitlich mit nach vorn gerichteten Handflächen halten.
Starting position: Aufrecht stehen und zwei leichte Kurzhanteln seitlich mit nach vorn gerichteten Handflächen halten.
Ordered execution: 1. Aufrecht stehen und zwei leichte Kurzhanteln seitlich mit nach vorn gerichteten Handflächen halten.
2. Beide Ellenbogen gleichzeitig beugen und die Hanteln zu den Schultern führen.
3. Die Unterarme langsam bis neben die Hüften senken.
Finish and reset: Die Unterarme langsam bis neben die Hüften senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke gerade halten; Nur mit sicherem Griff und ohne Schwung aus dem Rücken üben
Quality criteria: Die Handgelenke gerade halten. Nur mit sicherem Griff und ohne Schwung aus dem Rücken üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke gerade halten. Die Bewegung ohne Hanteln üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit sicherem Griff und ohne Schwung aus dem Rücken üben.
Prerequisites: Stoppsignal verstehen. Nur mit sicherem Griff und ohne Schwung aus dem Rücken üben.
Fallback: Die Bewegung ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing two-dumbbell palms-up curl
Summary: Bend both elbows with steady upper arms
Purpose: Bend both elbows with steady upper arms
Setup: Stand tall with two light dumbbells at the sides and palms facing forward.
Starting position: Stand tall with two light dumbbells at the sides and palms facing forward.
Ordered execution: 1. Stand tall with two light dumbbells at the sides and palms facing forward.
2. Bend both elbows together and bring the weights towards the shoulders.
3. Lower the forearms slowly until hands are beside the hips.
Finish and reset: Lower the forearms slowly until hands are beside the hips.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Require a secure grip and avoid swinging the back
Quality criteria: Keep wrists straight. Require a secure grip and avoid swinging the back.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Practise without weights.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a secure grip and avoid swinging the back.
Prerequisites: Understand the stop signal. Require a secure grip and avoid swinging the back.
Fallback: Practise without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One light dumbbell in each hand. Both forearms curl up together palms up then lower. Torso remains tall.'),
  ('named/pine/eight-v2.png','08e65948cc09fe835982074cec1d4fee7b87f96c4225035f1b8d3e3a163c275d',2172,724,'kettlebell figure 8','0532','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 16975a79-f84f-4950-959a-c62f61d31345

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes, secondary: Hüfte / Hips, secondary: Seitlicher Core / Obliques

Movement patterns: Hüftbeuge / Hinge, Rotieren / Rotate

German exercise reference
Name: Achterübergabe mit weichem Ball im breiten Stand
Summary: Den Handwechsel zwischen den Beinen koordinieren
Purpose: Den Handwechsel zwischen den Beinen koordinieren
Setup: Mit einem kleinen Schaumstoffball in der rechten Hand breit stehen und die Hüfte mit gebeugten Knien etwas nach hinten führen.
Starting position: Mit einem kleinen Schaumstoffball in der rechten Hand breit stehen und die Hüfte mit gebeugten Knien etwas nach hinten führen.
Ordered execution: 1. Mit einem kleinen Schaumstoffball in der rechten Hand breit stehen und die Hüfte mit gebeugten Knien etwas nach hinten führen.
2. Den Ball zwischen den Beinen an die linke Hand geben und außen um den linken Oberschenkel nach vorn führen.
3. Durch die Mitte nach rechts übergeben und den Kreis um das rechte Bein schließen.
Finish and reset: Durch die Mitte nach rechts übergeben und den Kreis um das rechte Bein schließen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken lang halten; Nur einen weichen Ball verwenden und bei Verlust erst aufrichten und neu beginnen
Quality criteria: Den Rücken lang halten. Nur einen weichen Ball verwenden und bei Verlust erst aufrichten und neu beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken lang halten. Den Ball nur um ein Bein führen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einen weichen Ball verwenden und bei Verlust erst aufrichten und neu beginnen.
Prerequisites: Stoppsignal verstehen. Nur einen weichen Ball verwenden und bei Verlust erst aufrichten und neu beginnen.
Fallback: Den Ball nur um ein Bein führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Soft ball figure eight in wide stance
Summary: Coordinate hand changes between the legs
Purpose: Coordinate hand changes between the legs
Setup: Stand wide holding a small foam ball in the right hand and ease the hips back with knees bent.
Starting position: Stand wide holding a small foam ball in the right hand and ease the hips back with knees bent.
Ordered execution: 1. Stand wide holding a small foam ball in the right hand and ease the hips back with knees bent.
2. Pass the ball between the legs to the left hand and bring it around the outside of the left thigh to the front.
3. Pass through the middle to the right hand and complete the loop around the right leg.
Finish and reset: Pass through the middle to the right hand and complete the loop around the right leg.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the spine long; Use a soft ball only and stand up to reset if it slips
Quality criteria: Keep the spine long. Use a soft ball only and stand up to reset if it slips.
Common mistakes and corrections: Control is lost. → Keep the spine long. Circle one leg only.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a soft ball only and stand up to reset if it slips.
Prerequisites: Understand the stop signal. Use a soft ball only and stand up to reset if it slips.
Fallback: Circle one leg only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view. ONE small soft ball passes through legs making a figure eight. Show a short curved arrow at each handover. Hands always TOUCH the ball, one hand to the other without tossing. Show a clear hand-to-hand transfer behind left knee then around the leg and back into right hand.'),
  ('named/pine/legpass-v1.png','f433c8af4609e018341a852a5b40e263be890ff127dd604f12f82275c044f1ce',2172,724,'kettlebell lunge pass through','0536','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6d646289-a615-4386-b608-fd6d169d55b6

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Ballübergabe unter dem Oberschenkel im Ausfallschritt
Summary: Den Stand bei einer tiefen Übergabe halten
Purpose: Den Stand bei einer tiefen Übergabe halten
Setup: Einen kleinen Schaumstoffball rechts halten und den rechten Fuß in einen kurzen Ausfallschritt setzen.
Starting position: Einen kleinen Schaumstoffball rechts halten und den rechten Fuß in einen kurzen Ausfallschritt setzen.
Ordered execution: 1. Einen kleinen Schaumstoffball rechts halten und den rechten Fuß in einen kurzen Ausfallschritt setzen.
2. Beide Knie etwas beugen und den Ball unter dem rechten Oberschenkel von rechts nach links übergeben.
3. Den Ball vor den Bauch holen, aufstehen und die Seite wechseln.
Finish and reset: Den Ball vor den Bauch holen, aufstehen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den vorderen Fuß flach halten; Nur mit sicherem Ausfallschritt und weichem Ball üben, bei zu wenig Platz vor dem Knie übergeben
Quality criteria: Den vorderen Fuß flach halten. Nur mit sicherem Ausfallschritt und weichem Ball üben, bei zu wenig Platz vor dem Knie übergeben.
Common mistakes and corrections: Kontrolle geht verloren. → Den vorderen Fuß flach halten. Vor dem Oberschenkel übergeben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit sicherem Ausfallschritt und weichem Ball üben, bei zu wenig Platz vor dem Knie übergeben.
Prerequisites: Stoppsignal verstehen. Nur mit sicherem Ausfallschritt und weichem Ball üben, bei zu wenig Platz vor dem Knie übergeben.
Fallback: Vor dem Oberschenkel übergeben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Foam ball pass under the thigh in a lunge
Summary: Steady the stance during a low handover
Purpose: Steady the stance during a low handover
Setup: Hold a small foam ball on the right and step the right foot into a short lunge.
Starting position: Hold a small foam ball on the right and step the right foot into a short lunge.
Ordered execution: 1. Hold a small foam ball on the right and step the right foot into a short lunge.
2. Bend both knees slightly and pass the ball under the right thigh from right to left.
3. Bring the ball in front of the waist, stand up and switch sides.
Finish and reset: Bring the ball in front of the waist, stand up and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the front foot flat; Require a steady lunge and a soft ball and pass in front of the knee if clearance is limited
Quality criteria: Keep the front foot flat. Require a steady lunge and a soft ball and pass in front of the knee if clearance is limited.
Common mistakes and corrections: Control is lost. → Keep the front foot flat. Pass in front of the thigh.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady lunge and a soft ball and pass in front of the knee if clearance is limited.
Prerequisites: Understand the stop signal. Require a steady lunge and a soft ball and pass in front of the knee if clearance is limited.
Fallback: Pass in front of the thigh
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One small ball. Show handover UNDER front thigh in shallow lunge, then standing. Feet on ground.'),
  ('named/pine/onebox-v1.png','2b238874731cec9e80a159f57486cfbc022f9ec56cc778e2d01ff69bebcdb452',2172,724,'kettlebell pistol squat','0544','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 242665c5-448f-45c8-953c-b53c776866db

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Kniebeuge / Squat

German exercise reference
Name: Einbeinige Kniebeuge zur hohen Box mit Kugelhantel
Summary: Das Absenken auf einem Bein unter kleiner Last bremsen
Purpose: Das Absenken auf einem Bein unter kleiner Last bremsen
Setup: Vor einer kippsicheren hohen Box eine leichte Kugelhantel mit beiden Händen vor der Brust halten und das Gewicht auf den rechten Fuß verlagern.
Starting position: Vor einer kippsicheren hohen Box eine leichte Kugelhantel mit beiden Händen vor der Brust halten und das Gewicht auf den rechten Fuß verlagern.
Ordered execution: 1. Vor einer kippsicheren hohen Box eine leichte Kugelhantel mit beiden Händen vor der Brust halten und das Gewicht auf den rechten Fuß verlagern.
2. Den linken Fuß leicht nach vorn lösen und das rechte Knie beugen, bis das Gesäß die Box kurz berührt.
3. Über den rechten Fuß aufstehen und vor dem Seitenwechsel beide Füße sicher aufstellen.
Finish and reset: Über den rechten Fuß aufstehen und vor dem Seitenwechsel beide Füße sicher aufstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Standknie folgt den Zehen; Nur unter direkter Aufsicht nach sicherer einbeiniger Boxkniebeuge ohne Last und mit freier Ablagefläche üben
Quality criteria: Das Standknie folgt den Zehen. Nur unter direkter Aufsicht nach sicherer einbeiniger Boxkniebeuge ohne Last und mit freier Ablagefläche üben.
Common mistakes and corrections: Kontrolle geht verloren. → Das Standknie folgt den Zehen. Die Kugelhantel weglassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherer einbeiniger Boxkniebeuge ohne Last und mit freier Ablagefläche üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherer einbeiniger Boxkniebeuge ohne Last und mit freier Ablagefläche üben.
Fallback: Die Kugelhantel weglassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-leg squat to a high box with a kettlebell
Summary: Brake the single-leg descent under light load
Purpose: Brake the single-leg descent under light load
Setup: Stand in front of a stable high box holding a light kettlebell in both hands at chest level and shift weight onto the right foot.
Starting position: Stand in front of a stable high box holding a light kettlebell in both hands at chest level and shift weight onto the right foot.
Ordered execution: 1. Stand in front of a stable high box holding a light kettlebell in both hands at chest level and shift weight onto the right foot.
2. Float the left foot slightly forward and bend the right knee until the hips briefly touch the box.
3. Stand through the right foot and steady both feet before changing sides.
Finish and reset: Stand through the right foot and steady both feet before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track the supporting knee towards the toes; Require direct supervision, a steady unloaded single-leg box squat and a clear set-down area
Quality criteria: Track the supporting knee towards the toes. Require direct supervision, a steady unloaded single-leg box squat and a clear set-down area.
Common mistakes and corrections: Control is lost. → Track the supporting knee towards the toes. Leave out the kettlebell.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady unloaded single-leg box squat and a clear set-down area.
Prerequisites: Understand the stop signal. Require direct supervision, a steady unloaded single-leg box squat and a clear set-down area.
Fallback: Leave out the kettlebell
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. High stable box BEHIND hips. One kettlebell held at chest with both hands. Centre shows single leg squat touching box, other foot forward off ground.'),
  ('named/pine/riseelbow-v1.png','3d023bccd21f149c461002c899c808431d1aae523204ba40a1dcbb0f78a70c69',2172,724,'kettlebell turkish get up (squat style)','0551','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4750710e-b7b6-436e-aeba-6c135a12e078

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Hüfte / Hips, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Aufstehen vorbereiten mit Ball bis zum Unterarmstütz
Summary: Die erste Phase des Turkish Get-up kontrollieren
Purpose: Die erste Phase des Turkish Get-up kontrollieren
Setup: Auf der Matte in Rückenlage den rechten Fuß aufstellen, einen kleinen Schaumstoffball rechts über der Schulter halten und den linken Arm seitlich ablegen.
Starting position: Auf der Matte in Rückenlage den rechten Fuß aufstellen, einen kleinen Schaumstoffball rechts über der Schulter halten und den linken Arm seitlich ablegen.
Ordered execution: 1. Auf der Matte in Rückenlage den rechten Fuß aufstellen, einen kleinen Schaumstoffball rechts über der Schulter halten und den linken Arm seitlich ablegen.
2. Über den rechten Fuß und den linken Unterarm schräg aufrollen und den Ball über der rechten Schulter halten.
3. Langsam über den linken Unterarm zurücklegen und erst in Rückenlage wechseln.
Finish and reset: Langsam über den linken Unterarm zurücklegen und erst in Rückenlage wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die rechte Hand bleibt über der Schulter; Nur unter direkter Aufsicht nach sicherem Aufrollen ohne Gerät und mit einem weichen Ball üben
Quality criteria: Die rechte Hand bleibt über der Schulter. Nur unter direkter Aufsicht nach sicherem Aufrollen ohne Gerät und mit einem weichen Ball üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die rechte Hand bleibt über der Schulter. Mit leerer Hand aufrollen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Aufrollen ohne Gerät und mit einem weichen Ball üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Aufrollen ohne Gerät und mit einem weichen Ball üben.
Fallback: Mit leerer Hand aufrollen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Turkish get-up preparation to forearm with a foam ball
Summary: Control the first phase of a Turkish get-up
Purpose: Control the first phase of a Turkish get-up
Setup: Lie face up on a mat with the right foot planted, a small foam ball in the right hand above the shoulder and the left arm out to the side.
Starting position: Lie face up on a mat with the right foot planted, a small foam ball in the right hand above the shoulder and the left arm out to the side.
Ordered execution: 1. Lie face up on a mat with the right foot planted, a small foam ball in the right hand above the shoulder and the left arm out to the side.
2. Press through the right foot and roll diagonally onto the left forearm keeping the ball above the right shoulder.
3. Return slowly via the left forearm and change sides only once lying down.
Finish and reset: Return slowly via the left forearm and change sides only once lying down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the right hand stacked over the shoulder; Require direct supervision, a controlled empty-hand roll-up and a soft ball only
Quality criteria: Keep the right hand stacked over the shoulder. Require direct supervision, a controlled empty-hand roll-up and a soft ball only.
Common mistakes and corrections: Control is lost. → Keep the right hand stacked over the shoulder. Roll up empty-handed.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a controlled empty-hand roll-up and a soft ball only.
Prerequisites: Understand the stop signal. Require direct supervision, a controlled empty-hand roll-up and a soft ball only.
Fallback: Roll up empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Lying on mat. Right hand vertical holding small foam ball above shoulder. Roll up to LEFT forearm only then lie back. No weights.'),
  ('named/pine/windlow-v1.png','d84266933675954f7ac6761c7692f1d0e9c230f53509ed7d91ea6776dfe79bb2',2172,724,'kettlebell windmill','0554','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b55ca959-0fef-4020-b41c-2bb12963bfa1

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings, secondary: Hüfte / Hips

Movement patterns: Hüftbeuge / Hinge, Rotieren / Rotate

German exercise reference
Name: Tiefe Handposition bei der Windmühle mit Kugelhantel
Summary: Die Hüfte seitlich zurückführen und den Rumpf stabilisieren
Purpose: Die Hüfte seitlich zurückführen und den Rumpf stabilisieren
Setup: Im breiten Stand die Fußspitzen leicht nach links richten, eine leichte Kugelhantel links neben dem Oberschenkel halten und die rechte Hand an die Hüfte legen.
Starting position: Im breiten Stand die Fußspitzen leicht nach links richten, eine leichte Kugelhantel links neben dem Oberschenkel halten und die rechte Hand an die Hüfte legen.
Ordered execution: 1. Im breiten Stand die Fußspitzen leicht nach links richten, eine leichte Kugelhantel links neben dem Oberschenkel halten und die rechte Hand an die Hüfte legen.
2. Die Hüfte nach rechts hinten schieben und die Hantel mit langem Rücken am linken Bein bis knapp über das Knie führen.
3. Die Hüfte strecken, aufrichten und nach sicherem Abstellen die Seite wechseln.
Finish and reset: Die Hüfte strecken, aufrichten und nach sicherem Abstellen die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Füße bleiben fest am Boden; Nur nach sicherer Hüftbeuge ohne Gewicht üben und bei Rundung des Rückens stoppen
Quality criteria: Beide Füße bleiben fest am Boden. Nur nach sicherer Hüftbeuge ohne Gewicht üben und bei Rundung des Rückens stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Füße bleiben fest am Boden. Die Bewegung ohne Last üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherer Hüftbeuge ohne Gewicht üben und bei Rundung des Rückens stoppen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherer Hüftbeuge ohne Gewicht üben und bei Rundung des Rückens stoppen.
Fallback: Die Bewegung ohne Last üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Low-hand kettlebell windmill
Summary: Guide the hips back and sideways with a steady trunk
Purpose: Guide the hips back and sideways with a steady trunk
Setup: Stand wide with toes angled slightly left, a light kettlebell beside the left thigh and right hand on hip.
Starting position: Stand wide with toes angled slightly left, a light kettlebell beside the left thigh and right hand on hip.
Ordered execution: 1. Stand wide with toes angled slightly left, a light kettlebell beside the left thigh and right hand on hip.
2. Shift the hips back to the right and guide the weight down the left leg to just above the knee with a long back.
3. Extend the hips, stand upright and set the weight down securely before switching.
Finish and reset: Extend the hips, stand upright and set the weight down securely before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both feet firmly down; Master an unloaded hinge first and stop if the back rounds
Quality criteria: Keep both feet firmly down. Master an unloaded hinge first and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep both feet firmly down. Practise without a load.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master an unloaded hinge first and stop if the back rounds.
Prerequisites: Understand the stop signal. Master an unloaded hinge first and stop if the back rounds.
Fallback: Practise without a load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Low windmill. Kettlebell in left hand stays beside thigh descending only to just above knee, free hand on hip. NO overhead weight.'),
  ('named/pine/windarms-v1.png','7b0e2b5cd3a6c9f71e01f9d9ac330d0970cae0ec670318efa5d6548835cd07a3',2172,724,'kettlebell double windmill','0530','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 46773945-f8dd-4cd6-8bc1-eda6d1739a03

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Hüfte / Hips, secondary: Schultern / Shoulders

Movement patterns: Hüftbeuge / Hinge, Rotieren / Rotate

German exercise reference
Name: Windmühle mit gegenläufigen Armen und Schaumstoffball
Summary: Die beiden Armwege bei einer seitlichen Hüftbeuge trennen
Purpose: Die beiden Armwege bei einer seitlichen Hüftbeuge trennen
Setup: Im breiten Stand mit leicht nach links gedrehten Füßen einen kleinen Schaumstoffball rechts über der Schulter halten.
Starting position: Im breiten Stand mit leicht nach links gedrehten Füßen einen kleinen Schaumstoffball rechts über der Schulter halten.
Ordered execution: 1. Im breiten Stand mit leicht nach links gedrehten Füßen einen kleinen Schaumstoffball rechts über der Schulter halten.
2. Die Hüfte nach rechts hinten führen und die linke Hand am linken Oberschenkel abwärts schieben, der Ball bleibt senkrecht über der Schulter.
3. Die Hüfte strecken, den Ball an die Brust holen und die Seite wechseln.
Finish and reset: Die Hüfte strecken, den Ball an die Brust holen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den oberen Arm ruhig halten; Nur unter direkter Aufsicht nach sicherer tiefer Handposition und bei frei beweglicher Schulter üben
Quality criteria: Den oberen Arm ruhig halten. Nur unter direkter Aufsicht nach sicherer tiefer Handposition und bei frei beweglicher Schulter üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den oberen Arm ruhig halten. Mit leeren Händen üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherer tiefer Handposition und bei frei beweglicher Schulter üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherer tiefer Handposition und bei frei beweglicher Schulter üben.
Fallback: Mit leeren Händen üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Opposing-arm windmill with a foam ball
Summary: Separate the two arm paths during a lateral hinge
Purpose: Separate the two arm paths during a lateral hinge
Setup: Stand wide with feet slightly angled left holding a small foam ball above the right shoulder.
Starting position: Stand wide with feet slightly angled left holding a small foam ball above the right shoulder.
Ordered execution: 1. Stand wide with feet slightly angled left holding a small foam ball above the right shoulder.
2. Guide hips back to the right and slide the left hand down the left thigh keeping the ball vertically above the shoulder.
3. Extend the hips, bring the ball to the chest and switch sides.
Finish and reset: Extend the hips, bring the ball to the chest and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the top arm steady; Require direct supervision, a steady low-hand windmill and comfortable shoulder mobility
Quality criteria: Keep the top arm steady. Require direct supervision, a steady low-hand windmill and comfortable shoulder mobility.
Common mistakes and corrections: Control is lost. → Keep the top arm steady. Practise empty-handed.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady low-hand windmill and comfortable shoulder mobility.
Prerequisites: Understand the stop signal. Require direct supervision, a steady low-hand windmill and comfortable shoulder mobility.
Fallback: Practise empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. ONE small foam ball stays held overhead in vertical right arm, left hand glides down left thigh, then stand upright. No weights.'),
  ('named/pine/windhigh-v1.png','cb6d2e2eb9155489db2cf13da39a31ed3ae3cb66e13e46397b777ba1a9e1ff31',2172,724,'kettlebell advanced windmill','0517','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9c2c1431-026a-4924-bf91-5d9e1cb887a4

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings, secondary: Schultern / Shoulders

Movement patterns: Hüftbeuge / Hinge, Rotieren / Rotate

German exercise reference
Name: Kurze Windmühle mit Kugelhantel über der Schulter
Summary: Eine leichte Überkopflast bei seitlicher Hüftbeuge stabilisieren
Purpose: Eine leichte Überkopflast bei seitlicher Hüftbeuge stabilisieren
Setup: Im breiten Stand die Füße leicht nach links ausrichten und eine leichte Kugelhantel rechts mit langem Arm über der Schulter stabilisieren.
Starting position: Im breiten Stand die Füße leicht nach links ausrichten und eine leichte Kugelhantel rechts mit langem Arm über der Schulter stabilisieren.
Ordered execution: 1. Im breiten Stand die Füße leicht nach links ausrichten und eine leichte Kugelhantel rechts mit langem Arm über der Schulter stabilisieren.
2. Die Hüfte etwas nach rechts hinten führen und die linke Hand am Oberschenkel abwärts gleiten lassen, bis kurz vor das Knie.
3. Langsam aufrichten und die Hantel über die Schulter kontrolliert absetzen, dann wechseln.
Finish and reset: Langsam aufrichten und die Hantel über die Schulter kontrolliert absetzen, dann wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Handgelenk bleibt über der Schulter; Nur unter direkter Aufsicht nach sicherem Überkopfhalten und unbelasteter Windmühle mit freier Schutzzone üben
Quality criteria: Das Handgelenk bleibt über der Schulter. Nur unter direkter Aufsicht nach sicherem Überkopfhalten und unbelasteter Windmühle mit freier Schutzzone üben.
Common mistakes and corrections: Kontrolle geht verloren. → Das Handgelenk bleibt über der Schulter. Die Bewegung ohne Hantel ausführen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Überkopfhalten und unbelasteter Windmühle mit freier Schutzzone üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Überkopfhalten und unbelasteter Windmühle mit freier Schutzzone üben.
Fallback: Die Bewegung ohne Hantel ausführen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short-range overhead kettlebell windmill
Summary: Steady a light overhead load during a lateral hip hinge
Purpose: Steady a light overhead load during a lateral hip hinge
Setup: Stand wide with feet slightly angled left and stabilise a light kettlebell above the right shoulder with a long arm.
Starting position: Stand wide with feet slightly angled left and stabilise a light kettlebell above the right shoulder with a long arm.
Ordered execution: 1. Stand wide with feet slightly angled left and stabilise a light kettlebell above the right shoulder with a long arm.
2. Guide the hips slightly back to the right and slide the left hand down the thigh stopping above the knee.
3. Rise slowly and lower the bell under control via the shoulder before changing sides.
Finish and reset: Rise slowly and lower the bell under control via the shoulder before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrist over the shoulder; Require direct supervision, a steady overhead hold, an unloaded windmill and clear space all around
Quality criteria: Keep the wrist over the shoulder. Require direct supervision, a steady overhead hold, an unloaded windmill and clear space all around.
Common mistakes and corrections: Control is lost. → Keep the wrist over the shoulder. Practise without the bell.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady overhead hold, an unloaded windmill and clear space all around.
Prerequisites: Understand the stop signal. Require direct supervision, a steady overhead hold, an unloaded windmill and clear space all around.
Fallback: Practise without the bell
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. ONE small kettlebell in right hand vertical above right shoulder. Hips travel to right and torso inclines slightly left as left hand stops above knee. No overhead tilt.'),
  ('named/pine/bentprep-v1.png','f4340fd39e0e855db1133a605be910a07f658ce6e9e9cb19515a96389c0c99f7',1920,819,'kettlebell bent press','0524','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 65a84236-4763-400f-a6c2-8ddb65e7269b

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Leichter Schaumstoffball / Light foam ball (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Hüfte / Hips, secondary: Seitlicher Core / Obliques, secondary: Trizeps / Triceps

Movement patterns: Hüftbeuge / Hinge, Drücken / Push

German exercise reference
Name: Seitliches Untertauchen mit Schaumstoffball
Summary: Die Schulter beim seitlichen Untertauchen führen
Purpose: Die Schulter beim seitlichen Untertauchen führen
Setup: Im breiten Stand einen kleinen Schaumstoffball rechts auf Schulterhöhe halten und den Ellenbogen an die Flanke nehmen.
Starting position: Im breiten Stand einen kleinen Schaumstoffball rechts auf Schulterhöhe halten und den Ellenbogen an die Flanke nehmen.
Ordered execution: 1. Im breiten Stand einen kleinen Schaumstoffball rechts auf Schulterhöhe halten und den Ellenbogen an die Flanke nehmen.
2. Die Hüfte wenig nach rechts hinten führen und den Oberkörper leicht nach links neigen, während sich der rechte Arm unter dem Ball streckt.
3. Mit gestrecktem Arm wieder aufrichten, den Ball zur Schulter senken und wechseln.
Finish and reset: Mit gestrecktem Arm wieder aufrichten, den Ball zur Schulter senken und wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hand bleibt über dem Ellenbogen; Nur mit weichem Ball unter direkter Aufsicht nach sicherer Windmühle ohne Last üben
Quality criteria: Die Hand bleibt über dem Ellenbogen. Nur mit weichem Ball unter direkter Aufsicht nach sicherer Windmühle ohne Last üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hand bleibt über dem Ellenbogen. Das Untertauchen ohne Ball andeuten.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit weichem Ball unter direkter Aufsicht nach sicherer Windmühle ohne Last üben.
Prerequisites: Stoppsignal verstehen. Nur mit weichem Ball unter direkter Aufsicht nach sicherer Windmühle ohne Last üben.
Fallback: Das Untertauchen ohne Ball andeuten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent press rehearsal with a foam ball
Summary: Guide the shoulder as the body moves sideways under the hand
Purpose: Guide the shoulder as the body moves sideways under the hand
Setup: Stand wide with a small foam ball at right shoulder level and elbow close to the side.
Starting position: Stand wide with a small foam ball at right shoulder level and elbow close to the side.
Ordered execution: 1. Stand wide with a small foam ball at right shoulder level and elbow close to the side.
2. Send hips slightly back to the right and incline the torso a little left as the right arm straightens under the ball.
3. Stand tall with the arm long, lower the ball to shoulder level and switch.
Finish and reset: Stand tall with the arm long, lower the ball to shoulder level and switch.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the hand above the elbow; Use a soft ball only under direct supervision after a steady unloaded windmill
Quality criteria: Keep the hand above the elbow. Use a soft ball only under direct supervision after a steady unloaded windmill.
Common mistakes and corrections: Control is lost. → Keep the hand above the elbow. Rehearse a smaller dip empty-handed.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a soft ball only under direct supervision after a steady unloaded windmill.
Prerequisites: Understand the stop signal. Use a soft ball only under direct supervision after a steady unloaded windmill.
Fallback: Rehearse a smaller dip empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Soft ball at right shoulder, body tilts a little left underneath while right arm extends vertically. Return tall. No weights.'),
  ('named/pine/plankrow-v1.png','bcfe9e05b3715cde353ca833cdf525404ff2f4a354ae492ced799fa4b427dd66',2172,724,'kettlebell alternating renegade row','0521','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b0999b41-708c-4ca0-a071-92d5858667da

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Latissimus / Lats, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Rudern im Kniestütz mit einer Kugelhantel
Summary: Das Becken gegen die einseitige Zuglast stabilisieren
Purpose: Das Becken gegen die einseitige Zuglast stabilisieren
Setup: Auf der Matte im Kniestütz mit breiten Knien die linke Hand aufsetzen und rechts eine leichte Kugelhantel neben der Schulter am Boden fassen.
Starting position: Auf der Matte im Kniestütz mit breiten Knien die linke Hand aufsetzen und rechts eine leichte Kugelhantel neben der Schulter am Boden fassen.
Ordered execution: 1. Auf der Matte im Kniestütz mit breiten Knien die linke Hand aufsetzen und rechts eine leichte Kugelhantel neben der Schulter am Boden fassen.
2. Die Hantel nah am Körper zu den rechten Rippen ziehen und die Hüften parallel zum Boden halten.
3. Die Hantel ruhig abstellen und die Hände erst nach sicherem Absetzen für die Gegenseite umsetzen.
Finish and reset: Die Hantel ruhig abstellen und die Hände erst nach sicherem Absetzen für die Gegenseite umsetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stützhand liegt flach auf der Matte; Nur unter direkter Aufsicht nach sicherem Dreipunktstütz üben und nie auf dem Griff abstützen
Quality criteria: Die Stützhand liegt flach auf der Matte. Nur unter direkter Aufsicht nach sicherem Dreipunktstütz üben und nie auf dem Griff abstützen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stützhand liegt flach auf der Matte. Den Ellenbogen ohne Hantel zurückziehen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Dreipunktstütz üben und nie auf dem Griff abstützen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Dreipunktstütz üben und nie auf dem Griff abstützen.
Fallback: Den Ellenbogen ohne Hantel zurückziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Kneeling plank row with one kettlebell
Summary: Resist hip rotation under a one-sided pull
Purpose: Resist hip rotation under a one-sided pull
Setup: Take a wide-knee plank on a mat, plant the left hand and grip a light kettlebell on the ground by the right shoulder.
Starting position: Take a wide-knee plank on a mat, plant the left hand and grip a light kettlebell on the ground by the right shoulder.
Ordered execution: 1. Take a wide-knee plank on a mat, plant the left hand and grip a light kettlebell on the ground by the right shoulder.
2. Draw the bell close to the right ribs keeping hips parallel to the ground.
3. Set it down gently and reposition hands for the other side only once the weight is stable.
Finish and reset: Set it down gently and reposition hands for the other side only once the weight is stable.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Plant the supporting palm flat on the mat; Require direct supervision and a steady three-point support and never lean on the handle
Quality criteria: Plant the supporting palm flat on the mat. Require direct supervision and a steady three-point support and never lean on the handle.
Common mistakes and corrections: Control is lost. → Plant the supporting palm flat on the mat. Draw the elbow back with no weight.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady three-point support and never lean on the handle.
Prerequisites: Understand the stop signal. Require direct supervision and a steady three-point support and never lean on the handle.
Fallback: Draw the elbow back with no weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both knees and left palm on mat. ONE kettlebell on floor by right hand, right arm rows it to ribs. No hand supports body weight on handle.'),
  ('named/pine/rowright-v1.png','882a31128486f80597734f6ba1effd1f6c6548f3356e9b95de1ff39d4dcd1117',2172,724,'kettlebell one arm row','0541','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 147f77e4-fbc7-4639-a729-f3e0930e464d

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmiges Rudern mit Kugelhantel im versetzten Stand
Summary: Die Schulter kontrolliert nach hinten führen
Purpose: Die Schulter kontrolliert nach hinten führen
Setup: Mit linkem Fuß vorn aus der Hüfte vorbeugen, links am Oberschenkel abstützen und eine leichte Kugelhantel rechts unter der Schulter halten.
Starting position: Mit linkem Fuß vorn aus der Hüfte vorbeugen, links am Oberschenkel abstützen und eine leichte Kugelhantel rechts unter der Schulter halten.
Ordered execution: 1. Mit linkem Fuß vorn aus der Hüfte vorbeugen, links am Oberschenkel abstützen und eine leichte Kugelhantel rechts unter der Schulter halten.
2. Den rechten Ellenbogen nah am Rumpf nach hinten ziehen und die Hantel zu den unteren Rippen führen.
3. Langsam senken und die Hantel mit gebeugten Knien abstellen, dann wechseln.
Finish and reset: Langsam senken und die Hantel mit gebeugten Knien abstellen, dann wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Schultern zeigen zum Boden; Nur bei stabiler Hüftbeuge und festem Griff üben, bei Rumpfdrehung stoppen
Quality criteria: Beide Schultern zeigen zum Boden. Nur bei stabiler Hüftbeuge und festem Griff üben, bei Rumpfdrehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Schultern zeigen zum Boden. Ohne Hantel rudern.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei stabiler Hüftbeuge und festem Griff üben, bei Rumpfdrehung stoppen.
Prerequisites: Stoppsignal verstehen. Nur bei stabiler Hüftbeuge und festem Griff üben, bei Rumpfdrehung stoppen.
Fallback: Ohne Hantel rudern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Staggered single-arm kettlebell row
Summary: Guide the shoulder back under control
Purpose: Guide the shoulder back under control
Setup: With left foot forward hinge at the hips, brace the left hand on the thigh and hold a light kettlebell below the right shoulder.
Starting position: With left foot forward hinge at the hips, brace the left hand on the thigh and hold a light kettlebell below the right shoulder.
Ordered execution: 1. With left foot forward hinge at the hips, brace the left hand on the thigh and hold a light kettlebell below the right shoulder.
2. Draw the right elbow back close to the torso and lift the bell to the lower ribs.
3. Lower slowly and set the weight down with knees bent before changing sides.
Finish and reset: Lower slowly and set the weight down with knees bent before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both shoulders square to the ground; Require a steady hinge and secure grip and stop if the trunk turns
Quality criteria: Keep both shoulders square to the ground. Require a steady hinge and secure grip and stop if the trunk turns.
Common mistakes and corrections: Control is lost. → Keep both shoulders square to the ground. Row without the weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady hinge and secure grip and stop if the trunk turns.
Prerequisites: Understand the stop signal. Require a steady hinge and secure grip and stop if the trunk turns.
Fallback: Row without the weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hinge with split stance, left palm braced on thigh. One kettlebell in right hand rows towards lower ribs and returns.'),
  ('named/pine/rowalt-v1.png','fae17950929007e2f995a3465538dfc1bcfcf368535d2085c8368fb0cb7cebc8',2172,724,'kettlebell alternating row','0522','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0dceea49-e53e-41e8-9261-2276a5dcc1e8

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 2)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats, secondary: Seitlicher Core / Obliques

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Vorgebeugtes Rudern mit zwei Kugelhanteln im Wechsel
Summary: Die Rumpfdrehung beim wechselnden Rudern verhindern
Purpose: Die Rumpfdrehung beim wechselnden Rudern verhindern
Setup: Mit je einer leichten Kugelhantel in beiden Händen aus der Hüfte vorbeugen, die Arme hängen unter den Schultern.
Starting position: Mit je einer leichten Kugelhantel in beiden Händen aus der Hüfte vorbeugen, die Arme hängen unter den Schultern.
Ordered execution: 1. Mit je einer leichten Kugelhantel in beiden Händen aus der Hüfte vorbeugen, die Arme hängen unter den Schultern.
2. Die rechte Hantel zu den Rippen ziehen und die linke ruhig hängen lassen.
3. Rechts langsam senken, links wiederholen und beide Hanteln sicher abstellen.
Finish and reset: Rechts langsam senken, links wiederholen und beide Hanteln sicher abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt waagerecht; Nur unter direkter Aufsicht nach sicherem einarmigem Rudern und ohne Schwung üben
Quality criteria: Das Becken bleibt waagerecht. Nur unter direkter Aufsicht nach sicherem einarmigem Rudern und ohne Schwung üben.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt waagerecht. Nur eine Hantel mit Abstützen verwenden.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem einarmigem Rudern und ohne Schwung üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem einarmigem Rudern und ohne Schwung üben.
Fallback: Nur eine Hantel mit Abstützen verwenden
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating bent-over row with two kettlebells
Summary: Resist trunk rotation during alternating rows
Purpose: Resist trunk rotation during alternating rows
Setup: Hold one light kettlebell in each hand and hinge at the hips with arms hanging below the shoulders.
Starting position: Hold one light kettlebell in each hand and hinge at the hips with arms hanging below the shoulders.
Ordered execution: 1. Hold one light kettlebell in each hand and hinge at the hips with arms hanging below the shoulders.
2. Row the right bell to the ribs while the left one hangs still.
3. Lower slowly on the right, repeat on the left and set both weights down securely.
Finish and reset: Lower slowly on the right, repeat on the left and set both weights down securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis level; Require direct supervision and a steady single-arm row without swinging
Quality criteria: Keep the pelvis level. Require direct supervision and a steady single-arm row without swinging.
Common mistakes and corrections: Control is lost. → Keep the pelvis level. Use one weight and support the free hand.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a steady single-arm row without swinging.
Prerequisites: Understand the stop signal. Require direct supervision and a steady single-arm row without swinging.
Fallback: Use one weight and support the free hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hinged with one kettlebell per hand throughout. Both down, right up left down, left up right down.'),
  ('named/pine/rowpair-v1.png','9582b2598b184c502d4f1c087384a03e045b9b290f4d89a6ed4ee05566597874',2172,724,'kettlebell two arm row','1345','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1665226f-f624-49cf-9413-4efa3dc33107

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 2)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Gleichzeitiges Rudern mit zwei Kugelhanteln
Summary: Beide Schulterblätter beim Zug gemeinsam führen
Purpose: Beide Schulterblätter beim Zug gemeinsam führen
Setup: Hüftbreit stehen und mit einer leichten Kugelhantel in jeder Hand die Hüfte bei weichen Knien nach hinten schieben.
Starting position: Hüftbreit stehen und mit einer leichten Kugelhantel in jeder Hand die Hüfte bei weichen Knien nach hinten schieben.
Ordered execution: 1. Hüftbreit stehen und mit einer leichten Kugelhantel in jeder Hand die Hüfte bei weichen Knien nach hinten schieben.
2. Mit langem Rücken beide Hanteln gleichzeitig zu den unteren Rippen ziehen.
3. Beide Hanteln langsam unter die Schultern senken und mit gebeugten Knien abstellen.
Finish and reset: Beide Hanteln langsam unter die Schultern senken und mit gebeugten Knien abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur unter direkter Aufsicht und mit sicherer Hüftbeuge üben, bei Rundung des Rückens stoppen
Quality criteria: Die Handgelenke bleiben gerade. Nur unter direkter Aufsicht und mit sicherer Hüftbeuge üben, bei Rundung des Rückens stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Einarmig mit Abstützen rudern.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht und mit sicherer Hüftbeuge üben, bei Rundung des Rückens stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht und mit sicherer Hüftbeuge üben, bei Rundung des Rückens stoppen.
Fallback: Einarmig mit Abstützen rudern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Simultaneous bent-over row with two kettlebells
Summary: Guide both shoulder blades together during a pull
Purpose: Guide both shoulder blades together during a pull
Setup: Stand hip-width apart with a light kettlebell in each hand and hinge back with soft knees.
Starting position: Stand hip-width apart with a light kettlebell in each hand and hinge back with soft knees.
Ordered execution: 1. Stand hip-width apart with a light kettlebell in each hand and hinge back with soft knees.
2. Keep a long back and draw both bells to the lower ribs together.
3. Lower them slowly below the shoulders and set them down with bent knees.
Finish and reset: Lower them slowly below the shoulders and set them down with bent knees.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Require direct supervision and a stable hinge and stop if the back rounds
Quality criteria: Keep wrists straight. Require direct supervision and a stable hinge and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Row one side at a time with support.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision and a stable hinge and stop if the back rounds.
Prerequisites: Understand the stop signal. Require direct supervision and a stable hinge and stop if the back rounds.
Fallback: Row one side at a time with support
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hinged with one kettlebell in EACH hand. Both straight arms hanging down then both elbows pull behind body and lower.'),
  ('named/pine/floorone-v2.png','879e75d05bc7b8c5897deaffdb93e5bdfe7fdac99390093e64356448ae046e14',2149,732,'kettlebell one arm floor press','1298','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1266da8d-c208-40de-ab1a-ba50ffe0b64d

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiges Brustdrücken am Boden mit Kugelhantel
Summary: Die Schulter beim einseitigen Drücken stabilisieren
Purpose: Die Schulter beim einseitigen Drücken stabilisieren
Setup: In Rückenlage auf der Matte die Füße aufstellen und eine leichte Kugelhantel rechts mit beiden Händen über dem abgestützten Ellenbogen sichern.
Starting position: In Rückenlage auf der Matte die Füße aufstellen und eine leichte Kugelhantel rechts mit beiden Händen über dem abgestützten Ellenbogen sichern.
Ordered execution: 1. In Rückenlage auf der Matte die Füße aufstellen und eine leichte Kugelhantel rechts mit beiden Händen über dem abgestützten Ellenbogen sichern.
2. Den rechten Arm über der rechten Schulter strecken, die linke Hand liegt seitlich auf der Matte.
3. Den Oberarm langsam ablegen und die Hantel mit beiden Händen zur Seite bringen, dann wechseln.
Finish and reset: Den Oberarm langsam ablegen und die Hantel mit beiden Händen zur Seite bringen, dann wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Unterarm bleibt senkrecht; Nur nach sicherem Drücken ohne Last und mit sicherer Übergabe üben, die Hantel bleibt seitlich vom Gesicht
Quality criteria: Der Unterarm bleibt senkrecht. Nur nach sicherem Drücken ohne Last und mit sicherer Übergabe üben, die Hantel bleibt seitlich vom Gesicht.
Common mistakes and corrections: Kontrolle geht verloren. → Der Unterarm bleibt senkrecht. Mit leerer Hand drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Drücken ohne Last und mit sicherer Übergabe üben, die Hantel bleibt seitlich vom Gesicht.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Drücken ohne Last und mit sicherer Übergabe üben, die Hantel bleibt seitlich vom Gesicht.
Fallback: Mit leerer Hand drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm kettlebell floor press
Summary: Stabilise the shoulder during a one-sided press
Purpose: Stabilise the shoulder during a one-sided press
Setup: Lie face up on a mat with feet planted and use both hands to steady a light kettlebell above the grounded right elbow.
Starting position: Lie face up on a mat with feet planted and use both hands to steady a light kettlebell above the grounded right elbow.
Ordered execution: 1. Lie face up on a mat with feet planted and use both hands to steady a light kettlebell above the grounded right elbow.
2. Extend the right arm over the right shoulder with the left hand flat beside the torso.
3. Rest the upper arm down slowly and guide the bell to the side with both hands before switching.
Finish and reset: Rest the upper arm down slowly and guide the bell to the side with both hands before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the forearm vertical; Master unloaded pressing and safe handover first and keep the weight clear of the face
Quality criteria: Keep the forearm vertical. Master unloaded pressing and safe handover first and keep the weight clear of the face.
Common mistakes and corrections: Control is lost. → Keep the forearm vertical. Press empty-handed.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master unloaded pressing and safe handover first and keep the weight clear of the face.
Prerequisites: Understand the stop signal. Master unloaded pressing and safe handover first and keep the weight clear of the face.
Fallback: Press empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine, feet planted. ONE kettlebell in right hand only pressed above right shoulder, wrist vertical, never over face. CRITICAL the athlete rests her entire head flat on the mat, looking straight up, head touching the mat at all times. Three quarter view from feet to show right hand directly above right shoulder and nowhere near face.'),
  ('named/pine/flooralt-v1.png','bdd0f259c011123e6d6cb28d9d67cb87f1638a36f60ab97cfa87c6aaaa51dc61',2172,724,'kettlebell alternating press on floor','0519','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: dd7aaf71-155b-44f8-9f26-30d6d65b0c37

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 2), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Wechselndes Brustdrücken am Boden mit zwei Kugelhanteln
Summary: Einen Arm beim Drücken der Gegenseite stabilisieren
Purpose: Einen Arm beim Drücken der Gegenseite stabilisieren
Setup: In Rückenlage auf einer Matte mit aufgestellten Füßen nach sicherer Übergabe zwei leichte Kugelhanteln über den Schultern stabilisieren.
Starting position: In Rückenlage auf einer Matte mit aufgestellten Füßen nach sicherer Übergabe zwei leichte Kugelhanteln über den Schultern stabilisieren.
Ordered execution: 1. In Rückenlage auf einer Matte mit aufgestellten Füßen nach sicherer Übergabe zwei leichte Kugelhanteln über den Schultern stabilisieren.
2. Den rechten Oberarm bis auf die Matte senken, während die linke Hand über der Schulter bleibt.
3. Rechts wieder hochdrücken, links wiederholen und beide Hanteln gesichert abgeben.
Finish and reset: Rechts wieder hochdrücken, links wiederholen und beide Hanteln gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben über den Ellenbogen; Nur unter direkter Aufsicht nach sicherem einarmigem Bodendrücken und mit gesicherter Übergabe üben
Quality criteria: Die Handgelenke bleiben über den Ellenbogen. Nur unter direkter Aufsicht nach sicherem einarmigem Bodendrücken und mit gesicherter Übergabe üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben über den Ellenbogen. Nur eine Hantel verwenden.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem einarmigem Bodendrücken und mit gesicherter Übergabe üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem einarmigem Bodendrücken und mit gesicherter Übergabe üben.
Fallback: Nur eine Hantel verwenden
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating floor press with two kettlebells
Summary: Steady one arm while pressing with the other
Purpose: Steady one arm while pressing with the other
Setup: Lie face up on a mat with feet planted and after a safe handover stabilise two light kettlebells over the shoulders.
Starting position: Lie face up on a mat with feet planted and after a safe handover stabilise two light kettlebells over the shoulders.
Ordered execution: 1. Lie face up on a mat with feet planted and after a safe handover stabilise two light kettlebells over the shoulders.
2. Lower the right upper arm to the mat keeping the left hand over the shoulder.
3. Press up on the right, repeat on the left and return both weights with an assisted handover.
Finish and reset: Press up on the right, repeat on the left and return both weights with an assisted handover.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists over elbows; Require direct supervision, a steady single-arm floor press and an assisted handover
Quality criteria: Keep wrists over elbows. Require direct supervision, a steady single-arm floor press and an assisted handover.
Common mistakes and corrections: Control is lost. → Keep wrists over elbows. Use one bell only.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady single-arm floor press and an assisted handover.
Prerequisites: Understand the stop signal. Require direct supervision, a steady single-arm floor press and an assisted handover.
Fallback: Use one bell only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Supine throughout on mat, two kettlebells, one per hand. Both above shoulders, right elbow down, left elbow down right up.'),
  ('named/pine/pressone-v1.png','86761905b296e0c641a2ea7055a8d9bff3eb8262ffab16ae0857dd79b7aa4aae',2172,724,'kettlebell one arm military press to the side','0539','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: df3cff7f-4469-4443-a5a4-eb37f43f3dd9

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Strenges Schulterdrücken mit einer Kugelhantel
Summary: Die Schulter ohne Beineinsatz über Kopf führen
Purpose: Die Schulter ohne Beineinsatz über Kopf führen
Setup: Im stabilen Stand eine leichte Kugelhantel rechts vor der Schulter halten, der Ellenbogen zeigt schräg nach vorn.
Starting position: Im stabilen Stand eine leichte Kugelhantel rechts vor der Schulter halten, der Ellenbogen zeigt schräg nach vorn.
Ordered execution: 1. Im stabilen Stand eine leichte Kugelhantel rechts vor der Schulter halten, der Ellenbogen zeigt schräg nach vorn.
2. Die Hantel ohne Schwung nach oben drücken und die Hand über der Schulter stabilisieren.
3. Langsam zur Schulter zurückführen, sicher abstellen und die Seite wechseln.
Finish and reset: Langsam zur Schulter zurückführen, sicher abstellen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben über dem Becken; Nur unter direkter Aufsicht mit schmerzfreier Überkopfbewegung und freiem Raum über dem Kopf üben
Quality criteria: Die Rippen bleiben über dem Becken. Nur unter direkter Aufsicht mit schmerzfreier Überkopfbewegung und freiem Raum über dem Kopf üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben über dem Becken. Den Arm ohne Last heben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit schmerzfreier Überkopfbewegung und freiem Raum über dem Kopf üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit schmerzfreier Überkopfbewegung und freiem Raum über dem Kopf üben.
Fallback: Den Arm ohne Last heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single kettlebell strict overhead press
Summary: Press overhead without leg drive
Purpose: Press overhead without leg drive
Setup: Stand steady with a light kettlebell at the front of the right shoulder and elbow angled forwards.
Starting position: Stand steady with a light kettlebell at the front of the right shoulder and elbow angled forwards.
Ordered execution: 1. Stand steady with a light kettlebell at the front of the right shoulder and elbow angled forwards.
2. Press up without momentum and steady the hand above the shoulder.
3. Lower slowly to the shoulder and set down securely before switching.
Finish and reset: Lower slowly to the shoulder and set down securely before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs over the pelvis; Require direct supervision, pain-free overhead reach and clear headroom
Quality criteria: Keep ribs over the pelvis. Require direct supervision, pain-free overhead reach and clear headroom.
Common mistakes and corrections: Control is lost. → Keep ribs over the pelvis. Raise the arm without a load.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, pain-free overhead reach and clear headroom.
Prerequisites: Understand the stop signal. Require direct supervision, pain-free overhead reach and clear headroom.
Fallback: Raise the arm without a load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing tall throughout, ONE kettlebell in right hand, shoulder to overhead straight arm and back, legs still.'),
  ('named/pine/presssit-v1.png','2389f52e685fc06c3f0583aaf0400c1b77c8501936e764dbd335c8ce471e2aaa',2172,724,'kettlebell seated press','0546','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0a7f12e3-2a85-4201-bba9-a2b48a0e70f3

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kettlebell / Kettlebell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schulterdrücken im Boxsitz mit zwei Kugelhanteln
Summary: Im Sitz mit beiden Armen gleichmäßig drücken
Purpose: Im Sitz mit beiden Armen gleichmäßig drücken
Setup: Auf einer kippsicheren Box mit beiden Füßen am Boden sitzen und zwei leichte Kugelhanteln vor den Schultern halten.
Starting position: Auf einer kippsicheren Box mit beiden Füßen am Boden sitzen und zwei leichte Kugelhanteln vor den Schultern halten.
Ordered execution: 1. Auf einer kippsicheren Box mit beiden Füßen am Boden sitzen und zwei leichte Kugelhanteln vor den Schultern halten.
2. Beide Hanteln gleichzeitig nach oben drücken und über den Schultern stabilisieren.
3. Beide Hanteln kontrolliert zu den Schultern senken und gesichert abgeben.
Finish and reset: Beide Hanteln kontrolliert zu den Schultern senken und gesichert abgeben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße bleiben fest am Boden; Nur unter direkter Aufsicht nach stabilem einarmigem Drücken und mit gesicherter Übergabe und freier Höhe üben
Quality criteria: Die Füße bleiben fest am Boden. Nur unter direkter Aufsicht nach stabilem einarmigem Drücken und mit gesicherter Übergabe und freier Höhe üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße bleiben fest am Boden. Die Arme ohne Last heben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem einarmigem Drücken und mit gesicherter Übergabe und freier Höhe üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem einarmigem Drücken und mit gesicherter Übergabe und freier Höhe üben.
Fallback: Die Arme ohne Last heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated two-kettlebell press on a box
Summary: Press evenly with both arms from a steady seat
Purpose: Press evenly with both arms from a steady seat
Setup: Sit on a solid box with feet planted holding two light kettlebells in front of the shoulders.
Starting position: Sit on a solid box with feet planted holding two light kettlebells in front of the shoulders.
Ordered execution: 1. Sit on a solid box with feet planted holding two light kettlebells in front of the shoulders.
2. Press both weights up together and steady them over the shoulders.
3. Lower both bells under control to the shoulders and hand them back securely.
Finish and reset: Lower both bells under control to the shoulders and hand them back securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both feet firmly down; Require direct supervision, a steady single-arm press, safe handover and clear headroom
Quality criteria: Keep both feet firmly down. Require direct supervision, a steady single-arm press, safe handover and clear headroom.
Common mistakes and corrections: Control is lost. → Keep both feet firmly down. Lift the arms without a load.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady single-arm press, safe handover and clear headroom.
Prerequisites: Understand the stop signal. Require direct supervision, a steady single-arm press, safe handover and clear headroom.
Fallback: Lift the arms without a load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated throughout on sturdy box. TWO bells at shoulders then overhead and back at shoulders.'),
  ('named/pine/pressboth-v1.png','01bf993d1674cac95dde39fdb826c590003b16b9d7c76c03f53b26b389328f8e',1960,802,'kettlebell two arm military press','0553','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1045fc69-9d25-4e19-93b5-3f03c80704c7

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Strenges Schulterdrücken im Stand mit zwei Kugelhanteln
Summary: Beide Arme ohne Beinschwung strecken
Purpose: Beide Arme ohne Beinschwung strecken
Setup: Im schulterbreiten Stand zwei leichte Kugelhanteln eng vor den Schultern halten.
Starting position: Im schulterbreiten Stand zwei leichte Kugelhanteln eng vor den Schultern halten.
Ordered execution: 1. Im schulterbreiten Stand zwei leichte Kugelhanteln eng vor den Schultern halten.
2. Beide Arme bei ruhigen Beinen nach oben strecken und über den Schultern stabilisieren.
3. Beide Hanteln gleichzeitig zur Schulterhöhe senken und kontrolliert abstellen.
Finish and reset: Beide Hanteln gleichzeitig zur Schulterhöhe senken und kontrolliert abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Lendenwirbelsäule bleibt ruhig; Nur unter direkter Aufsicht nach sicherem einarmigem Schulterdrücken und mit freier Höhe üben
Quality criteria: Die Lendenwirbelsäule bleibt ruhig. Nur unter direkter Aufsicht nach sicherem einarmigem Schulterdrücken und mit freier Höhe üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Lendenwirbelsäule bleibt ruhig. Einarmig mit leichter Last drücken.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem einarmigem Schulterdrücken und mit freier Höhe üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem einarmigem Schulterdrücken und mit freier Höhe üben.
Fallback: Einarmig mit leichter Last drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing double kettlebell strict press
Summary: Extend both arms without leg drive
Purpose: Extend both arms without leg drive
Setup: Stand shoulder-width apart with two light kettlebells close in front of the shoulders.
Starting position: Stand shoulder-width apart with two light kettlebells close in front of the shoulders.
Ordered execution: 1. Stand shoulder-width apart with two light kettlebells close in front of the shoulders.
2. Keep the legs still and press both arms upwards until steady over the shoulders.
3. Lower both bells to shoulder height together and set them down under control.
Finish and reset: Lower both bells to shoulder height together and set them down under control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the lower back steady; Require direct supervision, a steady single-arm overhead press and clear headroom
Quality criteria: Keep the lower back steady. Require direct supervision, a steady single-arm overhead press and clear headroom.
Common mistakes and corrections: Control is lost. → Keep the lower back steady. Press one light bell at a time.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady single-arm overhead press and clear headroom.
Prerequisites: Understand the stop signal. Require direct supervision, a steady single-arm overhead press and clear headroom.
Fallback: Press one light bell at a time
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing with straight legs throughout. Two bells at shoulder level then both arms straight overhead, back to shoulders.'),
  ('named/pine/pressalt-v1.png','2db38bdf14a8aaa6d09f1830c0567937f30a82810561f82c6a6d4dfb12d70726',2172,724,'kettlebell alternating press','0520','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 061abff0-edc3-4199-abe9-ee7e409853eb

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Wechselndes Schulterdrücken mit Halt an den Schultern
Summary: Eine Schulter stabilisieren und die andere strecken
Purpose: Eine Schulter stabilisieren und die andere strecken
Setup: Im festen Stand zwei leichte Kugelhanteln vor den Schultern halten.
Starting position: Im festen Stand zwei leichte Kugelhanteln vor den Schultern halten.
Ordered execution: 1. Im festen Stand zwei leichte Kugelhanteln vor den Schultern halten.
2. Rechts über Kopf drücken, die linke Hantel bleibt an der Schulter.
3. Die rechte Hantel vollständig zur Schulter senken und erst nach einer Pause links drücken.
Finish and reset: Die rechte Hantel vollständig zur Schulter senken und erst nach einer Pause links drücken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Rumpf bleibt mittig; Nur unter direkter Aufsicht nach sicherem beidarmigem Drücken und mit freier Höhe üben
Quality criteria: Der Rumpf bleibt mittig. Nur unter direkter Aufsicht nach sicherem beidarmigem Drücken und mit freier Höhe üben.
Common mistakes and corrections: Kontrolle geht verloren. → Der Rumpf bleibt mittig. Einarmig mit nur einer Hantel üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem beidarmigem Drücken und mit freier Höhe üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem beidarmigem Drücken und mit freier Höhe üben.
Fallback: Einarmig mit nur einer Hantel üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating kettlebell press with a shoulder reset
Summary: Steady one shoulder while extending the other
Purpose: Steady one shoulder while extending the other
Setup: Stand firmly with two light kettlebells at the fronts of the shoulders.
Starting position: Stand firmly with two light kettlebells at the fronts of the shoulders.
Ordered execution: 1. Stand firmly with two light kettlebells at the fronts of the shoulders.
2. Press the right bell overhead keeping the left one at the shoulder.
3. Lower the right bell fully to the shoulder and pause before pressing left.
Finish and reset: Lower the right bell fully to the shoulder and pause before pressing left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the trunk centred; Require direct supervision, a steady two-arm press and clear headroom
Quality criteria: Keep the trunk centred. Require direct supervision, a steady two-arm press and clear headroom.
Common mistakes and corrections: Control is lost. → Keep the trunk centred. Practise with one bell only.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady two-arm press and clear headroom.
Prerequisites: Understand the stop signal. Require direct supervision, a steady two-arm press and clear headroom.
Fallback: Practise with one bell only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two bells in all panels. First both at shoulders, centre right arm overhead and left at shoulder, last both back at shoulders.'),
  ('named/pine/seesaw-v1.png','9fd2899450b69f79fdd0485cbcc572ad536ad7a852336c4ced60b62d0d7a0db1',2149,732,'kettlebell seesaw press','0547','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b1cb7d73-9acf-480a-8724-c4f30d8860cb

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Gegenläufiges Schulterdrücken mit zwei Kugelhanteln
Summary: Heben und Senken beider Arme zeitlich koppeln
Purpose: Heben und Senken beider Arme zeitlich koppeln
Setup: Im Stand nach sicherem Anheben rechts eine leichte Kugelhantel über der Schulter und links eine zweite auf Schulterhöhe halten.
Starting position: Im Stand nach sicherem Anheben rechts eine leichte Kugelhantel über der Schulter und links eine zweite auf Schulterhöhe halten.
Ordered execution: 1. Im Stand nach sicherem Anheben rechts eine leichte Kugelhantel über der Schulter und links eine zweite auf Schulterhöhe halten.
2. Die rechte Hantel langsam senken und gleichzeitig die linke Hantel nach oben drücken.
3. Mit links oben und rechts an der Schulter stabilisieren, dann beide Hanteln sicher zurückführen.
Finish and reset: Mit links oben und rechts an der Schulter stabilisieren, dann beide Hanteln sicher zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Oberkörper bleibt aufrecht; Nur unter direkter Aufsicht nach sicherem Wechsel mit Zwischenhalt und bei freier Höhe üben, bei Kippen stoppen
Quality criteria: Der Oberkörper bleibt aufrecht. Nur unter direkter Aufsicht nach sicherem Wechsel mit Zwischenhalt und bei freier Höhe üben, bei Kippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Oberkörper bleibt aufrecht. Zwischen den Seiten an beiden Schultern pausieren.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Wechsel mit Zwischenhalt und bei freier Höhe üben, bei Kippen stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Wechsel mit Zwischenhalt und bei freier Höhe üben, bei Kippen stoppen.
Fallback: Zwischen den Seiten an beiden Schultern pausieren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-kettlebell seesaw press
Summary: Coordinate the rising and lowering arms
Purpose: Coordinate the rising and lowering arms
Setup: After a controlled lift stand with one light bell overhead on the right and a second at the left shoulder.
Starting position: After a controlled lift stand with one light bell overhead on the right and a second at the left shoulder.
Ordered execution: 1. After a controlled lift stand with one light bell overhead on the right and a second at the left shoulder.
2. Lower the right bell slowly while pressing the left one up at the same time.
3. Steady with the left bell up and right at the shoulder, then return both bells securely.
Finish and reset: Steady with the left bell up and right at the shoulder, then return both bells securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stay upright; Require direct supervision, steady alternating presses with a pause and clear headroom and stop for leaning
Quality criteria: Stay upright. Require direct supervision, steady alternating presses with a pause and clear headroom and stop for leaning.
Common mistakes and corrections: Control is lost. → Stay upright. Pause at both shoulders between sides.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, steady alternating presses with a pause and clear headroom and stop for leaning.
Prerequisites: Understand the stop signal. Require direct supervision, steady alternating presses with a pause and clear headroom and stop for leaning.
Fallback: Pause at both shoulders between sides
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view, two bells throughout. First right overhead left shoulder, middle both halfway in transition, last left overhead right shoulder.'),
  ('named/pine/turnpress-v1.png','ee24474fba82b5f8ecbfddd6fefa6100269ec49a5fa9a3c405310c7a1f93817b',1920,819,'kettlebell arnold press','0523','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9395f68b-0215-4d51-a33b-f480bbcaeb89

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Drücken / Push, Rotieren / Rotate

German exercise reference
Name: Schulterdrücken mit sanfter Griffdrehung und zwei Kugelhanteln
Summary: Die Unterarme beim Drücken kontrolliert drehen
Purpose: Die Unterarme beim Drücken kontrolliert drehen
Setup: Aufrecht stehen und zwei leichte Kugelhanteln mit einwärts gerichteten Handflächen vor den Schultern halten.
Starting position: Aufrecht stehen und zwei leichte Kugelhanteln mit einwärts gerichteten Handflächen vor den Schultern halten.
Ordered execution: 1. Aufrecht stehen und zwei leichte Kugelhanteln mit einwärts gerichteten Handflächen vor den Schultern halten.
2. Beide Hanteln langsam nach oben drücken und die Handflächen nur im bequemen Bereich etwas nach vorn drehen.
3. Auf dem Rückweg die Handflächen wieder nach innen drehen und die Hanteln sicher absetzen.
Finish and reset: Auf dem Rückweg die Handflächen wieder nach innen drehen und die Hanteln sicher absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Nur unter direkter Aufsicht nach sicherem Schulterdrücken mit freier Höhe und schmerzloser Drehung üben
Quality criteria: Die Handgelenke bleiben gerade. Nur unter direkter Aufsicht nach sicherem Schulterdrücken mit freier Höhe und schmerzloser Drehung üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Die Drehung ohne Hanteln üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Schulterdrücken mit freier Höhe und schmerzloser Drehung üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Schulterdrücken mit freier Höhe und schmerzloser Drehung üben.
Fallback: Die Drehung ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Double kettlebell press with gentle grip rotation
Summary: Control forearm rotation during the press
Purpose: Control forearm rotation during the press
Setup: Stand tall with two light kettlebells in front of the shoulders and palms facing inwards.
Starting position: Stand tall with two light kettlebells in front of the shoulders and palms facing inwards.
Ordered execution: 1. Stand tall with two light kettlebells in front of the shoulders and palms facing inwards.
2. Press both weights up slowly turning the palms a little forwards only within a comfortable range.
3. Turn palms back inwards on the return and set down safely.
Finish and reset: Turn palms back inwards on the return and set down safely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep wrists straight; Require direct supervision, steady overhead presses, clear headroom and pain-free rotation
Quality criteria: Keep wrists straight. Require direct supervision, steady overhead presses, clear headroom and pain-free rotation.
Common mistakes and corrections: Control is lost. → Keep wrists straight. Rehearse rotation without weights.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, steady overhead presses, clear headroom and pain-free rotation.
Prerequisites: Understand the stop signal. Require direct supervision, steady overhead presses, clear headroom and pain-free rotation.
Fallback: Rehearse rotation without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two bells throughout, palms facing inward at shoulders, palms slightly forward at top, inward at finish.'),
  ('named/pine/driveone-v1.png','2dd5e96511a4048fd66f57a1d21c8c9467b87a88a0bc3da8af07262788a5edc3',2172,724,'kettlebell one arm push press','0540','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 15289b13-6578-4587-bf51-927820cd5a79

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Einarmiges Schwungdrücken mit Kugelhantel
Summary: Den Beinschub in einen einarmigen Druck übertragen
Purpose: Den Beinschub in einen einarmigen Druck übertragen
Setup: Eine leichte Kugelhantel an der rechten Schulter halten und die Knie bei aufrechtem Rumpf kurz beugen.
Starting position: Eine leichte Kugelhantel an der rechten Schulter halten und die Knie bei aufrechtem Rumpf kurz beugen.
Ordered execution: 1. Eine leichte Kugelhantel an der rechten Schulter halten und die Knie bei aufrechtem Rumpf kurz beugen.
2. Die Beine strecken und mit dem Schub die Hantel über die Schulter drücken, die Beine bleiben oben lang.
3. Kontrolliert zur Schulter senken und vor dem Seitenwechsel sicher abstellen.
Finish and reset: Kontrolliert zur Schulter senken und vor dem Seitenwechsel sicher abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Druck geht gerade nach oben; Nur unter direkter Aufsicht nach stabilem einarmigem Schulterdrücken und mit freier Höhe üben
Quality criteria: Der Druck geht gerade nach oben. Nur unter direkter Aufsicht nach stabilem einarmigem Schulterdrücken und mit freier Höhe üben.
Common mistakes and corrections: Kontrolle geht verloren. → Der Druck geht gerade nach oben. Den Schub ohne Hantel üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem einarmigem Schulterdrücken und mit freier Höhe üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem einarmigem Schulterdrücken und mit freier Höhe üben.
Fallback: Den Schub ohne Hantel üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single kettlebell push press
Summary: Transfer leg drive into a one-arm press
Purpose: Transfer leg drive into a one-arm press
Setup: Hold a light kettlebell at the right shoulder and dip the knees slightly with the torso vertical.
Starting position: Hold a light kettlebell at the right shoulder and dip the knees slightly with the torso vertical.
Ordered execution: 1. Hold a light kettlebell at the right shoulder and dip the knees slightly with the torso vertical.
2. Extend the legs and use the drive to press overhead keeping the legs long at the top.
3. Lower under control to the shoulder and set down securely before switching.
Finish and reset: Lower under control to the shoulder and set down securely before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Drive straight up; Require direct supervision, a steady single-arm press and clear headroom
Quality criteria: Drive straight up. Require direct supervision, a steady single-arm press and clear headroom.
Common mistakes and corrections: Control is lost. → Drive straight up. Rehearse the drive empty-handed.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady single-arm press and clear headroom.
Prerequisites: Understand the stop signal. Require direct supervision, a steady single-arm press and clear headroom.
Fallback: Rehearse the drive empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Single bell at right shoulder with small knee bend. Legs straight as right arm presses overhead then bell back to shoulder.'),
  ('named/pine/driveboth-v1.png','55ecfab673313d6072349ea0fda989ed9ab79cd038629716d695a1bbdf1a278e',2172,724,'kettlebell double push press','0528','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b861a9ca-0346-4bef-bbe7-10ec257a12d3

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Beidarmiges Schwungdrücken mit zwei Kugelhanteln
Summary: Beide Arme mit einem gemeinsamen Beinschub strecken
Purpose: Beide Arme mit einem gemeinsamen Beinschub strecken
Setup: Zwei leichte Kugelhanteln vor den Schultern halten und bei aufrechtem Oberkörper die Knie leicht beugen.
Starting position: Zwei leichte Kugelhanteln vor den Schultern halten und bei aufrechtem Oberkörper die Knie leicht beugen.
Ordered execution: 1. Zwei leichte Kugelhanteln vor den Schultern halten und bei aufrechtem Oberkörper die Knie leicht beugen.
2. Mit beiden Beinen nach oben drücken und beide Hanteln über den Schultern bei gestreckten Beinen stabilisieren.
3. Die Hanteln langsam zurück zu den Schultern führen und sicher abstellen.
Finish and reset: Die Hanteln langsam zurück zu den Schultern führen und sicher abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände steigen gleichmäßig; Nur unter direkter Aufsicht nach sicherem einarmigem Schwungdrücken und beidarmigem Schulterdrücken mit freier Höhe üben
Quality criteria: Die Hände steigen gleichmäßig. Nur unter direkter Aufsicht nach sicherem einarmigem Schwungdrücken und beidarmigem Schulterdrücken mit freier Höhe üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände steigen gleichmäßig. Den Ablauf ohne Hanteln üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem einarmigem Schwungdrücken und beidarmigem Schulterdrücken mit freier Höhe üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem einarmigem Schwungdrücken und beidarmigem Schulterdrücken mit freier Höhe üben.
Fallback: Den Ablauf ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Double kettlebell push press
Summary: Extend both arms with one coordinated leg drive
Purpose: Extend both arms with one coordinated leg drive
Setup: Hold two light kettlebells in front of the shoulders and make a shallow knee dip with the torso upright.
Starting position: Hold two light kettlebells in front of the shoulders and make a shallow knee dip with the torso upright.
Ordered execution: 1. Hold two light kettlebells in front of the shoulders and make a shallow knee dip with the torso upright.
2. Drive up through both legs and steady both bells over the shoulders with legs extended.
3. Lower slowly to the shoulders and set both weights down securely.
Finish and reset: Lower slowly to the shoulders and set both weights down securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Raise both hands evenly; Require direct supervision, clear headroom and steady single push presses and double strict presses
Quality criteria: Raise both hands evenly. Require direct supervision, clear headroom and steady single push presses and double strict presses.
Common mistakes and corrections: Control is lost. → Raise both hands evenly. Practise without weights.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, clear headroom and steady single push presses and double strict presses.
Prerequisites: Understand the stop signal. Require direct supervision, clear headroom and steady single push presses and double strict presses.
Fallback: Practise without weights
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two bells. Shallow knee dip with bells at shoulders, stand tall both arms overhead, return bells to shoulders.'),
  ('named/pine/dipone-v1.png','e73cacbcaa0bf4200d69873030a94a87f412d052bc85eb2de0f0f308db3bf3d3',2149,732,'kettlebell one arm jerk','0538','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8a398ada-b118-4b0f-9f4f-aa19c8b896e5

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Einarmiges Ausstoßen mit zweiter Kniebeugung
Summary: Die Kugelhantel nach dem Beinschub mit weichen Knien aufnehmen
Purpose: Die Kugelhantel nach dem Beinschub mit weichen Knien aufnehmen
Setup: Eine leichte Kugelhantel rechts an der Schulter stabilisieren und bei aufrechtem Oberkörper kurz in die Knie gehen.
Starting position: Eine leichte Kugelhantel rechts an der Schulter stabilisieren und bei aufrechtem Oberkörper kurz in die Knie gehen.
Ordered execution: 1. Eine leichte Kugelhantel rechts an der Schulter stabilisieren und bei aufrechtem Oberkörper kurz in die Knie gehen.
2. Die Beine zügig strecken, den Arm nach oben führen und die Hantel mit erneut leicht gebeugten Knien am langen Arm stabilisieren.
3. Erst sicher aufstehen, dann zur Schulter absenken und nach dem Abstellen wechseln.
Finish and reset: Erst sicher aufstehen, dann zur Schulter absenken und nach dem Abstellen wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Last bleibt über der Schulter; Nur unter direkter Aufsicht nach sicherem Schwungdrücken und geübtem Abfangen ohne Last mit freier Höhe üben
Quality criteria: Die Last bleibt über der Schulter. Nur unter direkter Aufsicht nach sicherem Schwungdrücken und geübtem Abfangen ohne Last mit freier Höhe üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Last bleibt über der Schulter. Die beiden Kniebeugen mit leerer Hand verbinden.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Schwungdrücken und geübtem Abfangen ohne Last mit freier Höhe üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Schwungdrücken und geübtem Abfangen ohne Last mit freier Höhe üben.
Fallback: Die beiden Kniebeugen mit leerer Hand verbinden
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single kettlebell jerk with a second dip
Summary: Receive the bell on soft knees after the drive
Purpose: Receive the bell on soft knees after the drive
Setup: Steady a light kettlebell at the right shoulder and dip briefly with an upright torso.
Starting position: Steady a light kettlebell at the right shoulder and dip briefly with an upright torso.
Ordered execution: 1. Steady a light kettlebell at the right shoulder and dip briefly with an upright torso.
2. Extend the legs briskly, guide the arm up and bend the knees slightly again to receive the bell on a long arm.
3. Stand securely before lowering to the shoulder and set down before switching.
Finish and reset: Stand securely before lowering to the shoulder and set down before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the load above the shoulder; Require direct supervision, clear headroom, a steady push press and a rehearsed unloaded catch
Quality criteria: Keep the load above the shoulder. Require direct supervision, clear headroom, a steady push press and a rehearsed unloaded catch.
Common mistakes and corrections: Control is lost. → Keep the load above the shoulder. Rehearse both dips empty-handed.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, clear headroom, a steady push press and a rehearsed unloaded catch.
Prerequisites: Understand the stop signal. Require direct supervision, clear headroom, a steady push press and a rehearsed unloaded catch.
Fallback: Rehearse both dips empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. ONE bell. Knees dip with bell at shoulder, knees bent again catching with straight vertical arm overhead, stand tall weight overhead.'),
  ('named/pine/diptwo-v1.png','4c655e5f953c6e156389a27851a80566740542e226ea7447784c6d0762602f47',2172,724,'kettlebell double jerk','0527','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4d9eac86-9f3f-46b7-b95f-7452373ceba9

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 2)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Beidarmiges Ausstoßen mit zwei Kugelhanteln
Summary: Beide Hanteln nach dem Beinschub gleichzeitig abfangen
Purpose: Beide Hanteln nach dem Beinschub gleichzeitig abfangen
Setup: Zwei leichte Kugelhanteln an den Schultern stabilisieren und mit aufrechtem Rumpf die Knie kurz beugen.
Starting position: Zwei leichte Kugelhanteln an den Schultern stabilisieren und mit aufrechtem Rumpf die Knie kurz beugen.
Ordered execution: 1. Zwei leichte Kugelhanteln an den Schultern stabilisieren und mit aufrechtem Rumpf die Knie kurz beugen.
2. Die Beine strecken, beide Hanteln nach oben führen und mit einer zweiten kleinen Kniebeuge unter den gestreckten Armen abfangen.
3. Mit ruhigen Händen aufrichten, dann die Hanteln an die Schultern zurückführen und sicher abstellen.
Finish and reset: Mit ruhigen Händen aufrichten, dann die Hanteln an die Schultern zurückführen und sicher abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Ellenbogen strecken gleichzeitig; Nur unter direkter Aufsicht nach sicherem einarmigem Ausstoßen und doppeltem Schwungdrücken mit freier Höhe üben
Quality criteria: Beide Ellenbogen strecken gleichzeitig. Nur unter direkter Aufsicht nach sicherem einarmigem Ausstoßen und doppeltem Schwungdrücken mit freier Höhe üben.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Ellenbogen strecken gleichzeitig. Die Bewegung ohne Hanteln üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem einarmigem Ausstoßen und doppeltem Schwungdrücken mit freier Höhe üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem einarmigem Ausstoßen und doppeltem Schwungdrücken mit freier Höhe üben.
Fallback: Die Bewegung ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Double kettlebell jerk
Summary: Receive both bells together after the drive
Purpose: Receive both bells together after the drive
Setup: Steady two light bells at the shoulders and dip the knees briefly keeping the torso upright.
Starting position: Steady two light bells at the shoulders and dip the knees briefly keeping the torso upright.
Ordered execution: 1. Steady two light bells at the shoulders and dip the knees briefly keeping the torso upright.
2. Extend the legs, guide both bells upwards and make a second shallow dip under the straight arms to receive them.
3. Stand up with steady hands, then return both bells to the shoulders and set down securely.
Finish and reset: Stand up with steady hands, then return both bells to the shoulders and set down securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Straighten both elbows together; Require direct supervision, clear headroom, a steady single jerk and a double push press
Quality criteria: Straighten both elbows together. Require direct supervision, clear headroom, a steady single jerk and a double push press.
Common mistakes and corrections: Control is lost. → Straighten both elbows together. Rehearse with empty hands.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, clear headroom, a steady single jerk and a double push press.
Prerequisites: Understand the stop signal. Require direct supervision, clear headroom, a steady single jerk and a double push press.
Fallback: Rehearse with empty hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. TWO bells. Small knee dip both bells at shoulders, receive both bells overhead on bent knees, straighten legs with both arms overhead.'),
  ('named/pine/thruster-v1.png','04c231b4a32154118a81632eb862828afeefb175a7db859ce352d4f4af1e00dd',2172,724,'kettlebell thruster','0550','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 93092b0d-1a7c-44ad-bf2a-d78db17dbc8a

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: Kniebeuge mit anschließendem Kugelhanteldrücken
Summary: Aus der Kniebeuge fließend in den Druck wechseln
Purpose: Aus der Kniebeuge fließend in den Druck wechseln
Setup: Eine leichte Kugelhantel mit beiden Händen seitlich am Griff vor der Brust halten und eine kontrollierte Kniebeuge einnehmen.
Starting position: Eine leichte Kugelhantel mit beiden Händen seitlich am Griff vor der Brust halten und eine kontrollierte Kniebeuge einnehmen.
Ordered execution: 1. Eine leichte Kugelhantel mit beiden Händen seitlich am Griff vor der Brust halten und eine kontrollierte Kniebeuge einnehmen.
2. Die Beine strecken und die Hantel mit beiden Händen in einer fließenden Bewegung über den Kopf drücken.
3. Den Stand stabilisieren, die Hantel zur Brust zurückführen und sicher abstellen.
Finish and reset: Den Stand stabilisieren, die Hantel zur Brust zurückführen und sicher abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Gewicht bleibt mittig über den Füßen; Nur unter direkter Aufsicht nach sicherer Goblet-Kniebeuge und sicherem Überkopfdrücken mit ausreichend freier Höhe üben
Quality criteria: Das Gewicht bleibt mittig über den Füßen. Nur unter direkter Aufsicht nach sicherer Goblet-Kniebeuge und sicherem Überkopfdrücken mit ausreichend freier Höhe üben.
Common mistakes and corrections: Kontrolle geht verloren. → Das Gewicht bleibt mittig über den Füßen. Kniebeuge und Armheben ohne Last verbinden.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherer Goblet-Kniebeuge und sicherem Überkopfdrücken mit ausreichend freier Höhe üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherer Goblet-Kniebeuge und sicherem Überkopfdrücken mit ausreichend freier Höhe üben.
Fallback: Kniebeuge und Armheben ohne Last verbinden
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-hand kettlebell thruster
Summary: Link a squat smoothly into a press
Purpose: Link a squat smoothly into a press
Setup: Hold a light kettlebell by both sides of the handle at chest level and settle into a controlled squat.
Starting position: Hold a light kettlebell by both sides of the handle at chest level and settle into a controlled squat.
Ordered execution: 1. Hold a light kettlebell by both sides of the handle at chest level and settle into a controlled squat.
2. Extend the legs and press the bell overhead in one smooth movement with both hands.
3. Steady the stance, return the weight to the chest and set it down safely.
Finish and reset: Steady the stance, return the weight to the chest and set it down safely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Centre the load over the feet; Require direct supervision, a steady goblet squat and overhead press and clear headroom
Quality criteria: Centre the load over the feet. Require direct supervision, a steady goblet squat and overhead press and clear headroom.
Common mistakes and corrections: Control is lost. → Centre the load over the feet. Link the squat and arm lift without a load.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady goblet squat and overhead press and clear headroom.
Prerequisites: Understand the stop signal. Require direct supervision, a steady goblet squat and overhead press and clear headroom.
Fallback: Link the squat and arm lift without a load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One kettlebell held with BOTH hands. Squat with weight at chest, stand with arms up overhead then weight at chest.'),
  ('named/pine/sumopull-v1.png','79f0a03ac0db9955276dbb78a625f05cee82c108bdbe91f0832610f845ed7240',2172,724,'kettlebell sumo high pull','0548','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8d5705ca-15ec-4627-bac2-d08e384291bb

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders, secondary: Trapezmuskel / Trapezius

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Begrenzter Zug aus dem breiten Stand mit Kugelhantel
Summary: Den Hüftschub in einen körpernahen Zug übertragen
Purpose: Den Hüftschub in einen körpernahen Zug übertragen
Setup: Im breiten Stand mit gebeugten Hüften und Knien eine leichte Kugelhantel mit beiden Händen mittig zwischen den Beinen fassen.
Starting position: Im breiten Stand mit gebeugten Hüften und Knien eine leichte Kugelhantel mit beiden Händen mittig zwischen den Beinen fassen.
Ordered execution: 1. Im breiten Stand mit gebeugten Hüften und Knien eine leichte Kugelhantel mit beiden Händen mittig zwischen den Beinen fassen.
2. Knie und Hüften strecken und die Hantel eng am Körper nur bis zu den unteren Rippen führen.
3. Die Arme strecken und die Hantel mit gebeugten Knien kontrolliert abstellen.
Finish and reset: Die Arme strecken und die Hantel mit gebeugten Knien kontrolliert abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben unter den Schultern; Nur unter direkter Aufsicht nach sicherem breitem Kreuzheben mit freier Zugbahn und ohne Schulterbeschwerden üben
Quality criteria: Die Ellenbogen bleiben unter den Schultern. Nur unter direkter Aufsicht nach sicherem breitem Kreuzheben mit freier Zugbahn und ohne Schulterbeschwerden üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben unter den Schultern. Beim Aufstehen die Arme lang lassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem breitem Kreuzheben mit freier Zugbahn und ohne Schulterbeschwerden üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem breitem Kreuzheben mit freier Zugbahn und ohne Schulterbeschwerden üben.
Fallback: Beim Aufstehen die Arme lang lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Limited-range kettlebell sumo pull
Summary: Transfer hip drive into a close pull
Purpose: Transfer hip drive into a close pull
Setup: Take a wide stance and bend hips and knees to grasp one light kettlebell between the legs in both hands.
Starting position: Take a wide stance and bend hips and knees to grasp one light kettlebell between the legs in both hands.
Ordered execution: 1. Take a wide stance and bend hips and knees to grasp one light kettlebell between the legs in both hands.
2. Extend the knees and hips guiding the bell close to the body only to the lower ribs.
3. Extend the arms and set the bell down under control with bent knees.
Finish and reset: Extend the arms and set the bell down under control with bent knees.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbows below the shoulders; Require direct supervision, a stable wide deadlift, a clear pulling path and pain-free shoulders
Quality criteria: Keep elbows below the shoulders. Require direct supervision, a stable wide deadlift, a clear pulling path and pain-free shoulders.
Common mistakes and corrections: Control is lost. → Keep elbows below the shoulders. Stand with the arms long.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a stable wide deadlift, a clear pulling path and pain-free shoulders.
Prerequisites: Understand the stop signal. Require direct supervision, a stable wide deadlift, a clear pulling path and pain-free shoulders.
Fallback: Stand with the arms long
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Wide stance, both hands hold a SINGLE bell. Hinge then stand pulling bell just to lower ribs, elbows below shoulders, set down.'),
  ('named/pine/cleanone-v2.png','00fbfb4fe49b64a33a251e838b5635f46630f99fe371af737ad7af2bd81f3f70',2172,724,'kettlebell hang clean','0535','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cc943932-4981-4646-a78e-0d11e8faca66

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmiges Umsetzen aus dem Hang
Summary: Die Kugelhantel körpernah an der Schulter aufnehmen
Purpose: Die Kugelhantel körpernah an der Schulter aufnehmen
Setup: Eine leichte Kugelhantel rechts aus einer kleinen Hüftbeuge zwischen den Beinen hängen lassen.
Starting position: Eine leichte Kugelhantel rechts aus einer kleinen Hüftbeuge zwischen den Beinen hängen lassen.
Ordered execution: 1. Eine leichte Kugelhantel rechts aus einer kleinen Hüftbeuge zwischen den Beinen hängen lassen.
2. Die Hüfte strecken, die Hantel nah am Körper führen und die Hand durch den Griff schieben, bis die Kugel weich außen am Unterarm ruht.
3. An der Schulter stabilisieren und über die Hüftbeuge sicher absetzen, dann wechseln.
Finish and reset: An der Schulter stabilisieren und über die Hüftbeuge sicher absetzen, dann wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Handgelenk bleibt gerade; Nur unter direkter Aufsicht nach sicherem Hüftschwung und geübter Schulterablage mit freier Schutzzone arbeiten, bei Aufprall stoppen
Quality criteria: Das Handgelenk bleibt gerade. Nur unter direkter Aufsicht nach sicherem Hüftschwung und geübter Schulterablage mit freier Schutzzone arbeiten, bei Aufprall stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Handgelenk bleibt gerade. Die Schulterablage mit beiden Händen einrichten.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Hüftschwung und geübter Schulterablage mit freier Schutzzone arbeiten, bei Aufprall stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Hüftschwung und geübter Schulterablage mit freier Schutzzone arbeiten, bei Aufprall stoppen.
Fallback: Die Schulterablage mit beiden Händen einrichten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single kettlebell hang clean
Summary: Guide the bell close into the shoulder rack
Purpose: Guide the bell close into the shoulder rack
Setup: Hinge slightly with a light kettlebell hanging between the legs in the right hand.
Starting position: Hinge slightly with a light kettlebell hanging between the legs in the right hand.
Ordered execution: 1. Hinge slightly with a light kettlebell hanging between the legs in the right hand.
2. Extend the hips, guide the bell close and slide the hand through the handle until the bell settles softly outside the forearm.
3. Steady at the shoulder and hinge to set down safely before changing sides.
Finish and reset: Steady at the shoulder and hinge to set down safely before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrist straight; Require direct supervision, a steady hip swing, a practised rack and a clear zone and stop if the bell hits the forearm
Quality criteria: Keep the wrist straight. Require direct supervision, a steady hip swing, a practised rack and a clear zone and stop if the bell hits the forearm.
Common mistakes and corrections: Control is lost. → Keep the wrist straight. Set the rack with both hands.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady hip swing, a practised rack and a clear zone and stop if the bell hits the forearm.
Prerequisites: Understand the stop signal. Require direct supervision, a steady hip swing, a practised rack and a clear zone and stop if the bell hits the forearm.
Fallback: Set the rack with both hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. ONE bell right hand only. Hinge, stand with weight nestled outside right forearm near shoulder, lower. No overhead lift. The third frame MUST show the bell lowered all the way to the ground BETWEEN the feet with hips hinged, the arm now straight down like in the first frame. Only the middle panel shows racked position.'),
  ('named/pine/cleanhold-v1.png','673d4d612794f92bbb4a5a42f0c6269b3e8b8748920b66aadc183da502443618',2172,724,'kettlebell two arm clean','0552','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5288a305-2edb-4884-8a79-fd37f35278a0

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Beidhändiges Umsetzen einer Kugelhantel vor die Brust
Summary: Den Hüftschub in eine sichere Brustposition führen
Purpose: Den Hüftschub in eine sichere Brustposition führen
Setup: Mit gebeugten Hüften und Knien den Griff einer leichten Kugelhantel mittig mit beiden Händen fassen.
Starting position: Mit gebeugten Hüften und Knien den Griff einer leichten Kugelhantel mittig mit beiden Händen fassen.
Ordered execution: 1. Mit gebeugten Hüften und Knien den Griff einer leichten Kugelhantel mittig mit beiden Händen fassen.
2. Die Beine und Hüften strecken und die Hantel nah am Körper bis vor die Brust führen, beide Hände bleiben am Griff.
3. Den Brustgriff stabilisieren und mit einer Hüftbeuge kontrolliert abstellen.
Finish and reset: Den Brustgriff stabilisieren und mit einer Hüftbeuge kontrolliert abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben dicht an den Rippen; Nur unter direkter Aufsicht nach sicherem Kreuzheben und bei durchgehend sicherem Griff üben
Quality criteria: Die Ellenbogen bleiben dicht an den Rippen. Nur unter direkter Aufsicht nach sicherem Kreuzheben und bei durchgehend sicherem Griff üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben dicht an den Rippen. Nur bis zum Stand anheben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Kreuzheben und bei durchgehend sicherem Griff üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Kreuzheben und bei durchgehend sicherem Griff üben.
Fallback: Nur bis zum Stand anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-hand single kettlebell clean to chest
Summary: Guide hip drive into a secure chest hold
Purpose: Guide hip drive into a secure chest hold
Setup: Bend hips and knees and grasp the handle of a light kettlebell centrally with both hands.
Starting position: Bend hips and knees and grasp the handle of a light kettlebell centrally with both hands.
Ordered execution: 1. Bend hips and knees and grasp the handle of a light kettlebell centrally with both hands.
2. Extend the legs and hips and draw the bell close to chest level with both hands remaining on the handle.
3. Steady the chest hold and hinge to set the bell down under control.
Finish and reset: Steady the chest hold and hinge to set the bell down under control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbows close to ribs; Require direct supervision, a steady deadlift and a continuous secure grip
Quality criteria: Keep elbows close to ribs. Require direct supervision, a steady deadlift and a continuous secure grip.
Common mistakes and corrections: Control is lost. → Keep elbows close to ribs. Lift only to standing.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady deadlift and a continuous secure grip.
Prerequisites: Understand the stop signal. Require direct supervision, a steady deadlift and a continuous secure grip.
Fallback: Lift only to standing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. ONE bell in BOTH hands throughout. Below knees, bring to chest with both hands, set down. Never overhead.'),
  ('named/pine/cleanalt-v1.png','ba5e6afaae29c34eef3a4959fb4e335377d1e132dd2868ca093b653674d59a9e',2172,724,'kettlebell alternating hang clean','0518','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 18b4c4fb-cff4-42ba-ad53-9bcadcaa3ad0

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberschenkel hinten / Hamstrings, secondary: Seitlicher Core / Obliques, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmiges Umsetzen mit Wechsel nach dem Abstellen
Summary: Die Schulterablage auf beiden Seiten neu einrichten
Purpose: Die Schulterablage auf beiden Seiten neu einrichten
Setup: Vor einer leichten Kugelhantel die Hüften und Knie beugen und den Griff mit der rechten Hand fassen.
Starting position: Vor einer leichten Kugelhantel die Hüften und Knie beugen und den Griff mit der rechten Hand fassen.
Ordered execution: 1. Vor einer leichten Kugelhantel die Hüften und Knie beugen und den Griff mit der rechten Hand fassen.
2. Die Hüfte strecken, die Hand durch den Griff führen und die Kugel weich außen am rechten Unterarm an der Schulter aufnehmen.
3. Kontrolliert auf dem Boden abstellen und erst dann für den nächsten Zug links greifen.
Finish and reset: Kontrolliert auf dem Boden abstellen und erst dann für den nächsten Zug links greifen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hand wechselt nur bei ruhender Hantel; Nur unter direkter Aufsicht nach sicherem einarmigem Umsetzen und mit freier Schutzzone üben, bei Aufprall abbrechen
Quality criteria: Die Hand wechselt nur bei ruhender Hantel. Nur unter direkter Aufsicht nach sicherem einarmigem Umsetzen und mit freier Schutzzone üben, bei Aufprall abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hand wechselt nur bei ruhender Hantel. Nur die Griffwechsel am Boden üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem einarmigem Umsetzen und mit freier Schutzzone üben, bei Aufprall abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem einarmigem Umsetzen und mit freier Schutzzone üben, bei Aufprall abbrechen.
Fallback: Nur die Griffwechsel am Boden üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating single kettlebell cleans with a floor reset
Summary: Set the shoulder rack afresh on each side
Purpose: Set the shoulder rack afresh on each side
Setup: Bend hips and knees in front of a light kettlebell and take the handle in the right hand.
Starting position: Bend hips and knees in front of a light kettlebell and take the handle in the right hand.
Ordered execution: 1. Bend hips and knees in front of a light kettlebell and take the handle in the right hand.
2. Extend the hips, slide the hand through the handle and receive the bell softly outside the right forearm at the shoulder.
3. Set it down under control and only then take the handle in the left hand for the next pull.
Finish and reset: Set it down under control and only then take the handle in the left hand for the next pull.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Change hands only with the weight at rest; Require direct supervision, a steady single clean and a clear zone and stop for impact
Quality criteria: Change hands only with the weight at rest. Require direct supervision, a steady single clean and a clear zone and stop for impact.
Common mistakes and corrections: Control is lost. → Change hands only with the weight at rest. Practise only the grip changes on the ground.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady single clean and a clear zone and stop for impact.
Prerequisites: Understand the stop signal. Require direct supervision, a steady single clean and a clear zone and stop for impact.
Fallback: Practise only the grip changes on the ground
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Single bell on floor, right hand grip, rack at right shoulder, return to floor changing hands at floor only.'),
  ('named/pine/cleanpair-v1.png','c37589318c41fff9a46591af97ed33433b4bb524cf372aad461a235d8bbc7c79',2172,724,'kettlebell double alternating hang clean','0526','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e088e0dd-d67e-4ee3-911e-01a72a75ec59

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 2)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberschenkel hinten / Hamstrings, secondary: Trapezmuskel / Trapezius

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Gleichzeitiges Umsetzen mit zwei Kugelhanteln
Summary: Zwei Kugelhanteln gleichzeitig an den Schultern aufnehmen
Purpose: Zwei Kugelhanteln gleichzeitig an den Schultern aufnehmen
Setup: Im ausreichend breiten Stand mit gebeugten Hüften zwei leichte Kugelhanteln zwischen den Beinen hängen lassen.
Starting position: Im ausreichend breiten Stand mit gebeugten Hüften zwei leichte Kugelhanteln zwischen den Beinen hängen lassen.
Ordered execution: 1. Im ausreichend breiten Stand mit gebeugten Hüften zwei leichte Kugelhanteln zwischen den Beinen hängen lassen.
2. Die Hüfte strecken, beide Hanteln körpernah führen und die Hände durch die Griffe schieben, bis beide Kugeln weich außen an den Unterarmen ruhen.
3. An beiden Schultern stabilisieren und die Hanteln über die Hüftbeuge kontrolliert abstellen.
Finish and reset: An beiden Schultern stabilisieren und die Hanteln über die Hüftbeuge kontrolliert abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Abstand zwischen den Kugeln und den Knien halten; Nur unter direkter Aufsicht nach sicherem einarmigem Umsetzen mit freier Schutzzone üben und bei Kontakt der Hanteln abbrechen
Quality criteria: Abstand zwischen den Kugeln und den Knien halten. Nur unter direkter Aufsicht nach sicherem einarmigem Umsetzen mit freier Schutzzone üben und bei Kontakt der Hanteln abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Abstand zwischen den Kugeln und den Knien halten. Einarmig mit einer Hantel üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem einarmigem Umsetzen mit freier Schutzzone üben und bei Kontakt der Hanteln abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem einarmigem Umsetzen mit freier Schutzzone üben und bei Kontakt der Hanteln abbrechen.
Fallback: Einarmig mit einer Hantel üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Simultaneous double kettlebell clean
Summary: Receive two kettlebells together at the shoulders
Purpose: Receive two kettlebells together at the shoulders
Setup: Hinge in a wide enough stance with two light kettlebells hanging between the legs.
Starting position: Hinge in a wide enough stance with two light kettlebells hanging between the legs.
Ordered execution: 1. Hinge in a wide enough stance with two light kettlebells hanging between the legs.
2. Extend the hips, keep both bells close and slide the hands through the handles to receive both bells softly outside the forearms.
3. Steady at both shoulders and hinge to set both weights down under control.
Finish and reset: Steady at both shoulders and hinge to set both weights down under control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep clearance between the bells and the knees; Require direct supervision, a steady single clean and a clear zone and stop if the bells collide
Quality criteria: Keep clearance between the bells and the knees. Require direct supervision, a steady single clean and a clear zone and stop if the bells collide.
Common mistakes and corrections: Control is lost. → Keep clearance between the bells and the knees. Use one bell at a time.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady single clean and a clear zone and stop if the bells collide.
Prerequisites: Understand the stop signal. Require direct supervision, a steady single clean and a clear zone and stop if the bells collide.
Fallback: Use one bell at a time
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. TWO kettlebells, one per hand. Start between legs, lift both close to shoulders then set both down. Never overhead.'),
  ('named/pine/invertprep-v1.png','40800f96343eebf007892700ffa2e47cca75a6df0f660fdd74a24824ac6ebcb5',2172,724,'kettlebell bottoms up clean from the hang position','0525','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4bd6abc8-4807-4079-80ac-77483a608020

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Beidhändig gesichertes Halten der umgedrehten Kugelhantel
Summary: Die Griffstabilität vor dem Umsetzen mit umgedrehter Kugel prüfen
Purpose: Die Griffstabilität vor dem Umsetzen mit umgedrehter Kugel prüfen
Setup: Im stabilen Stand eine sehr leichte Kugelhantel mit beiden Händen vor dem Bauch sichern, die rechte Hand fasst den Griff und die linke stützt die Kugel.
Starting position: Im stabilen Stand eine sehr leichte Kugelhantel mit beiden Händen vor dem Bauch sichern, die rechte Hand fasst den Griff und die linke stützt die Kugel.
Ordered execution: 1. Im stabilen Stand eine sehr leichte Kugelhantel mit beiden Händen vor dem Bauch sichern, die rechte Hand fasst den Griff und die linke stützt die Kugel.
2. Mit beiden Händen die Kugel über den Griff drehen und unter Brusthöhe bei aufrechtem rechtem Unterarm kurz halten.
3. Mit beiden Händen zurückdrehen und sicher abstellen, dann wechseln.
Finish and reset: Mit beiden Händen zurückdrehen und sicher abstellen, dann wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die freie Hand bleibt an der Kugel; Nur unter direkter Sicherung mit sehr leichter Last und freier Ablagefläche üben und bei Kippen sofort beidhändig zurückführen
Quality criteria: Die freie Hand bleibt an der Kugel. Nur unter direkter Sicherung mit sehr leichter Last und freier Ablagefläche üben und bei Kippen sofort beidhändig zurückführen.
Common mistakes and corrections: Kontrolle geht verloren. → Die freie Hand bleibt an der Kugel. Die normale Griffposition beibehalten.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Sicherung mit sehr leichter Last und freier Ablagefläche üben und bei Kippen sofort beidhändig zurückführen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Sicherung mit sehr leichter Last und freier Ablagefläche üben und bei Kippen sofort beidhändig zurückführen.
Fallback: Die normale Griffposition beibehalten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-hand supported bottoms-up kettlebell hold
Summary: Check grip stability before a bottoms-up clean
Purpose: Check grip stability before a bottoms-up clean
Setup: Stand steady securing a very light kettlebell at the waist with the right hand on the handle and left hand supporting the bell.
Starting position: Stand steady securing a very light kettlebell at the waist with the right hand on the handle and left hand supporting the bell.
Ordered execution: 1. Stand steady securing a very light kettlebell at the waist with the right hand on the handle and left hand supporting the bell.
2. Use both hands to rotate the bell above the handle and pause below chest height with the right forearm upright.
3. Rotate back with both hands and set down securely before changing sides.
Finish and reset: Rotate back with both hands and set down securely before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the assisting hand on the bell; Require direct spotting, a very light load and a clear set-down area and use both hands to return immediately if tilting
Quality criteria: Keep the assisting hand on the bell. Require direct spotting, a very light load and a clear set-down area and use both hands to return immediately if tilting.
Common mistakes and corrections: Control is lost. → Keep the assisting hand on the bell. Keep the usual grip position.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct spotting, a very light load and a clear set-down area and use both hands to return immediately if tilting.
Prerequisites: Understand the stop signal. Require direct spotting, a very light load and a clear set-down area and use both hands to return immediately if tilting.
Fallback: Keep the usual grip position
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One very small kettlebell. Right hand gripping handle, left hand stays touching round body of weight. Middle panel bell INVERTED with round bottom pointing up above handle below chest, both hands in contact. Return.'),
  ('named/pine/cleanpress-v1.png','9d97e3ab65c2dcc5f98ba62efe21e38c113be52cf99b201aa97a6699aa195452',1920,819,'kettlebell pirate supper legs','0543','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: bf5b3167-1621-49a4-9df7-ea4577f81e88

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings, secondary: Trizeps / Triceps

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull, Drücken / Push

German exercise reference
Name: Einarmiges Umsetzen und strenges Drücken
Summary: Die Schulterablage vor dem Drücken stabilisieren
Purpose: Die Schulterablage vor dem Drücken stabilisieren
Setup: Eine leichte Kugelhantel rechts aus der Hüftbeuge körpernah umsetzen und an der Schulter weich außen am Unterarm ablegen.
Starting position: Eine leichte Kugelhantel rechts aus der Hüftbeuge körpernah umsetzen und an der Schulter weich außen am Unterarm ablegen.
Ordered execution: 1. Eine leichte Kugelhantel rechts aus der Hüftbeuge körpernah umsetzen und an der Schulter weich außen am Unterarm ablegen.
2. Nach einem ruhigen Halt die Hantel ohne Beinschwung senkrecht über die Schulter drücken.
3. Langsam zur Schulter zurückführen, mit einer Hüftbeuge sicher abstellen und wechseln.
Finish and reset: Langsam zur Schulter zurückführen, mit einer Hüftbeuge sicher abstellen und wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie bleiben beim Drücken ruhig; Nur unter direkter Aufsicht nach sicherem Umsetzen und Schulterdrücken mit freier Schutzzone und Höhe üben
Quality criteria: Die Knie bleiben beim Drücken ruhig. Nur unter direkter Aufsicht nach sicherem Umsetzen und Schulterdrücken mit freier Schutzzone und Höhe üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie bleiben beim Drücken ruhig. Nur das Umsetzen ausführen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Umsetzen und Schulterdrücken mit freier Schutzzone und Höhe üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Umsetzen und Schulterdrücken mit freier Schutzzone und Höhe üben.
Fallback: Nur das Umsetzen ausführen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single kettlebell clean and strict press
Summary: Stabilise the shoulder rack before pressing
Purpose: Stabilise the shoulder rack before pressing
Setup: Hinge and clean a light kettlebell close to the right shoulder, resting it softly outside the forearm.
Starting position: Hinge and clean a light kettlebell close to the right shoulder, resting it softly outside the forearm.
Ordered execution: 1. Hinge and clean a light kettlebell close to the right shoulder, resting it softly outside the forearm.
2. Pause steadily and press straight above the shoulder without leg drive.
3. Slowly return to the shoulder, hinge and set down safely before changing sides.
Finish and reset: Slowly return to the shoulder, hinge and set down safely before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep knees steady during the press; Require direct supervision, a steady clean and press, clear space and headroom
Quality criteria: Keep knees steady during the press. Require direct supervision, a steady clean and press, clear space and headroom.
Common mistakes and corrections: Control is lost. → Keep knees steady during the press. Practise the clean alone.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady clean and press, clear space and headroom.
Prerequisites: Understand the stop signal. Require direct supervision, a steady clean and press, clear space and headroom.
Fallback: Practise the clean alone
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One bell racked by right shoulder then straight overhead then back to shoulder. Knees steady.'),
  ('named/pine/cleanjerk-v1.png','6b990c7b20d4ab93bf2917df8a4ad35eba8725cafcd60430f1360db66b6a6788',2172,724,'kettlebell one arm clean and jerk','0537','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cc3bc409-34cf-4204-bc46-0f426a7c11e1

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps, secondary: Trizeps / Triceps

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull, Drücken / Push

German exercise reference
Name: Einarmiges Umsetzen mit anschließendem Ausstoßen
Summary: Die Schulterablage und das Abfangen über Kopf verbinden
Purpose: Die Schulterablage und das Abfangen über Kopf verbinden
Setup: Eine leichte Kugelhantel rechts aus der Hüftbeuge umsetzen und vor der Schulter stabilisieren.
Starting position: Eine leichte Kugelhantel rechts aus der Hüftbeuge umsetzen und vor der Schulter stabilisieren.
Ordered execution: 1. Eine leichte Kugelhantel rechts aus der Hüftbeuge umsetzen und vor der Schulter stabilisieren.
2. Mit aufrechtem Rumpf kurz in die Knie gehen, den Beinschub nutzen und mit einer zweiten kleinen Beugung unter dem gestreckten Arm abfangen.
3. Sicher aufstehen, über die Schulter kontrolliert absetzen und die Seite wechseln.
Finish and reset: Sicher aufstehen, über die Schulter kontrolliert absetzen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Vor dem Ausstoßen die Schulterablage sichern; Nur unter direkter Aufsicht nach sicherem Umsetzen und Ausstoßen als Einzelbewegungen mit freier Schutzzone und Höhe üben
Quality criteria: Vor dem Ausstoßen die Schulterablage sichern. Nur unter direkter Aufsicht nach sicherem Umsetzen und Ausstoßen als Einzelbewegungen mit freier Schutzzone und Höhe üben.
Common mistakes and corrections: Kontrolle geht verloren. → Vor dem Ausstoßen die Schulterablage sichern. Die beiden Phasen ohne Last verbinden.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem Umsetzen und Ausstoßen als Einzelbewegungen mit freier Schutzzone und Höhe üben.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem Umsetzen und Ausstoßen als Einzelbewegungen mit freier Schutzzone und Höhe üben.
Fallback: Die beiden Phasen ohne Last verbinden
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single kettlebell clean and jerk
Summary: Link the shoulder rack to an overhead catch
Purpose: Link the shoulder rack to an overhead catch
Setup: Hinge to clean a light kettlebell on the right and steady it at the shoulder.
Starting position: Hinge to clean a light kettlebell on the right and steady it at the shoulder.
Ordered execution: 1. Hinge to clean a light kettlebell on the right and steady it at the shoulder.
2. Dip briefly with an upright trunk, drive with the legs and receive the weight with a second shallow dip under the long arm.
3. Stand securely, lower via the shoulder under control and change sides.
Finish and reset: Stand securely, lower via the shoulder under control and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Secure the rack before the jerk; Require direct supervision, a steady clean and jerk as separate skills, clear space and headroom
Quality criteria: Secure the rack before the jerk. Require direct supervision, a steady clean and jerk as separate skills, clear space and headroom.
Common mistakes and corrections: Control is lost. → Secure the rack before the jerk. Link both phases without a load.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady clean and jerk as separate skills, clear space and headroom.
Prerequisites: Understand the stop signal. Require direct supervision, a steady clean and jerk as separate skills, clear space and headroom.
Fallback: Link both phases without a load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One bell at right shoulder then overhead with knees bent then stand tall arm overhead.'),
  ('named/pine/snatchone-v1.png','26c7c4a28ead4ec8309a66ead7352c5487e4180f74c3412d4f217153ab73b118',2172,724,'kettlebell one arm snatch','0542','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c46bfa7a-20fa-481e-bc9f-f67190a98a7b

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberschenkel hinten / Hamstrings, secondary: Schultern / Shoulders, secondary: Trapezmuskel / Trapezius

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmiges Reißen mit Absenken über die Schulter
Summary: Die Kugelhantel in einem Zug über Kopf stabilisieren
Purpose: Die Kugelhantel in einem Zug über Kopf stabilisieren
Setup: Im sicheren Stand eine leichte Kugelhantel rechts mit einer kleinen Hüftbeuge zwischen den Beinen zurückführen.
Starting position: Im sicheren Stand eine leichte Kugelhantel rechts mit einer kleinen Hüftbeuge zwischen den Beinen zurückführen.
Ordered execution: 1. Im sicheren Stand eine leichte Kugelhantel rechts mit einer kleinen Hüftbeuge zwischen den Beinen zurückführen.
2. Aus der Hüfte strecken, die Hantel nah am Körper aufwärts führen und die Hand durch den Griff schieben, bis die Hantel ruhig über der Schulter steht.
3. Die Hantel zuerst an die Schulter führen und dann kontrolliert abstellen, vor dem Wechsel neu ausrichten.
Finish and reset: Die Hantel zuerst an die Schulter führen und dann kontrolliert abstellen, vor dem Wechsel neu ausrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Kugel legt sich weich an den Unterarm; Nur unter direkter Aufsicht nach sicherem hohem Zug und Überkopfhalten mit freier Schutzzone und Höhe üben, bei Aufprall stoppen
Quality criteria: Die Kugel legt sich weich an den Unterarm. Nur unter direkter Aufsicht nach sicherem hohem Zug und Überkopfhalten mit freier Schutzzone und Höhe üben, bei Aufprall stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Kugel legt sich weich an den Unterarm. Nur den Zug bis unter Brusthöhe üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem hohem Zug und Überkopfhalten mit freier Schutzzone und Höhe üben, bei Aufprall stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem hohem Zug und Überkopfhalten mit freier Schutzzone und Höhe üben, bei Aufprall stoppen.
Fallback: Nur den Zug bis unter Brusthöhe üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single kettlebell snatch with a shoulder return
Summary: Steady a kettlebell overhead in one pull
Purpose: Steady a kettlebell overhead in one pull
Setup: Stand securely and hinge a little to guide a light kettlebell back between the legs on the right.
Starting position: Stand securely and hinge a little to guide a light kettlebell back between the legs on the right.
Ordered execution: 1. Stand securely and hinge a little to guide a light kettlebell back between the legs on the right.
2. Extend from the hips, guide the bell up close and slide the hand through the handle until the weight is steady over the shoulder.
3. Lower to the shoulder first and then set down under control, resetting before changing sides.
Finish and reset: Lower to the shoulder first and then set down under control, resetting before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Let the bell settle softly against the forearm; Require direct supervision, a steady high pull and overhead hold, clear space and headroom and stop for impact
Quality criteria: Let the bell settle softly against the forearm. Require direct supervision, a steady high pull and overhead hold, clear space and headroom and stop for impact.
Common mistakes and corrections: Control is lost. → Let the bell settle softly against the forearm. Rehearse only the pull below chest height.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady high pull and overhead hold, clear space and headroom and stop for impact.
Prerequisites: Understand the stop signal. Require direct supervision, a steady high pull and overhead hold, clear space and headroom and stop for impact.
Fallback: Rehearse only the pull below chest height
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One kettlebell in right hand. Hinge with bell between legs, then stand tall with vertical arm and weight overhead, then return it to shoulder.'),
  ('named/pine/snatchpair-v1.png','c3bbaf3abe9a306e6097f61332843458c9f1eac053afe304e9b9aa54d05e5eba',2172,724,'kettlebell double snatch','0529','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: af19ce91-6b11-4ea1-9b3f-707e2edeae23

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 2)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberschenkel hinten / Hamstrings, secondary: Schultern / Shoulders, secondary: Trapezmuskel / Trapezius

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Vorbereitung zum beidarmigen Reißen mit zwei Kugelhanteln
Summary: Den gleichzeitigen Zug vor dem Überkopfeinsatz kontrollieren
Purpose: Den gleichzeitigen Zug vor dem Überkopfeinsatz kontrollieren
Setup: In breitem Stand die Hüfte beugen und zwei leichte Kugelhanteln mit ausreichend Abstand zwischen den Beinen hängen lassen.
Starting position: In breitem Stand die Hüfte beugen und zwei leichte Kugelhanteln mit ausreichend Abstand zwischen den Beinen hängen lassen.
Ordered execution: 1. In breitem Stand die Hüfte beugen und zwei leichte Kugelhanteln mit ausreichend Abstand zwischen den Beinen hängen lassen.
2. Die Hüfte strecken, die Ellenbogen nach hinten führen und beide Kugelhanteln eng am Körper nur bis zu den unteren Rippen ziehen.
3. Beide Hanteln ruhig absenken und mit gebeugten Knien getrennt abstellen.
Finish and reset: Beide Hanteln ruhig absenken und mit gebeugten Knien getrennt abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hanteln bleiben unter Brusthöhe; Nur unter direkter Aufsicht nach sicherem doppeltem Umsetzen und einarmigem hohem Zug mit freier Schutzzone üben, bei Kontakt abbrechen
Quality criteria: Die Hanteln bleiben unter Brusthöhe. Nur unter direkter Aufsicht nach sicherem doppeltem Umsetzen und einarmigem hohem Zug mit freier Schutzzone üben, bei Kontakt abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hanteln bleiben unter Brusthöhe. Mit nur einer Hantel ziehen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherem doppeltem Umsetzen und einarmigem hohem Zug mit freier Schutzzone üben, bei Kontakt abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherem doppeltem Umsetzen und einarmigem hohem Zug mit freier Schutzzone üben, bei Kontakt abbrechen.
Fallback: Mit nur einer Hantel ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Double kettlebell snatch preparation below chest height
Summary: Control a simultaneous pull before moving overhead
Purpose: Control a simultaneous pull before moving overhead
Setup: Hinge in a wide stance with two light kettlebells hanging between the legs with adequate clearance.
Starting position: Hinge in a wide stance with two light kettlebells hanging between the legs with adequate clearance.
Ordered execution: 1. Hinge in a wide stance with two light kettlebells hanging between the legs with adequate clearance.
2. Extend the hips, draw the elbows back and pull both bells close only to the lower ribs.
3. Lower both weights smoothly and set them down apart with knees bent.
Finish and reset: Lower both weights smoothly and set them down apart with knees bent.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both bells below chest height; Require direct supervision, a steady double clean, a single high pull and a clear zone and stop if the bells touch
Quality criteria: Keep both bells below chest height. Require direct supervision, a steady double clean, a single high pull and a clear zone and stop if the bells touch.
Common mistakes and corrections: Control is lost. → Keep both bells below chest height. Pull with one weight only.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require direct supervision, a steady double clean, a single high pull and a clear zone and stop if the bells touch.
Prerequisites: Understand the stop signal. Require direct supervision, a steady double clean, a single high pull and a clear zone and stop if the bells touch.
Fallback: Pull with one weight only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two light bells in every panel. Hinge, then stand pulling weights to lower ribs only then both to floor. NEVER overhead.')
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
INSERT INTO schema_migrations(version,name) VALUES (121,'portable_loads');
