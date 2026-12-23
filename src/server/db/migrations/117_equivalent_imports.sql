-- Same equipment and movement in both languages. Keep explicit differences in
-- grip, load, foot support or machine settings, even when some steps match.
BEGIN TRANSACTION;

-- Do not infer permission from the legacy importer's default audience flags.
-- Preserve local classification changes, explicit age limits and trainer reviews.
CREATE TEMP TABLE raw_imports AS
SELECT e.id,e.canonical_name,e.outdoor_suitable
FROM exercises e
JOIN exercise_details de ON de.exercise_id=e.id AND de.locale='de'
JOIN exercise_details en ON en.exercise_id=e.id AND en.locale='en'
WHERE e.seed_key IS NULL AND e.min_age IS NULL AND NOT e.archived
  AND (e.outdoor_suitable IS NULL OR e.outdoor_suitable IS FALSE)
  AND NOT EXISTS (SELECT 1 FROM exercise_image_generation_jobs j WHERE j.exercise_id=e.id )
  AND e.suitable_for_kids IS NULL AND e.suitable_for_youth IS NULL AND e.suitable_for_adults IS NULL
  AND de.level_1='Bewegungsumfang oder Last reduzieren.'
  AND en.level_1='Shorten the range of motion or reduce the load.'
  AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
    AND r.source_type='dataset' AND r.provider IN ('hasaneyldrm/exercises-dataset','exercisedb.dev'))
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=e.id::VARCHAR);

CREATE TEMP TABLE selected_imports AS
SELECT e.id,x.*
FROM raw_imports e JOIN (VALUES
  ('active style cable pushdown','1c602d172ecb103add65e57c608f37fcc1a624e2a6fbf3307688b01018b4b16e','w7obpWd','external-cable',NULL,'approved','resistance-band','low',1),
  ('band underhand pulldown','886271268981d488d3c9ad2267d856e77bd00fe4f0eeee635f89b34ab37aef08','1013','resistance-band','resistance-band','approved','resistance-band','low',0),
  ('band underhand pulldown with classic','9473a9eb9a9cd1a2aaf50769038e85308792c1925b762da2a825906d56454aad','0I5fUyn','resistance-band','resistance-band','approved','resistance-band','low',0),
  ('barbell full squat','4b8faf4b6ac74b0e9bca79d610d04f1757ba89b58886deef034ecbc10905e2fb','0043','external-barbell',NULL,'approved','sandbag','low',0),
  ('barbell full squat (back pov)','e5c8db763bb0a61aecee18d78796053bb23297affcce52eef99bbdab3c88f80c','1461','external-barbell',NULL,'approved','sandbag','low',0),
  ('barbell full squat (side pov)','2f0ca13d12047a3fbbdf07f8a785d01a47c17c1de58298570329bd11aa780794','1462','external-barbell',NULL,'approved','sandbag','low',0),
  ('cable front raise','d357ed75603fdce4b5781dfa3d3082e8c1af3158e8edae90e62b1a37573fbb66','0162','external-cable',NULL,'approved','resistance-band','low',1),
  ('cable front shoulder raise','f0a87bc732789e05ab758ce011a0e1d949e0b07b48b3be3e3250ba9bd8e92152','0164','external-cable',NULL,'approved','resistance-band','low',1),
  ('cable judo flip','c5aff9cc49434b1f4433c92ef70e4fbe225b3f206e83c6791686a7077a2f7776','0174','external-cable',NULL,'approved','resistance-band','low',1),
  ('cable judo flip with static','14c5d8ac67921ddc6d50d515a202723e6ea0f7ccc1848af6c55e2b5f4d92b285','IxsFgRT','external-cable',NULL,'approved','resistance-band','low',1),
  ('cable kneeling crunch','076ac17fa86db4cdb5fc6b1661bb78e599332ef0e2de43caa2c64ca64b032ab1','0175','external-cable',NULL,'approved','resistance-band','low',1),
  ('cable kneeling crunch - gentle variation','adf54cf59759653dff1386234746fbd96f3645d48f5b17f834974dd214fe2d0d','CUmLRTA','external-cable',NULL,'approved','resistance-band','low',1),
  ('cable one arm incline press','5a584dee3981ddb9107778d21d3b32cd4192ec86dec5f5b6008cbee089fdbca4','1265','external-cable,external-incline-bench',NULL,'approved','resistance-band','low',1),
  ('cable one arm incline press with rigid','d94b9ba576726c28753fe2358d2d20ca69312a2f30366bc326f08227a50cd3d2','QoSZo2Y','external-cable,external-incline-bench',NULL,'approved','resistance-band','low',1),
  ('cable pulldown (pro lat bar)','92b9247998e46b3ec8c5b636d4ba5867c2df81803854bcaccebe6e687cf13086','0197','external-cable',NULL,'approved','resistance-band','low',1),
  ('cable pushdown','10728e8c9b75c42db405975692d7d9a7a9a0d70152d6e1989c5f502452da3c74','0201','external-cable',NULL,'approved','resistance-band','low',1),
  ('cable triceps pushdown (v-bar) (with arm blaster)','878985cb6626828951899ea60c0d74bc431b7c6ce5e0c328ce610dbf2c163073','2405','external-cable',NULL,'approved','resistance-band','low',1),
  ('dumbbell lateral raise','dc40e38d91848d2871e2227a989fe5a3ca15d71820655adb12460bf61f4ecdfc','0334','external-dumbbell',NULL,'approved','kettlebell','low',0),
  ('dumbbell lunge','0c8e4497f8197d7da03a901e34aab8752674f348da0cd2b933e7595eb639f72a','0336','external-dumbbell',NULL,'approved','kettlebell','low',0),
  ('dumbbell lunge with firm','25e57dd9374e172c813eb4033979306d8159aa66ebefe1a737625a6b79438131','Uywa4S5','external-dumbbell',NULL,'approved','kettlebell','low',0),
  ('dumbbell raise','6d6c1c56484c8ee86d0d527c35814e8636c364d9d541fa41935b0b3eb51170b8','0376','external-dumbbell',NULL,'approved','kettlebell','low',0),
  ('dumbbell upright row','c37bd8167474520f1202437c1eff8d9bd551867a5501082aa9d1aef298c7dc15','0437','external-dumbbell',NULL,'approved','kettlebell','low',0),
  ('dumbbell upright row (back pov)','ebb4dabf94c85486a2bcaa6a3a6a3097ad76a67888436ebca6bd1236235d2d79','1765','external-dumbbell',NULL,'approved','kettlebell','low',0),
  ('flexible cable triceps pushdown (v-bar)','78042cbfbd5803aefef10ce35a35fe7f9f8acb98de99e1d2abee0dd089e5becf','0241','external-cable',NULL,'approved','resistance-band','low',1),
  ('gentle style cable pulldown (pro lat bar)','b3bbc596943de1cc6281ed88d7e087d351c33746611f3aeadaa6b136125454b9','0MlxeMn','external-cable',NULL,'approved','resistance-band','low',1),
  ('inverted style smith seated shoulder press','c2f55187f07b399d847b9e64c80a39e706ae2f7f982166aabe7d4036657eadfa','MRaFiZP','external-smith-machine',NULL,'approved','resistance-band','low',1),
  ('kettlebell arnold press','cdf29013dca5f69fcaf94a93e580b11e7da30c6bdcd87fd1081326c59fad5f97','0523','kettlebell','kettlebell','approved','kettlebell','low',0),
  ('kettlebell arnold press - beginner variation','9ad6784980a149133e1ffd83e5f45224da7cf85baa6c3c2b5dba8919eb534ebb','Mr8d4KA','kettlebell','kettlebell','approved','kettlebell','low',0),
  ('smith seated shoulder press','11be4c6e89362a9e4512a005d151de7919d8a65c55a85936d996d292c935c82d','0765','external-smith-machine',NULL,'approved','resistance-band','low',1)
) x(original,digest,source_id,gear,og,env_status,env_repl,original_risk,gym) ON e.canonical_name=x.original
  AND (e.outdoor_suitable IS FALSE)=(x.gym=1)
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
  AND NOT EXISTS (SELECT 1 FROM exercise_media_assets m WHERE m.exercise_id=e.id)
QUALIFY count(*) OVER (PARTITION BY x.original)=1;

CREATE TEMP TABLE consolidation AS
SELECT l.id AS winner,r.id AS loser,v.reason
FROM (VALUES
  ('cable pushdown','active style cable pushdown','Identische Stange am hohen Kabelzug und gleicher Ellenbogenstreckweg. Der Zusatz zur aktiven Ausführung beschreibt keine neue Bewegung.'),
  ('band underhand pulldown','band underhand pulldown with classic','Derselbe hohe Bandanker, Untergriff und Zugweg. Der Zusatz klassisch ändert keine Phase.'),
  ('barbell full squat','barbell full squat (back pov)','Kniebeuge mit identischer Hantelposition und Tiefe. Ansicht von hinten.'),
  ('barbell full squat','barbell full squat (side pov)','Kniebeuge mit identischer Hantelposition und Tiefe. Seitenansicht.'),
  ('cable front raise','cable front shoulder raise','Gleicher Kabelgriff im Obergriff und identisches Frontheben.'),
  ('cable judo flip','cable judo flip with static','Gleicher Zug mit Rumpfdrehung. Keine eigene statische Haltephase beschrieben.'),
  ('cable kneeling crunch','cable kneeling crunch - gentle variation','Seil am oberen Kabelzug und gleiche kniende Rumpfbeuge. Keine geänderte Position.'),
  ('cable one arm incline press','cable one arm incline press with rigid','Einarmiger Druck vom unteren Kabelzug auf der Schrägbank. Der Hinweis auf den Rumpf ändert den Aufbau nicht.'),
  ('cable pulldown (pro lat bar)','gentle style cable pulldown (pro lat bar)','Identischer Latzug mit breiter Griffstange, ohne veränderte Griffposition.'),
  ('flexible cable triceps pushdown (v-bar)','cable triceps pushdown (v-bar) (with arm blaster)','Beide Anleitungen nennen nur den V-Griff am hohen Kabelzug. Eine zusätzliche Armstütze ist weder beschrieben noch hinterlegt.'),
  ('dumbbell lateral raise','dumbbell raise','Gleiche Ausführung des beidarmigen Seithebens im Stand.'),
  ('dumbbell lunge','dumbbell lunge with firm','Beidseitige Kurzhanteln und gleicher Ausfallschritt. Keine andere Schrittfolge.'),
  ('dumbbell upright row','dumbbell upright row (back pov)','Gleiches aufrechtes Rudern mit zwei Kurzhanteln im Obergriff. Ansicht von hinten.'),
  ('smith seated shoulder press','inverted style smith seated shoulder press','Gleiche sitzende Druckbewegung an der Multipresse. Der Zusatz inverted bezeichnet keine beschriebene Umkehr.'),
  ('kettlebell arnold press','kettlebell arnold press - beginner variation','Zwei Kettlebells und dieselbe Drehung beim Drücken. Die Bezeichnung Anfänger ändert weder Last noch Ablauf.')
) v(keeper,copy_name,reason)
JOIN selected_imports l ON l.original=v.keeper
JOIN selected_imports r ON r.original=v.copy_name
WHERE l.gear=r.gear AND l.gym=r.gym AND l.og IS NOT DISTINCT FROM r.og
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

DROP TABLE consolidation;


DROP TABLE selected_imports;
DROP TABLE raw_imports;
UPDATE search_index_state SET status='dirty',last_error=NULL;
INSERT INTO schema_migrations(version,name) VALUES (117,'equivalent_imports');
COMMIT;
