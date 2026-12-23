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
SELECT x.key,x.de,x.en,0 FROM (VALUES
  ('cable-handle','Einzelgriff für Kabelzug','Single cable handle'),
  ('cable-bar','Gerade Zugstange für Kabelzug','Straight cable bar'),
  ('cable-lat-bar','Breite Latzugstange','Wide lat pulldown bar'),
  ('cable-v','V-Griff für Kabelzug','Cable V handle'),
  ('cable-rope','Seilgriff für Kabelzug','Cable rope attachment')
) x(key,de,en) WHERE NOT EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key=x.key);

-- Match only known, unedited imports. A prior machine equipment conversion
-- is not approval of the new movement or its illustrations.
CREATE TEMP TABLE selected_imports AS
SELECT e.id,x.*
FROM raw_imports e JOIN (VALUES
  ('alternate lateral pulldown','815532a12aad4ae325017b02d47fa5e39e60daa94db38eae29c12ca1f98b50ff','0007','external-cable',NULL,'approved','resistance-band','low'),
  ('cable bar lateral pulldown','48e7b2d583ad5256d97b5d293edbe5a8b7f47028f24100083f4c64edee15a9a7','0150','external-cable',NULL,'approved','resistance-band','low'),
  ('cable cross-over lateral pulldown','5467fb32397cd7152eac303a0470982a2f4583328cc73f6aa0846aa27d792b67','0153','external-cable',NULL,'approved','resistance-band','low'),
  ('cable incline bench row','cf8b82f35d6b2b34c2bded8e28b81179946a0e503b2662df0d568683656d72c8','1318','external-cable,external-incline-bench',NULL,'approved','resistance-band','low'),
  ('cable incline bench row - elite variation','eb809658d48e0631f75f035e8ee6aa99de69a8b66281af70be97f541d2d80cf3','dAJscVq','external-cable,external-incline-bench',NULL,'approved','resistance-band','low'),
  ('cable kneeling rear delt row (with rope) (male) expanded','291a43afb2c5e2591e9e46154c84a7f75c42b9b2b327eb8e0389461b9a2556b9','eZ79rbI','external-cable',NULL,'approved','resistance-band','low'),
  ('cable lat pulldown full range of motion','bb39c05ae86b464b9a8f7df799df7bcc393d232d42def62c796655064c9e0fa0','2330','external-cable',NULL,'approved','resistance-band','low'),
  ('cable lateral pulldown (with rope attachment) core','b2f6cca086d848143182338a17504252313faef5e242601d3afab6dcc5c9048b','nFHk9fU','external-cable',NULL,'approved','resistance-band','low'),
  ('cable lateral pulldown with v-bar','ceb8b16842948993941e7424eae2497c50582f7d271fcd053884d03c080d2754','2616','external-cable',NULL,'approved','resistance-band','low'),
  ('cable low seated row controlled','238fc86df5a30a7f3eac1cc0ededa51cf08dc28d7d247e20f95a9350932bdc59','0180','external-cable',NULL,'approved','resistance-band','low'),
  ('cable one arm pulldown','c218d83370175325a0634f3a3fab5c1b45cb57a6d4d20197ad37153e61e82b40','3563','external-cable',NULL,'approved','resistance-band','low'),
  ('cable one arm straight back high row (kneeling)','99cf43c36dfa0fd34461b431a6ae5c04230339c6a98aa26c9e9a0c2df6f1e5c5','0193','external-cable',NULL,'approved','resistance-band','low'),
  ('cable pulldown','7980780c94769d03ddbc3596ab923f189fe7a8ae3b1eb4ce6fe9805748032533','0198','external-cable',NULL,'approved','resistance-band','low'),
  ('cable pulldown (pro lat bar)','92b9247998e46b3ec8c5b636d4ba5867c2df81803854bcaccebe6e687cf13086','0197','external-cable',NULL,'approved','resistance-band','low'),
  ('cable pushdown (straight arm) v. 2','a4e4744aa5dc8c2acdd8eb75ef075052f92a19b9a05fd3c7b7114ce2a4b40cbe','0199','external-cable',NULL,'approved','resistance-band','low'),
  ('cable rear delt row (stirrups)','96d60809f1c0a6a3a6db2ca51524fbfe41205039be72997448f2b8e252b17358','0202','external-cable',NULL,'approved','resistance-band','low'),
  ('cable rear delt row (with rope)','89c8d18e51445aabe2ab1d430c09652cbbe41901dc40cab624c63e1ff1252503','0203','external-cable',NULL,'approved','resistance-band','low'),
  ('cable rear pulldown','4860d0d6da6770e5afd03ffd4cd548a5ab911d5e5d901040f0ae62b055bfb456','0205','external-cable',NULL,'approved','resistance-band','low'),
  ('cable reverse-grip straight back seated high row','9bdb2f8dabeb91ccfcb5bec2928f000e11f138fa9264740130e295b2dabd89cb','0208','external-cable',NULL,'approved','resistance-band','low'),
  ('cable rope crossover seated row','720dcd6c5067231ab2479318a371e3684fe3754c4efde28a31ca27eae8fd2e6a','1320','external-cable',NULL,'approved','resistance-band','low'),
  ('cable rope extension incline bench row','4c35f3eff6fec9058ec66ab00baee318e24f72b3330b636f521ef097886519e8','1322','external-cable,external-incline-bench',NULL,'approved','resistance-band','low'),
  ('cable seated high row (v-bar)','6ec8648d472910ff756550a75be6ae64f35564c539b722c11a181c3d750aadc3','0213','external-cable',NULL,'approved','resistance-band','low'),
  ('cable seated one arm alternate row','c1857c5d006dc5b89f84a621359a1a0c19424791f85c85ed1da3978ef932ae11','0214','external-cable',NULL,'approved','resistance-band','low'),
  ('cable seated row with reverse','65bd97d4e21f9534ddbe498e260573b138c45617ae95d0b6911569945452a2db','A3P4O0R','external-cable',NULL,'approved','resistance-band','low'),
  ('cable seated wide-grip row','4c4ba955959dfb3c42dd012525d40338fcc7ea083089c29d597adc793eacd7cd','0159','external-cable',NULL,'approved','resistance-band','low'),
  ('cable squat row (with rope attachment) heavy','9b0f41e86a17d828fd0e494be0032c5963e11a7251f0e42e45376e4f4bb75dc6','Y8dOJlH','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing pulldown (with rope)','c7498012e261bfe14013e7e337ac9b9f89a7025397128ba0e6bd604f43c321b8','0232','external-cable',NULL,'approved','resistance-band','low'),
  ('cable standing twist row (v-bar)','8d4b7bfa6649edd84648ccfa04ed68413ba7ceca35dcea87468f446f0871c305','0234','external-cable',NULL,'approved','resistance-band','low'),
  ('cable straight arm pulldown','fc947a1b7759cd486f93d6ec5342b71eea2433ed151ca81032903dd7ac0843a5','0238','external-cable',NULL,'approved','resistance-band','low'),
  ('cable straight arm pulldown (with rope)','9bcf5a11d7bb3f81b8c89896a7558b154ab5ea6691082499b91dc90a3da71f33','0237','external-cable',NULL,'approved','resistance-band','low'),
  ('cable straight back seated row','341f08fe512e692abaddb0c51d5ec50811feb3da3da30ba1ce426d8c50296826','0239','external-cable',NULL,'approved','resistance-band','low'),
  ('cable thibaudeau kayak row','f56de6020c25ceb755637b41421f7ff76f15524b299b09208b9aaa697a847f2b','2464','external-cable',NULL,'approved','resistance-band','low'),
  ('cable twisting pull','7314a5b0ee6e508e75269a57b3178cba1717b64eddd45f85a445fbd6ff4d089a','0244','external-cable',NULL,'approved','resistance-band','low'),
  ('cable twisting pull with intensified','508bb2f82a525f528ff59d0d5162b5c7a08f6321a7ef56b75dc7a055a9e5ccaa','3nvEbbF','external-cable',NULL,'approved','resistance-band','low'),
  ('cable underhand pulldown','17f1a1071982e47d2be24f1a97ff2d56b578fcb5f608babd9f14af630b4ef985','0245','external-cable',NULL,'approved','resistance-band','low'),
  ('cable upper row','fca587f2a481381865c9dca80240d15e4c715c2ba27a62d2232f269249750364','1324','external-cable',NULL,'approved','resistance-band','low'),
  ('cable upright row','1b44291a1fb98df1d265444f92d45fc83f3e90070cc52c2f34c039c59439d82d','0246','external-cable',NULL,'approved','resistance-band','low'),
  ('cable wide grip rear pulldown behind neck','053263124ba663c97b87e2e0029f5657b33dfe306f78ca1dda4a1809b53aa9ae','1325','external-cable',NULL,'approved','resistance-band','high'),
  ('pointed cable palm rotational row','2d909e0b93d5dee4171a52a6713844b8ed88319d1f773d6f421321c1246e7c88','1319','external-cable',NULL,'approved','resistance-band','low'),
  ('side cable high row (kneeling)','a0e9502d4633441586106081dfab635e149b33234fe8ebb7512ca99915674e11','0167','external-cable',NULL,'approved','resistance-band','low'),
  ('twin handle parallel grip lat pulldown','4fb8b127a0967fce502e66afcebb61f2a26584612cf0b61ee12493fdcdfe4ddd','0818','external-cable',NULL,'approved','resistance-band','low')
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
  ('cable pulldown','cable bar lateral pulldown','Beide ziehen im Sitzen eine gerade Stange im Obergriff von oben zur Brust.'),
  ('cable pulldown','cable lat pulldown full range of motion','Der Zusatz zum Bewegungsumfang ändert weder Obergriff noch Ausgangsposition oder Ziel der Stange.'),
  ('cable pulldown','cable rear pulldown','Der Originaltitel nennt hinten, beide Anleitungen beschreiben einen Zug vor die Brust im Obergriff.'),
  ('cable incline bench row','cable incline bench row - elite variation','Gleiche Schrägbank, gleicher tiefer Zug und gleicher Griff. Der Intensitätszusatz enthält keinen Technikwechsel.'),
  ('cable straight arm pulldown','cable pushdown (straight arm) v. 2','In beiden Fällen wird die gerade Stange mit langen Armen von der hohen Rolle bis zu den Oberschenkeln geführt.'),
  ('cable straight arm pulldown (with rope)','cable standing pulldown (with rope)','Beide nutzen im Stand das Seil von der oberen Rolle bis zu den Oberschenkeln. Die Bizepsangabe der Kurzfassung widerspricht dem Zug mit langen Armen.'),
  ('cable straight back seated row','cable low seated row controlled','Sitz, Fußstützen, Obergriff und Zug zum Körper stimmen überein. Das kontrollierte Tempo gehört bereits zur Grundform.'),
  ('cable straight back seated row','cable seated row with reverse','Die Quelle fordert trotz Namenszusatz denselben beidarmigen Obergriff ohne Griffwechsel.'),
  ('cable twisting pull','cable twisting pull with intensified','Gleicher einarmiger Zug vom tiefen Block mit Rumpfdrehung. Der Intensitätszusatz beschreibt keine andere Übung.')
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
  ('bar','0198','cable pulldown','7980780c94769d03ddbc3596ab923f189fe7a8ae3b1eb4ce6fe9805748032533',16,'main','strength','strength','strength','pull','lats,biceps,upper-back','bilateral','frontal',1,'cable-bar,external-cable','low','medium','low'),
  ('angled','0197','cable pulldown (pro lat bar)','92b9247998e46b3ec8c5b636d4ba5867c2df81803854bcaccebe6e687cf13086',16,'main','strength','strength','strength','pull','lats,upper-back,biceps','bilateral','frontal',1,'cable-lat-bar,external-cable','low','medium','low'),
  ('wide','1325','cable wide grip rear pulldown behind neck','053263124ba663c97b87e2e0029f5657b33dfe306f78ca1dda4a1809b53aa9ae',18,'main','strength','strength','strength','pull','lats,upper-back,biceps','bilateral','frontal',1,'cable-lat-bar,external-cable','low','high','high'),
  ('under','0245','cable underhand pulldown','17f1a1071982e47d2be24f1a97ff2d56b578fcb5f608babd9f14af630b4ef985',16,'main','strength','strength','strength','pull','lats,biceps,forearms-grip','bilateral','sagittal',1,'cable-bar,external-cable','low','medium','low'),
  ('vee','2616','cable lateral pulldown with v-bar','ceb8b16842948993941e7424eae2497c50582f7d271fcd053884d03c080d2754',16,'main','strength','strength','strength','pull','lats,biceps,upper-back','bilateral','sagittal',1,'cable-v,external-cable','low','medium','low'),
  ('twin','0818','twin handle parallel grip lat pulldown','4fb8b127a0967fce502e66afcebb61f2a26584612cf0b61ee12493fdcdfe4ddd',16,'main','strength','strength','strength','pull','lats,biceps,upper-back','bilateral','sagittal',1,'cable-handle,external-cable','low','medium','low'),
  ('alternating','0007','alternate lateral pulldown','815532a12aad4ae325017b02d47fa5e39e60daa94db38eae29c12ca1f98b50ff',18,'main','strength','strength','strength','pull,brace','lats,biceps,core','alternating','sagittal',1,'cable-handle,external-cable','low','high','low'),
  ('rope','nFHk9fU','cable lateral pulldown (with rope attachment) core','b2f6cca086d848143182338a17504252313faef5e242601d3afab6dcc5c9048b',16,'main','strength','strength','strength','pull','lats,upper-back,biceps,core','bilateral','sagittal',1,'cable-rope,external-cable','low','medium','low'),
  ('one','3563','cable one arm pulldown','c218d83370175325a0634f3a3fab5c1b45cb57a6d4d20197ad37153e61e82b40',16,'main','strength','strength','strength','pull,brace','lats,biceps,core','unilateral','sagittal',1,'cable-handle,external-cable','low','medium','low'),
  ('cross','0153','cable cross-over lateral pulldown','5467fb32397cd7152eac303a0470982a2f4583328cc73f6aa0846aa27d792b67',18,'main','strength','strength','strength','pull,brace','lats,chest,core','bilateral','multiplanar',1,'cable-handle,external-cable','low','high','low'),
  ('straight','0238','cable straight arm pulldown','fc947a1b7759cd486f93d6ec5342b71eea2433ed151ca81032903dd7ac0843a5',16,'main','strength','strength','strength','pull','lats,triceps,core','bilateral','sagittal',1,'cable-bar,external-cable','low','medium','low'),
  ('long','0237','cable straight arm pulldown (with rope)','9bcf5a11d7bb3f81b8c89896a7558b154ab5ea6691082499b91dc90a3da71f33',16,'main','strength','strength','strength','pull','lats,triceps,core','bilateral','sagittal',1,'cable-rope,external-cable','low','medium','low'),
  ('seated','0239','cable straight back seated row','341f08fe512e692abaddb0c51d5ec50811feb3da3da30ba1ce426d8c50296826',16,'main','strength','strength','strength','pull','upper-back,lats,biceps','bilateral','sagittal',1,'cable-handle,external-cable','low','medium','low'),
  ('broad','0159','cable seated wide-grip row','4c4ba955959dfb3c42dd012525d40338fcc7ea083089c29d597adc793eacd7cd',16,'main','strength','strength','strength','pull','upper-back,rear-delts,lats,biceps','bilateral','transverse',1,'cable-lat-bar,external-cable','low','medium','low'),
  ('high','0208','cable reverse-grip straight back seated high row','9bdb2f8dabeb91ccfcb5bec2928f000e11f138fa9264740130e295b2dabd89cb',16,'main','strength','strength','strength','pull','lats,biceps,upper-back','bilateral','sagittal',1,'cable-bar,external-cable','low','medium','low'),
  ('narrow','0213','cable seated high row (v-bar)','6ec8648d472910ff756550a75be6ae64f35564c539b722c11a181c3d750aadc3',16,'main','strength','strength','strength','pull','lats,biceps,upper-back','bilateral','sagittal',1,'cable-v,external-cable','low','medium','low'),
  ('ends','1320','cable rope crossover seated row','720dcd6c5067231ab2479318a371e3684fe3754c4efde28a31ca27eae8fd2e6a',16,'main','strength','strength','strength','pull','upper-back,rear-delts,biceps','bilateral','sagittal',1,'cable-rope,external-cable','low','medium','low'),
  ('swap','0214','cable seated one arm alternate row','c1857c5d006dc5b89f84a621359a1a0c19424791f85c85ed1da3978ef932ae11',16,'main','strength','strength','strength','pull,brace','lats,upper-back,biceps,core','alternating','sagittal',1,'cable-handle,external-cable,flat-bench','low','medium','low'),
  ('kayak','2464','cable thibaudeau kayak row','f56de6020c25ceb755637b41421f7ff76f15524b299b09208b9aaa697a847f2b',18,'main','strength','strength','strength','pull,hinge','lats,upper-back,biceps,core','unilateral','sagittal',1,'cable-handle,external-cable','low','high','low'),
  ('incline','1318','cable incline bench row','cf8b82f35d6b2b34c2bded8e28b81179946a0e503b2662df0d568683656d72c8',16,'main','strength','strength','strength','pull','upper-back,lats,biceps','bilateral','sagittal',1,'cable-bar,external-cable,external-incline-bench','low','medium','low'),
  ('chest','1322','cable rope extension incline bench row','4c35f3eff6fec9058ec66ab00baee318e24f72b3330b636f521ef097886519e8',16,'main','strength','strength','strength','pull','upper-back,rear-delts,biceps','bilateral','sagittal',1,'cable-rope,external-cable,external-incline-bench','low','medium','low'),
  ('kneel','eZ79rbI','cable kneeling rear delt row (with rope) (male) expanded','291a43afb2c5e2591e9e46154c84a7f75c42b9b2b327eb8e0389461b9a2556b9',18,'main','strength','strength','strength','pull','rear-delts,upper-back,traps,biceps','bilateral','transverse',1,'cable-rope,external-cable,mat','low','high','low'),
  ('single','0193','cable one arm straight back high row (kneeling)','99cf43c36dfa0fd34461b431a6ae5c04230339c6a98aa26c9e9a0c2df6f1e5c5',18,'main','strength','strength','strength','pull,brace','lats,upper-back,biceps,core','unilateral','sagittal',1,'cable-handle,external-cable,mat','low','high','low'),
  ('low','0167','side cable high row (kneeling)','a0e9502d4633441586106081dfab635e149b33234fe8ebb7512ca99915674e11',18,'main','strength','strength','strength','pull,brace','upper-back,lats,biceps,core','bilateral','sagittal',1,'cable-bar,external-cable,mat','low','high','low'),
  ('rear','0202','cable rear delt row (stirrups)','96d60809f1c0a6a3a6db2ca51524fbfe41205039be72997448f2b8e252b17358',18,'main','strength','strength','strength','pull,hinge','rear-delts,upper-back,biceps,core','unilateral','transverse',1,'cable-handle,external-cable','low','high','low'),
  ('both','0203','cable rear delt row (with rope)','89c8d18e51445aabe2ab1d430c09652cbbe41901dc40cab624c63e1ff1252503',18,'main','strength','strength','strength','pull,hinge','rear-delts,upper-back,biceps,core','bilateral','transverse',1,'cable-rope,external-cable','low','high','low'),
  ('squat','Y8dOJlH','cable squat row (with rope attachment) heavy','9b0f41e86a17d828fd0e494be0032c5963e11a7251f0e42e45376e4f4bb75dc6',18,'main','strength','strength','strength','squat,pull','quadriceps,glutes,upper-back,lats,biceps,core','bilateral','sagittal',1,'cable-rope,external-cable','low','high','low'),
  ('turn','0234','cable standing twist row (v-bar)','8d4b7bfa6649edd84648ccfa04ed68413ba7ceca35dcea87468f446f0871c305',18,'main','strength','strength','strength','pull,rotate','upper-back,lats,obliques,biceps','alternating','multiplanar',1,'cable-v,external-cable','low','high','low'),
  ('twist','0244','cable twisting pull','7314a5b0ee6e508e75269a57b3178cba1717b64eddd45f85a445fbd6ff4d089a',18,'main','strength','strength','strength','rotate,pull','obliques,upper-back,lats,biceps','unilateral','multiplanar',1,'cable-handle,external-cable','low','high','low'),
  ('rotate','1319','pointed cable palm rotational row','2d909e0b93d5dee4171a52a6713844b8ed88319d1f773d6f421321c1246e7c88',16,'main','strength','strength','strength','pull','lats,biceps,forearms-grip,upper-back','unilateral','multiplanar',1,'cable-handle,external-cable','low','medium','low'),
  ('upper','1324','cable upper row','fca587f2a481381865c9dca80240d15e4c715c2ba27a62d2232f269249750364',16,'main','strength','strength','strength','pull','upper-back,rear-delts,biceps','bilateral','transverse',1,'cable-bar,external-cable','low','medium','low'),
  ('upright','0246','cable upright row','1b44291a1fb98df1d265444f92d45fc83f3e90070cc52c2f34c039c59439d82d',18,'main','strength','strength','strength','pull','shoulders,traps,biceps','bilateral','frontal',1,'cable-bar,external-cable','low','high','low')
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
  ('bar','de','Latzug zur Brust mit gerader Stange am Kabel','Den Rücken beim Zug von oben einsetzen','Am hohen Kabelzug die Oberschenkel unter dem Polster sichern und die gerade Stange etwas weiter als schulterbreit von oben greifen.','Die Ellenbogen nach unten führen und die Stange vor dem Gesicht bis zur oberen Brust ziehen.','Die Arme langsam wieder öffnen und den Gewichtsblock sanft absetzen.','Den Brustkorb leicht aufrichten und den Rumpf ruhig halten','Nur unter direkter Aufsicht mit sicher erreichbarer Stange üben und bei Schwungholen stoppen','Den Zugweg verkürzen','Die untere Position kurz halten'),
  ('bar','en','Straight-bar cable pulldown to chest','Engage the back while pulling from overhead','Secure the thighs under the high cable station pad and take the straight bar from above just beyond shoulder width.','Draw the elbows down and pull the bar in front of the face to the upper chest.','Open the arms slowly and settle the weight stack gently.','Lift the chest slightly with the torso still','Use direct supervision with the bar safely in reach and stop for swinging','Shorten the pull','Pause at the bottom'),
  ('angled','de','Latzug am Kabel mit abgewinkelten Griffenden','Die Zugrichtung an den schrägen Griffen kontrollieren','Im gesicherten Sitz die schrägen Enden der Latzugstange knapp außerhalb der Schulterbreite umfassen.','Beide Ellenbogen nach unten ziehen und die Stangenmitte vor die Brust führen.','Mit geraden Handgelenken den Zug bremsen und zur hohen Position zurückkehren.','Die Unterarme folgen der Griffausrichtung','Unter direkter Aufsicht bei passender Griffweite üben und bei Handgelenkdruck anhalten','Eine kürzere Stange mit passenden Griffenden wählen lassen','Die Aufwärtsbewegung verzögern'),
  ('angled','en','Cable pulldown with angled bar ends','Control the pull using angled grips','Sit securely and grasp the angled ends of a lat bar just outside shoulder width.','Pull both elbows down bringing the middle of the bar in front of the chest.','Brake the cable with straight wrists and return to the high position.','Align the forearms with the grips','Use direct supervision with suitable grip width and stop for wrist pressure','Have a shorter bar with fitting angled ends installed','Slow the upward movement'),
  ('wide','de','Breiter Kabelzug im Obergriff vor die Brust','Den breiteren Zug bei stabilen Schultern kontrollieren','Die Oberschenkel fest unter dem Polster sichern und die breite Latzugstange bequem außerhalb der Schultern von oben fassen.','Die Stange mit seitlich sinkenden Ellenbogen vor dem Gesicht zur oberen Brust führen.','Die Stange langsam nach oben lassen und vor dem Lösen der Hände das Gewicht sichern.','Die Stange bleibt stets vor dem Kopf','Nur unter direkter Fachaufsicht nach sicherem schulterbreitem Latzug beginnen und bei Schulterklemmen abbrechen','Auf schulterbreiten Obergriff wechseln','Den Rückweg in der Mitte kurz anhalten'),
  ('wide','en','Wide overhand cable pulldown in front of the chest','Control a wider pull with stable shoulders','Secure the thighs under the pad and take a comfortably wide overhand grip on the lat bar.','Lower the elbows out to the sides drawing the bar in front of the face to the upper chest.','Guide the bar slowly upward and secure the weight before letting go.','Keep the bar in front of the head throughout','Require direct expert supervision after a steady shoulder-width pulldown and stop for shoulder pinching','Change to a shoulder-width overhand grip','Pause halfway through the return'),
  ('under','de','Latzug am hohen Kabel mit gerader Stange im Untergriff','Rücken und Bizeps beim Zug vor dem Körper verbinden','Am Sitzgerät die Beinstütze einstellen und die hohe gerade Stange schulterbreit von unten fassen.','Die Ellenbogen vor dem Rumpf nach unten ziehen und die Stange zur oberen Brust bringen.','Den Zug langsam nach oben nachgeben und die Arme vor dem Anschlag stabilisieren.','Die Handflächen zeigen zum Gesicht','Nur unter direkter Aufsicht mit schmerzfreiem Untergriff üben und bei Ellenbogenziehen stoppen','Den unteren Zugweg reduzieren','Die Stange langsamer steigen lassen'),
  ('under','en','Underhand straight-bar high cable pulldown','Combine back and biceps in a front pull','Set the thigh pad at the seated station and grasp the high straight bar from below at shoulder width.','Draw the elbows down in front of the torso bringing the bar to the upper chest.','Yield slowly to the upward pull and steady the arms before the stop.','Face the palms toward the face','Use direct supervision with a comfortable underhand grip and stop for elbow strain','Reduce the lower part of the pull','Let the bar rise more slowly'),
  ('vee','de','Enger Latzug am Kabel mit V-Griff','Mit körpernahen Ellenbogen von oben ziehen','Die Beine unter der Auflage sichern und beide Seiten des hohen V-Griffs mit Handflächen zueinander fassen.','Den Griff mit leicht zurückgeneigtem Oberkörper zur oberen Brust ziehen und die Ellenbogen seitlich anlegen.','Den Griff langsam über dem Brustkorb anheben lassen und die Schultern aktiv führen.','Den Rumpfwinkel konstant halten','Nur unter direkter Aufsicht mit geprüftem Seilweg üben und bei Ausweichen des Kopfes abbrechen','Den Griff früher wenden','Unten einen Atemzug halten'),
  ('vee','en','Close V-handle cable pulldown','Pull down with elbows close to the body','Secure the legs under the pad and hold both sides of the high V handle with palms facing each other.','Lean back slightly and pull to the upper chest with the elbows close to the sides.','Allow the handle to rise slowly above the chest keeping the shoulders active.','Maintain a constant trunk angle','Require direct supervision with a clear cable path and stop if the head has to dodge','Reverse the handle sooner','Hold for one breath at the bottom'),
  ('twin','de','Latzug am Doppelkabel mit zwei Einzelgriffen','Beide Kabel gleichzeitig und gleich weit ziehen','Im Sitz mit gesicherten Oberschenkeln zwei hohe Einzelgriffe auf Schulterbreite mit Handflächen nach vorne nehmen.','Beide Griffe mit gleichem Tempo vor den Schultern bis zur oberen Brust ziehen.','Die Arme gemeinsam wieder öffnen und beide Gewichtsblöcke ruhig abstellen.','Beide Hände bleiben auf derselben Höhe','Nur unter direkter Aufsicht mit gleich eingestellten Kabeln beginnen und bei einseitigem Wegkippen stoppen','Beide Gewichtsblöcke leichter einstellen lassen','Die Griffe unten kurz ausrichten'),
  ('twin','en','Twin high-cable pulldown with separate handles','Pull both cables together over the same distance','Sit with thighs secured holding two high handles at shoulder width with palms forward.','Pull both grips at equal speed in front of the shoulders to the upper chest.','Open the arms together and settle both weight stacks gently.','Keep both hands at the same height','Require direct supervision with equally set cables and stop for one-sided tilt','Have both stacks set lighter','Level the grips briefly at the bottom'),
  ('alternating','de','Wechselseitiger Latzug am Doppelkabel im Sitz','Einen Zugarm bewegen und die Gegenseite stabilisieren','Mit gesicherten Oberschenkeln die zwei hohen Einzelgriffe am Doppelkabel leicht außerhalb der Schultern fassen.','Einen Griff vor die Schulter ziehen und den anderen Arm oben leicht gebeugt lassen.','Den unteren Griff langsam nach oben bringen und aus der ruhigen Mitte die Seite wechseln.','Beide Beckenseiten bleiben auf dem Sitz','Nur unter direkter Aufsicht nach stabilem beidarmigem Zug üben und bei Rumpfdrehung abbrechen','Zunächst beide Griffe gemeinsam führen','Die Rückkehr einer Seite verlangsamen'),
  ('alternating','en','Alternating seated twin-cable pulldown','Move one pulling arm while stabilizing the opposite side','Secure the thighs and grasp the two high independent cable handles just outside the shoulders.','Pull one grip down in front of its shoulder leaving the other arm high and slightly bent.','Bring the lower handle up slowly and change sides from a still center.','Keep both sides of the pelvis on the seat','Use direct supervision after a steady two-arm pull and stop for trunk rotation','Move the handles together first','Slow the return on one side'),
  ('rope','de','Seilzug von oben zu den Rippen im Stand','Mit gebeugten Ellenbogen seitlich nach unten ziehen','Vor dem hohen Kabelzug stabil stehen und die Enden des Seilgriffs mit den Handflächen zueinander nehmen.','Die Ellenbogen beugen und die Seilenden zu beiden Seiten des Brustkorbs ziehen.','Die Arme kontrolliert nach oben strecken und das Seil gespannt halten.','Der Bauch bleibt fest und die Knie weich','Unter direkter Aufsicht nur bei sicherem Stand üben und bei Rücklage stoppen','Mit niedrigerer Griffhöhe beginnen','Die Seilenden unten kurz stabilisieren'),
  ('rope','en','Standing high rope pull to the ribs','Pull down beside the body with bent elbows','Stand firmly facing the high pulley and take the rope ends with palms facing each other.','Bend the elbows pulling the rope ends to either side of the rib cage.','Extend the arms upward under control keeping the cable taut.','Brace the abdomen and keep the knees soft','Use direct supervision with stable footing and stop if leaning back','Begin with a lower grip position','Steady the rope ends at the bottom'),
  ('one','de','Einarmiger Latzug am hohen Kabel im Stand','Eine Seite des Rückens bei stabilem Stand einsetzen','Im sicheren Stand vor der hohen Rolle einen Einzelgriff mit Handfläche nach vorn nehmen und den Arm lang lassen.','Den Ellenbogen zur seitlichen Rippe ziehen und beide Füße fest am Boden lassen.','Den Arm langsam nach oben verlängern und vor dem Seitenwechsel den Griff sichern.','Das Brustbein zeigt zur Rolle','Nur unter direkter Aufsicht mit gut erreichbarem Griff üben und bei seitlichem Ausweichen stoppen','Mit weniger Zug beginnen','Den Ellenbogen kurz neben den Rippen halten'),
  ('one','en','Standing single-arm high cable pulldown','Engage one side of the back while standing steady','Stand securely facing the high pulley taking a single handle with palm forward and the arm long.','Draw the elbow to the side ribs with both feet firmly planted.','Lengthen the arm upward slowly and secure the handle before switching sides.','Keep the breastbone toward the pulley','Require direct supervision with the handle in easy reach and stop for sideways sway','Start with less resistance','Pause with the elbow near the ribs'),
  ('cross','de','Diagonaler Doppelzug von außen zur Mitte am Kabel','Die Arme gegen zwei seitliche Züge nach unten führen','Zwischen zwei schulterhohen Rollen mit leicht gebeugten Knien stehen und die seitlichen Einzelgriffe nehmen.','Beide Arme mit weichen Ellenbogen schräg nach unten vor das Becken führen und die Hände getrennt lassen.','Die Arme langsam wieder öffnen und die Kabel vor den Schultern bremsen.','Die Hände bleiben jeweils auf ihrer Körperseite','Unter direkter Aufsicht mit gleichen Zuggewichten und freier Bahn üben und bei Schulterdruck stoppen','Den seitlichen Startwinkel verringern','Die Rückkehr nach außen verlangsamen'),
  ('cross','en','Diagonal double cable pull toward center','Bring the arms down against two lateral pulls','Stand between shoulder-height pulleys with knees soft and take both side handles.','Sweep both arms diagonally down in front of the pelvis with soft elbows keeping the hands apart.','Reopen slowly braking the cables just ahead of shoulder level.','Keep each hand on its own side of the body','Use direct supervision with equal loads and a clear path and stop for shoulder pressure','Reduce the starting width','Slow the outward return'),
  ('straight','de','Kabelzug mit langen Armen und gerader Stange','Die Stange mit fast festem Ellenbogenwinkel senken','Mit weichen Knien vor dem hohen Kabel leicht vorlehnen und die gerade Stange schulterbreit im Obergriff vor den Schultern halten.','Die Stange mit langen Armen im Bogen an die Oberschenkel führen.','Die Stange kontrolliert bis knapp über Schulterhöhe steigen lassen.','Die Rippen bleiben zum Becken ausgerichtet','Nur unter direkter Aufsicht mit sicherer Übernahme üben und bei Rückenschwung abbrechen','Die Stange tiefer starten lassen','Die Position an den Oberschenkeln kurz halten'),
  ('straight','en','Straight-arm cable pulldown with a straight bar','Lower a bar with an almost fixed elbow angle','Lean slightly forward on soft knees facing the high pulley holding a straight bar in front of the shoulders with hands over it at shoulder width.','Sweep the bar toward the thighs with long arms.','Allow the bar to rise under control to just above shoulder level.','Keep ribs aligned with the pelvis','Require direct supervision with safe pickup and stop for swinging of the back','Start the bar lower','Pause near the thighs'),
  ('long','de','Geradarmiger Seilzug am hohen Kabel bis zur Hüfte','Die Seilenden mit langen Armen zur Hüfte ziehen','Vor der hohen Rolle das Seil mit leicht gebeugten Ellenbogen auf Schulterhöhe halten und die Hüfte etwas zurücknehmen.','Die Hände im Bogen zu den Außenseiten der Oberschenkel führen und das Seil unten leicht öffnen.','Beide Enden langsam auf gleiche Höhe vor den Körper zurückführen.','Der Ellenbogenwinkel bleibt nahezu unverändert','Nur unter direkter Aufsicht mit festem Seilgriff beginnen und bei Griffverlust sofort sichern lassen','Den Bogen verkürzen','Das Seil unten kurz geöffnet halten'),
  ('long','en','Straight-arm high cable rope pull to the hips','Pull the rope ends to the hips with long arms','Face the high pulley holding the rope at shoulder height with elbows soft and hips slightly back.','Sweep the hands to the outside of the thighs spreading the rope ends a little at the bottom.','Return both ends slowly to equal height in front of the body.','Keep the elbow angle nearly unchanged','Require direct supervision with a firm grip and get immediate assistance if the rope slips','Shorten the arc','Pause with the rope open at the bottom'),
  ('seated','de','Rudern im Sitz am tiefen Doppelkabel im Obergriff','Beide Schulterblätter beim Zug nach hinten führen','Mit festen Füßen auf den Stützen beide tiefen Kabelgriffe im Obergriff fassen und den Rücken lang lassen.','Die Griffe Richtung Oberbauch ziehen und die Ellenbogen seitlich am Körper vorbeiführen.','Die Arme nach vorne öffnen und die Kabel dabei gleichmäßig bremsen.','Die Knie bleiben leicht gebeugt','Unter direkter Aufsicht mit sicheren Fußstützen üben und bei Rundung des Rückens stoppen','Den Weg nach vorne begrenzen','Die Griffe kurz am Bauch halten'),
  ('seated','en','Seated overhand low twin-cable row','Draw the shoulder blades back while rowing','Plant the feet on the supports and hold both low cable grips from above with the back long.','Pull toward the upper abdomen bringing the elbows past the sides of the body.','Reach forward with both arms braking the cables evenly.','Keep the knees slightly bent','Use direct supervision with secure footrests and stop if the back rounds','Limit the forward reach','Pause with the grips near the abdomen'),
  ('broad','de','Breites Kabelrudern zur unteren Brust im Sitz','Den oberen Rücken über einen breiteren Zug kräftigen','Die breite Latzugstange am Ruderzug von oben fassen und mit gestützten Füßen aufrecht sitzen.','Die Stange zur unteren Brust führen und die Ellenbogen unter Schulterhöhe nach außen ziehen.','Die Arme langsam wieder öffnen und beide Schultern gleich weit nach vorne lassen.','Der Rumpf bleibt über dem Becken','Nur unter direkter Aufsicht bei bequemer Griffweite üben und bei Schulterhochzug anhalten','Etwas enger greifen','Den Rückweg stärker bremsen'),
  ('broad','en','Wide seated cable row to the lower chest','Strengthen the upper back with a wider pull','Take the wide lat bar from above at the rowing pulley and sit tall with supported feet.','Draw the bar toward the lower chest moving the elbows outward below shoulder height.','Open the arms slowly letting both shoulders travel forward equally.','Keep the trunk over the pelvis','Require direct supervision with a comfortable width and stop for shrugging','Move the hands a little closer','Brake the return more slowly'),
  ('high','de','Hohes Kabelrudern im Sitz mit Untergriff','Die Ellenbogen gegen den hohen Zug nach unten führen','Aufrecht vor der erhöhten Rolle sitzen und die gerade Zugstange schulterbreit mit Handflächen nach oben nehmen.','Die Stange schräg abwärts zum Brustbein ziehen und die Ellenbogen nah am Rumpf lassen.','Die Arme nach vorne oben verlängern und die Stange kontrolliert abbremsen.','Die Handgelenke bleiben gerade','Unter direkter Aufsicht mit passender Rollenhöhe üben und bei Unterarmziehen abbrechen','Eine niedrigere Zugbahn wählen lassen','Den Zug am Brustbein kurz halten'),
  ('high','en','Seated high cable row with underhand grip','Draw the elbows down against a high cable','Sit upright facing a raised pulley and grasp the straight bar at shoulder width with palms up.','Pull diagonally down toward the breastbone keeping the elbows near the trunk.','Reach forward and up braking the bar under control.','Keep the wrists straight','Use direct supervision with the pulley height fitted and stop for forearm strain','Have the pulley set lower','Pause with the bar near the sternum'),
  ('narrow','de','Hohes Kabelrudern mit V-Griff im Sitz','Den engen Griff zur Rumpfmitte ziehen','Vor dem hohen Ruderzug mit aufgestellten Füßen sitzen und den V-Griff mit beiden Händen parallel fassen.','Die Ellenbogen eng nach hinten unten führen und den Griff zur unteren Brust ziehen.','Dem Kabel langsam nach vorne oben folgen und den Rumpf stabil halten.','Beide Schulterblätter bewegen sich gleichzeitig','Nur unter direkter Aufsicht nach sicherer Griffübernahme üben und bei Rücklage stoppen','Mit kürzerem Zug beginnen','Den V-Griff langsamer zurückführen'),
  ('narrow','en','High seated cable row with V handle','Draw a close handle toward the midline','Sit facing the high rowing pulley with feet planted and take the V handle with both palms inward.','Bring the elbows close down and back drawing the grip toward the lower chest.','Follow the cable forward and up slowly with the torso steady.','Move both shoulder blades together','Require direct supervision with a safe grip pickup and stop for backward lean','Begin with a shorter pull','Return the V handle more slowly'),
  ('ends','de','Rudern im Sitz mit geteiltem Seilgriff am Kabel','Die Seilenden neben die Rippen ziehen','Mit aufgestellten Füßen am Ruderzug sitzen und je ein Ende des Seilgriffs mit Daumen oben umfassen.','Beide Hände Richtung Brust führen und die Enden knapp neben dem Rumpf auseinanderziehen.','Die Hände parallel nach vorne führen und die Gewichte ohne Aufprall absetzen.','Die Ellenbogen bleiben unter den Schultern','Unter direkter Aufsicht nur bei sicherem Seilgriff üben und bei nachlassender Handspannung stoppen','Die Seilenden weniger weit trennen','Die Endposition kurz sichern'),
  ('ends','en','Seated cable row with split rope ends','Pull the rope ends beside the ribs','Sit with feet supported at the rowing pulley taking one rope end per hand with thumbs up.','Pull both hands toward the chest spreading the ends just outside the trunk.','Reach forward with hands parallel and settle the weights quietly.','Keep elbows below the shoulders','Use direct supervision with a secure rope grip and stop if the hands start slipping','Separate the ends less','Hold the end position briefly'),
  ('swap','de','Kabelrudern im Wechsel auf der Flachbank','Abwechselnd mit einem Arm ohne Mitdrehen ziehen','Auf einer gesicherten Flachbank vor dem tiefen Kabel sitzen und den Einzelgriff mit einer Hand fassen.','Den Ellenbogen an den Rippen vorbeiziehen und die freie Hand auf dem Oberschenkel ablegen.','Den Griff langsam zurückführen und erst bei entlastetem Kabel zur anderen Hand wechseln.','Das Becken bleibt gerade auf der Bank','Unter direkter Aufsicht mit sicherem Handwechsel üben und bei Rutschen der Bank abbrechen','Nur eine Seite pro Durchgang üben','Die Rückkehr vor dem Wechsel verlängern'),
  ('swap','en','Alternating single-handle cable row on a flat bench','Alternate arms without turning the body','Sit on a secured flat bench facing the low pulley and take the single handle in one hand.','Pull the elbow past the ribs resting the free hand on the thigh.','Guide the handle back slowly and change hands only after unloading the cable.','Keep the pelvis square on the bench','Use direct supervision with a safe hand change and stop if the bench shifts','Work one side per set','Take longer to return before switching'),
  ('kayak','de','Einarmiges Rudern in Vorlage am tiefen Kabel im Sitz','Einseitig aus stabiler Hüftbeugung ziehen','Im Sitz am tiefen Block den Rumpf aus den Hüften leicht vorneigen und einen Einzelgriff vor dem Knie fassen.','Die Hand seitlich zum Becken ziehen und die Schulter dabei vom Ohr wegführen.','Den Arm langsam nach vorne strecken und erst nach dem Satz die Seite wechseln.','Den Rücken in der Vorlage lang halten','Nur unter direkter Aufsicht nach stabilem Hüftknick üben und bei Rundung abbrechen','Mit aufrechtem Rumpf rudern','Die Hand kurz an der Hüfte halten'),
  ('kayak','en','Single-arm hinged seated low cable row','Pull on one side from a stable hip hinge','Sit at the low pulley leaning forward slightly from the hips and take a single grip in front of the knee.','Draw the hand beside the hip keeping the shoulder away from the ear.','Extend the arm slowly forward and change sides only after the set.','Maintain a long back in the forward lean','Require direct supervision after a steady hinge and stop if the spine rounds','Row upright','Pause with the hand at the hip'),
  ('incline','de','Kabelrudern mit gerader Stange an der Schrägbank','Den Rücken beim Rudern mit Brustauflage kräftigen','Die Schrägbank zum tiefen Kabel ausrichten und mit aufliegender Brust die gerade Stange von oben fassen.','Die Stange zum unteren Rand des Brustpolsters ziehen und die Ellenbogen nach hinten führen.','Die Arme langsam nach vorne unten verlängern und die Brust auf der Bank lassen.','Die Stange bleibt frei von der Bank','Unter direkter Aufsicht nur mit gesicherter Bank und freiem Zugweg üben und bei Kontakt mit dem Rahmen stoppen','Den Zugweg verkleinern','Am hinteren Punkt kurz halten'),
  ('incline','en','Straight-bar incline bench cable row','Strengthen the back while rowing with chest support','Align the incline bench toward the low pulley and support the chest taking the straight bar from above.','Draw the bar toward the lower edge of the chest pad driving the elbows back.','Lengthen the arms forward and down slowly keeping chest contact.','Keep the bar clear of the bench','Use direct supervision with secured bench and clear cable path and stop for frame contact','Shorten the pull','Pause at the back'),
  ('chest','de','Seilrudern an der Schrägbank zum oberen Brustkorb','Die hinteren Schultern beim höheren Zug mitnehmen','Mit Bruststütze auf der Schrägbank vor dem tiefen Kabel sitzen und beide Seilenden im Neutralgriff nehmen.','Die Hände neben die obere Brust ziehen und die Ellenbogen leicht nach außen führen.','Die Seilenden schräg nach vorne unten begleiten und den Kontakt zum Polster halten.','Den Nacken lang lassen','Nur unter direkter Aufsicht mit fester Bank und freier Seilbahn üben und bei Schulterdruck abbrechen','Zur unteren Brust ziehen','Die Rückkehr verlangsamen'),
  ('chest','en','Incline bench cable rope row to the upper chest','Engage the rear shoulders on a higher row','Sit with chest supported on an incline bench facing the low cable and take both rope ends with palms inward.','Draw the hands beside the upper chest moving elbows slightly out.','Follow the rope ends forward and down maintaining pad contact.','Keep the neck long','Require direct supervision with a fixed bench and clear rope path and stop for shoulder pressure','Pull toward the lower chest','Slow the return'),
  ('kneel','de','Seilrudern im hohen Kniestand am tiefen Kabel','Den hinteren Schulterbereich bei ruhigem Becken belasten','Auf einer rutschfesten Matte vor der tiefen Rolle aufrecht knien und die Seilenden mit Daumen oben fassen.','Die Hände zur Brust ziehen und die Ellenbogen unter Schulterhöhe nach außen führen.','Die Arme nach vorne unten strecken und das Becken über den Knien halten.','Der Bauch bleibt aktiv','Nur unter direkter Aufsicht mit schmerzfreiem Kniestand üben und bei Gleichgewichtsverlust abbrechen','Im sicheren Sitz rudern','Die Seilenden an der Brust kurz halten'),
  ('kneel','en','Tall-kneeling low cable rope row','Work the rear shoulders with a steady pelvis','Kneel tall on a nonslip mat facing the low pulley and take the rope ends with thumbs up.','Pull the hands toward the chest taking the elbows out below shoulder height.','Lengthen the arms forward and down keeping the pelvis over the knees.','Keep the abdomen active','Use direct supervision with comfortable kneeling and stop for loss of balance','Row from stable sitting','Pause with the rope ends near the chest'),
  ('single','de','Einarmiges Kabelrudern im hohen Kniestand','Mit einem Arm gegen den Zug stabil bleiben','Auf einer Matte vor der Rolle in Brusthöhe aufrecht knien und den Einzelgriff mit einer Hand nehmen.','Den Ellenbogen nach hinten führen und den Griff an die seitlichen Rippen ziehen.','Den Arm langsam nach vorne führen und vor dem Seitenwechsel den Zug entlasten.','Die freie Hand ruht an der Hüfte','Nur unter direkter Aufsicht nach stabilem Kniestand üben und bei Rumpfdrehung stoppen','Im Sitz mit gestützten Füßen ziehen','Den Griff an den Rippen kurz halten'),
  ('single','en','Single-arm cable row in tall kneeling','Stay stable against a one-sided pull','Kneel tall on a mat facing a chest-height pulley and take the handle in one hand.','Move the elbow back drawing the grip toward the side ribs.','Reach slowly forward and unload the cable before switching sides.','Rest the free hand on the hip','Require direct supervision after steady kneeling and stop for trunk rotation','Row seated with feet supported','Pause with the handle beside the ribs'),
  ('low','de','Rudern mit der Kabelstange im Fersensitz','Den Rücken beim Zug zum Oberbauch kräftigen','Auf einer Matte bequem im Fersensitz vor der erhöhten Rolle sitzen und die Stange schulterbreit im Obergriff nehmen.','Die gerade Stange schräg nach unten zum Oberbauch ziehen und die Ellenbogen am Körper vorbeiführen.','Die Arme kontrolliert nach vorne oben verlängern und die Schultern unten halten.','Das Gewicht bleibt gleichmäßig auf beiden Seiten','Nur unter direkter Aufsicht bei angenehmem Fersensitz üben und bei Kniedruck aufhören','Auf einen normalen Sitz wechseln','Die Rückkehr verlangsamen'),
  ('low','en','Heel-sitting straight-bar cable row','Strengthen the back while pulling to the upper abdomen','Sit comfortably on the heels on a mat facing a raised pulley and take the straight bar from above at shoulder width.','Draw the bar diagonally down toward the upper abdomen moving the elbows past the body.','Reach forward and up slowly with the shoulders low.','Keep weight evenly shared between sides','Use direct supervision with comfortable heel sitting and stop for knee pressure','Switch to regular sitting','Slow the return'),
  ('rear','de','Einarmiger Zug zur hinteren Schulter am tiefen Kabel','Die hintere Schulter in leichter Vorlage einsetzen','Im Schrittstand vor der tiefen Rolle aus der Hüfte vorbeugen und den Einzelgriff mit Handfläche nach unten greifen.','Den Ellenbogen schräg nach hinten außen führen und die Hand seitlich zur Brust ziehen.','Den Griff langsam zur Rolle führen und vor dem Wechsel den Stand neu einrichten.','Die Schultern bleiben zur Rolle ausgerichtet','Nur unter direkter Aufsicht mit stabiler Vorlage beginnen und bei Aufdrehen abbrechen','Den Ellenbogen körpernäher führen','Den hinteren Punkt kurz halten'),
  ('rear','en','Single-arm low cable rear shoulder row','Engage the rear shoulder in a slight hinge','Stagger the feet facing the low pulley and hinge at the hips taking the single grip palm down.','Drive the elbow diagonally back and out drawing the hand beside the chest.','Guide the grip slowly toward the pulley and reset the stance before changing sides.','Keep the shoulders square to the pulley','Require direct supervision with a steady hinge and stop if twisting open','Keep the elbow closer','Hold the back position briefly'),
  ('both','de','Seilrudern in Vorlage für die hinteren Schultern am Kabel','Die Arme bei gebeugter Hüfte nach hinten führen','Mit weichen Knien vor dem tiefen Block vorbeugen und beide Seilenden mit Handflächen zueinander halten.','Den Seilgriff zur Brust ziehen und die Ellenbogen seitlich bis knapp unter die Schulterlinie anheben.','Die Hände langsam nach vorne unten führen und den Hüftwinkel beibehalten.','Die Brust bleibt offen und der Nacken lang','Nur unter direkter Aufsicht mit sicherem Hüftknick üben und bei Rückenrundung stoppen','Aufrechter mit höherer Rolle ziehen','Den Rückweg der Hände verlängern'),
  ('both','en','Bent-over cable rope row for rear shoulders','Drive the arms back with the hips hinged','Hinge on soft knees facing the low pulley and hold the rope ends with palms inward.','Row the rope toward the chest taking the elbows out just below the shoulder line.','Guide the hands forward and down slowly maintaining the hip angle.','Keep the chest open and the neck long','Use direct supervision with a steady hinge and stop for spinal rounding','Row more upright with the pulley higher','Lengthen the return of the hands'),
  ('squat','de','Flache Kniebeuge mit Seilrudern am Kabel','Beinspannung halten und den Rücken einsetzen','Schulterbreit vor dem hüfthohen Kabel stehen und das Seil mit langen Armen fassen.','Mit belasteten Fersen eine flache Kniebeuge halten und beide Seilenden zum Bauch ziehen.','Die Arme zuerst wieder öffnen und dann über beide Füße aufstehen.','Die Knie folgen den Fußspitzen','Nur unter direkter Aufsicht nach getrennt geübter Kniebeuge und Ruderbewegung beginnen und bei Vorlage durch Zug stoppen','Zunächst im Stand ziehen','Die flache Beuge etwas länger halten'),
  ('squat','en','Shallow squat with cable rope row','Maintain leg tension while engaging the back','Stand shoulder width facing a hip-height cable and take the rope with long arms.','Hold a shallow squat with heels grounded and row both rope ends to the abdomen.','First extend the arms again and then stand up through both feet.','Track knees toward toes','Require direct supervision after separate squat and row practice and stop if pulled forward','Row standing first','Hold the shallow squat slightly longer'),
  ('turn','de','Rudern im Stand mit kleiner Drehung am Kabel und V-Griff','Eine kurze Brustkorbdrehung in den Zug einbauen','Vor der brusthohen Rolle mit weichen Knien stehen und den V-Griff mit beiden Händen fassen.','Den Griff zur Brust ziehen und den Brustkorb wenige Grad zu einer Seite drehen.','Zur Mitte zurückdrehen und die Arme vor dem Richtungswechsel kontrolliert öffnen.','Die Knie bleiben in Richtung der Füße ausgerichtet','Nur unter direkter Aufsicht mit leichter Last und sicherem geradem Zug beginnen und bei Rückenzug abbrechen','Ohne Drehung rudern','Die Mitte vor dem Wechsel kurz halten'),
  ('turn','en','Standing V-handle cable row with small rotation','Add a small rib cage turn to the row','Stand on soft knees facing the chest-high pulley and take the V grip in both hands.','Row to the chest and rotate the rib cage a few degrees toward one side.','Return to center and reach forward under control before changing direction.','Keep the knees in line with the feet','Use direct supervision with a light load after steady straight rows and stop for back strain','Row without turning','Pause in the middle before switching'),
  ('twist','de','Einarmiger Kabelzug mit kleiner Drehung vom tiefen Block','Die schräge Bauchmuskulatur beim einseitigen Zug einsetzen','Mit schulterbreitem Stand zum tiefen Block ausrichten und einen Einzelgriff vor dem Körper nehmen.','Die Hand zur seitlichen Taille ziehen und den Brustkorb leicht zur Zughand mitdrehen.','Die Mitte wiederfinden und den Griff vor dem Handwechsel kontrolliert ablegen.','Die Bewegung bleibt klein und fließend','Nur unter direkter Aufsicht mit kontrolliertem einarmigem Zug üben und bei Rückendruck anhalten','Den Brustkorb frontal lassen','Langsamer zur Mitte zurückkehren'),
  ('twist','en','Single-arm low cable pull with a small turn','Engage the obliques while pulling on one side','Stand shoulder width facing the low pulley and take one grip in front of the body.','Pull the hand beside the waist turning the chest slightly toward the working hand.','Return to center and park the grip under control before changing hands.','Keep the movement small and smooth','Require direct supervision after a controlled single-arm pull and stop for back pressure','Keep the chest facing forward','Return to center more slowly'),
  ('rotate','de','Einarmiges Kabelrudern mit Unterarmdrehung im Stand','Zug und Drehung des Unterarms koordinieren','Im Stand den drehbaren Einzelgriff am hüfthohen Kabel mit Handfläche nach unten fassen.','Den Griff zur Taille ziehen und dabei die Handfläche bequem nach oben drehen.','Den Arm langsam öffnen und die Handfläche beim Zurückführen wieder zum Boden drehen.','Der Ellenbogen bleibt nah am Körper','Nur unter direkter Aufsicht mit frei drehendem Griff üben und bei Handgelenkdruck stoppen','Nur bis zum neutralen Griff drehen','Die Drehung beim Rückweg verlangsamen'),
  ('rotate','en','Standing single-arm cable row with forearm rotation','Coordinate a row with forearm rotation','Stand holding a swiveling single grip at a waist-high cable with palm down.','Pull toward the waist rotating the palm comfortably upward.','Reach forward slowly turning the palm back toward the floor on the return.','Keep the elbow close to the body','Use direct supervision with a freely turning grip and stop for wrist pressure','Rotate only to neutral','Slow the rotation on the return'),
  ('upper','de','Hohes Rudern im Stand mit gerader Kabelstange','Den oberen Rücken im waagerechten Zug kräftigen','Aufrecht vor der brusthohen Rolle stehen und die gerade Stange etwas weiter als schulterbreit von oben greifen.','Die Stange zur oberen Brust ziehen und die Ellenbogen unter Schulterhöhe nach außen führen.','Die Arme langsam wieder öffnen und die Stange in Brusthöhe halten.','Beide Füße bleiben fest am Boden','Unter direkter Aufsicht mit sicherem Stand üben und bei Zurücklehnen abbrechen','Die Stange zur Brustmitte ziehen','Die Schulterblätter kurz zusammenhalten'),
  ('upper','en','Standing high cable row with a straight bar','Strengthen the upper back in a horizontal row','Stand upright facing the chest-high pulley and take the straight bar overhand slightly wider than shoulder width.','Draw the bar toward the upper chest moving elbows out below shoulder height.','Reach forward slowly keeping the bar at chest height.','Keep both feet firmly planted','Require direct supervision with a stable stance and stop for backward lean','Draw the bar to mid chest','Hold the shoulder blades together briefly'),
  ('upright','de','Kurzer aufrechter Zug mit Stange am tiefen Kabel','Die Schultern im kurzen Aufwärtszug belasten','Aufrecht vor der tiefen Rolle stehen und die gerade Stange im breiten Obergriff vor den Oberschenkeln halten.','Die Stange dicht vor dem Körper nur zum Oberbauch ziehen und die Ellenbogen deutlich unter Schulterhöhe lassen.','Mit langen Handgelenken die Stange langsam zu den Oberschenkeln zurückführen.','Die Schultern bleiben weg von den Ohren','Nur unter direkter Fachaufsicht bei freier Schulterbewegung üben und bei Einklemmen sofort anhalten','Nur bis zur Taille ziehen','Das Absenken verlangsamen'),
  ('upright','en','Short upright straight-bar low cable row','Load the shoulders in a short upward row','Stand tall facing the low pulley holding a straight bar with a wide overhand grip in front of the thighs.','Pull close to the body only to the upper abdomen keeping elbows well below shoulder height.','With straight wrists lower the bar slowly back to the thighs.','Keep shoulders away from the ears','Require direct expert supervision with free shoulder motion and stop immediately for pinching','Pull only to the waist','Slow the descent')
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
SELECT p.id,q.id,IF(q.seed_key='cable-handle' AND p.laterality IN ('bilateral','alternating') AND p.code NOT IN ('swap','twist','turn','rotate'),2,1)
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
  ('named/hazel/bar-v1.png','6344beeba9348e5a43b84cb9ed0ad655bea3909668c8afe300b791e7456d1fe3',2172,724,'cable pulldown','0198','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9b6d8574-9721-44d5-b513-6c7dda719c63

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Latzug zur Brust mit gerader Stange am Kabel
Summary: Den Rücken beim Zug von oben einsetzen
Purpose: Den Rücken beim Zug von oben einsetzen
Setup: Am hohen Kabelzug die Oberschenkel unter dem Polster sichern und die gerade Stange etwas weiter als schulterbreit von oben greifen.
Starting position: Am hohen Kabelzug die Oberschenkel unter dem Polster sichern und die gerade Stange etwas weiter als schulterbreit von oben greifen.
Ordered execution: 1. Am hohen Kabelzug die Oberschenkel unter dem Polster sichern und die gerade Stange etwas weiter als schulterbreit von oben greifen.
2. Die Ellenbogen nach unten führen und die Stange vor dem Gesicht bis zur oberen Brust ziehen.
3. Die Arme langsam wieder öffnen und den Gewichtsblock sanft absetzen.
Finish and reset: Die Arme langsam wieder öffnen und den Gewichtsblock sanft absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Brustkorb leicht aufrichten und den Rumpf ruhig halten; Nur unter direkter Aufsicht mit sicher erreichbarer Stange üben und bei Schwungholen stoppen
Quality criteria: Den Brustkorb leicht aufrichten und den Rumpf ruhig halten. Nur unter direkter Aufsicht mit sicher erreichbarer Stange üben und bei Schwungholen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Brustkorb leicht aufrichten und den Rumpf ruhig halten. Den Zugweg verkürzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit sicher erreichbarer Stange üben und bei Schwungholen stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit sicher erreichbarer Stange üben und bei Schwungholen stoppen.
Fallback: Den Zugweg verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Straight-bar cable pulldown to chest
Summary: Engage the back while pulling from overhead
Purpose: Engage the back while pulling from overhead
Setup: Secure the thighs under the high cable station pad and take the straight bar from above just beyond shoulder width.
Starting position: Secure the thighs under the high cable station pad and take the straight bar from above just beyond shoulder width.
Ordered execution: 1. Secure the thighs under the high cable station pad and take the straight bar from above just beyond shoulder width.
2. Draw the elbows down and pull the bar in front of the face to the upper chest.
3. Open the arms slowly and settle the weight stack gently.
Finish and reset: Open the arms slowly and settle the weight stack gently.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Lift the chest slightly with the torso still; Use direct supervision with the bar safely in reach and stop for swinging
Quality criteria: Lift the chest slightly with the torso still. Use direct supervision with the bar safely in reach and stop for swinging.
Common mistakes and corrections: Control is lost. → Lift the chest slightly with the torso still. Shorten the pull.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with the bar safely in reach and stop for swinging.
Prerequisites: Understand the stop signal. Use direct supervision with the bar safely in reach and stop for swinging.
Fallback: Shorten the pull
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated facing a cable tower, thigh pad, straight bar hangs on one taut overhead cable. Pull to upper chest in front of face then up.'),
  ('named/hazel/angled-v1.png','001a4aee0a5bcacb2357104f293474a06ae0550581d4398f5ff3e0aec086a547',2172,724,'cable pulldown (pro lat bar)','0197','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1839dc35-6dc0-4af1-b61f-15c1f2bd1000

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Breite Latzugstange / Wide lat pulldown bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Latzug am Kabel mit abgewinkelten Griffenden
Summary: Die Zugrichtung an den schrägen Griffen kontrollieren
Purpose: Die Zugrichtung an den schrägen Griffen kontrollieren
Setup: Im gesicherten Sitz die schrägen Enden der Latzugstange knapp außerhalb der Schulterbreite umfassen.
Starting position: Im gesicherten Sitz die schrägen Enden der Latzugstange knapp außerhalb der Schulterbreite umfassen.
Ordered execution: 1. Im gesicherten Sitz die schrägen Enden der Latzugstange knapp außerhalb der Schulterbreite umfassen.
2. Beide Ellenbogen nach unten ziehen und die Stangenmitte vor die Brust führen.
3. Mit geraden Handgelenken den Zug bremsen und zur hohen Position zurückkehren.
Finish and reset: Mit geraden Handgelenken den Zug bremsen und zur hohen Position zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme folgen der Griffausrichtung; Unter direkter Aufsicht bei passender Griffweite üben und bei Handgelenkdruck anhalten
Quality criteria: Die Unterarme folgen der Griffausrichtung. Unter direkter Aufsicht bei passender Griffweite üben und bei Handgelenkdruck anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme folgen der Griffausrichtung. Eine kürzere Stange mit passenden Griffenden wählen lassen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht bei passender Griffweite üben und bei Handgelenkdruck anhalten.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht bei passender Griffweite üben und bei Handgelenkdruck anhalten.
Fallback: Eine kürzere Stange mit passenden Griffenden wählen lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Cable pulldown with angled bar ends
Summary: Control the pull using angled grips
Purpose: Control the pull using angled grips
Setup: Sit securely and grasp the angled ends of a lat bar just outside shoulder width.
Starting position: Sit securely and grasp the angled ends of a lat bar just outside shoulder width.
Ordered execution: 1. Sit securely and grasp the angled ends of a lat bar just outside shoulder width.
2. Pull both elbows down bringing the middle of the bar in front of the chest.
3. Brake the cable with straight wrists and return to the high position.
Finish and reset: Brake the cable with straight wrists and return to the high position.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Align the forearms with the grips; Use direct supervision with suitable grip width and stop for wrist pressure
Quality criteria: Align the forearms with the grips. Use direct supervision with suitable grip width and stop for wrist pressure.
Common mistakes and corrections: Control is lost. → Align the forearms with the grips. Have a shorter bar with fitting angled ends installed.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with suitable grip width and stop for wrist pressure.
Prerequisites: Understand the stop signal. Use direct supervision with suitable grip width and stop for wrist pressure.
Fallback: Have a shorter bar with fitting angled ends installed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated thigh pad facing cable machine. Long pulldown bar with angled ends and single central high cable. Pull down in front of face to chest then up.'),
  ('named/hazel/wide-v1.png','f4901f2e7546850b72fc7f3deaf00785ca0e219b3791b894ed9f6e27c5d6c308',2172,724,'cable wide grip rear pulldown behind neck','1325','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9139b30f-2316-40c8-9fdc-1b0b4912c74e

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Breite Latzugstange / Wide lat pulldown bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Breiter Kabelzug im Obergriff vor die Brust
Summary: Den breiteren Zug bei stabilen Schultern kontrollieren
Purpose: Den breiteren Zug bei stabilen Schultern kontrollieren
Setup: Die Oberschenkel fest unter dem Polster sichern und die breite Latzugstange bequem außerhalb der Schultern von oben fassen.
Starting position: Die Oberschenkel fest unter dem Polster sichern und die breite Latzugstange bequem außerhalb der Schultern von oben fassen.
Ordered execution: 1. Die Oberschenkel fest unter dem Polster sichern und die breite Latzugstange bequem außerhalb der Schultern von oben fassen.
2. Die Stange mit seitlich sinkenden Ellenbogen vor dem Gesicht zur oberen Brust führen.
3. Die Stange langsam nach oben lassen und vor dem Lösen der Hände das Gewicht sichern.
Finish and reset: Die Stange langsam nach oben lassen und vor dem Lösen der Hände das Gewicht sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stange bleibt stets vor dem Kopf; Nur unter direkter Fachaufsicht nach sicherem schulterbreitem Latzug beginnen und bei Schulterklemmen abbrechen
Quality criteria: Die Stange bleibt stets vor dem Kopf. Nur unter direkter Fachaufsicht nach sicherem schulterbreitem Latzug beginnen und bei Schulterklemmen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stange bleibt stets vor dem Kopf. Auf schulterbreiten Obergriff wechseln.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Fachaufsicht nach sicherem schulterbreitem Latzug beginnen und bei Schulterklemmen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Fachaufsicht nach sicherem schulterbreitem Latzug beginnen und bei Schulterklemmen abbrechen.
Fallback: Auf schulterbreiten Obergriff wechseln
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide overhand cable pulldown in front of the chest
Summary: Control a wider pull with stable shoulders
Purpose: Control a wider pull with stable shoulders
Setup: Secure the thighs under the pad and take a comfortably wide overhand grip on the lat bar.
Starting position: Secure the thighs under the pad and take a comfortably wide overhand grip on the lat bar.
Ordered execution: 1. Secure the thighs under the pad and take a comfortably wide overhand grip on the lat bar.
2. Lower the elbows out to the sides drawing the bar in front of the face to the upper chest.
3. Guide the bar slowly upward and secure the weight before letting go.
Finish and reset: Guide the bar slowly upward and secure the weight before letting go.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bar in front of the head throughout; Require direct expert supervision after a steady shoulder-width pulldown and stop for shoulder pinching
Quality criteria: Keep the bar in front of the head throughout. Require direct expert supervision after a steady shoulder-width pulldown and stop for shoulder pinching.
Common mistakes and corrections: Control is lost. → Keep the bar in front of the head throughout. Change to a shoulder-width overhand grip.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct expert supervision after a steady shoulder-width pulldown and stop for shoulder pinching.
Prerequisites: Understand the stop signal. Require direct expert supervision after a steady shoulder-width pulldown and stop for shoulder pinching.
Fallback: Change to a shoulder-width overhand grip
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view, wide hands over long lat bar attached in center to overhead cable. Seated under thigh pad, bar overhead then in front of upper chest then overhead.'),
  ('named/hazel/under-v1.png','96eda9bc05318090dbd387bcb243755c0acc0717f8fa0bf7cd47f99e32a889eb',2172,724,'cable underhand pulldown','0245','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 39e7b809-ca2b-4889-ab3f-ff7372663baf

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Latzug am hohen Kabel mit gerader Stange im Untergriff
Summary: Rücken und Bizeps beim Zug vor dem Körper verbinden
Purpose: Rücken und Bizeps beim Zug vor dem Körper verbinden
Setup: Am Sitzgerät die Beinstütze einstellen und die hohe gerade Stange schulterbreit von unten fassen.
Starting position: Am Sitzgerät die Beinstütze einstellen und die hohe gerade Stange schulterbreit von unten fassen.
Ordered execution: 1. Am Sitzgerät die Beinstütze einstellen und die hohe gerade Stange schulterbreit von unten fassen.
2. Die Ellenbogen vor dem Rumpf nach unten ziehen und die Stange zur oberen Brust bringen.
3. Den Zug langsam nach oben nachgeben und die Arme vor dem Anschlag stabilisieren.
Finish and reset: Den Zug langsam nach oben nachgeben und die Arme vor dem Anschlag stabilisieren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handflächen zeigen zum Gesicht; Nur unter direkter Aufsicht mit schmerzfreiem Untergriff üben und bei Ellenbogenziehen stoppen
Quality criteria: Die Handflächen zeigen zum Gesicht. Nur unter direkter Aufsicht mit schmerzfreiem Untergriff üben und bei Ellenbogenziehen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handflächen zeigen zum Gesicht. Den unteren Zugweg reduzieren.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit schmerzfreiem Untergriff üben und bei Ellenbogenziehen stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit schmerzfreiem Untergriff üben und bei Ellenbogenziehen stoppen.
Fallback: Den unteren Zugweg reduzieren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Underhand straight-bar high cable pulldown
Summary: Combine back and biceps in a front pull
Purpose: Combine back and biceps in a front pull
Setup: Set the thigh pad at the seated station and grasp the high straight bar from below at shoulder width.
Starting position: Set the thigh pad at the seated station and grasp the high straight bar from below at shoulder width.
Ordered execution: 1. Set the thigh pad at the seated station and grasp the high straight bar from below at shoulder width.
2. Draw the elbows down in front of the torso bringing the bar to the upper chest.
3. Yield slowly to the upward pull and steady the arms before the stop.
Finish and reset: Yield slowly to the upward pull and steady the arms before the stop.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Face the palms toward the face; Use direct supervision with a comfortable underhand grip and stop for elbow strain
Quality criteria: Face the palms toward the face. Use direct supervision with a comfortable underhand grip and stop for elbow strain.
Common mistakes and corrections: Control is lost. → Face the palms toward the face. Reduce the lower part of the pull.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with a comfortable underhand grip and stop for elbow strain.
Prerequisites: Understand the stop signal. Use direct supervision with a comfortable underhand grip and stop for elbow strain.
Fallback: Reduce the lower part of the pull
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated facing cable tower, overhead cable straight bar with palms toward face, pull in front to upper chest then up.'),
  ('named/hazel/vee-v1.png','502b86833f31cf35c5420098d6c940eaaf99d8f6395caf7541881ca58526d976',2172,724,'cable lateral pulldown with v-bar','2616','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0840d2cd-6466-45b7-8236-474d0c73fef4

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: V-Griff für Kabelzug / Cable V handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Enger Latzug am Kabel mit V-Griff
Summary: Mit körpernahen Ellenbogen von oben ziehen
Purpose: Mit körpernahen Ellenbogen von oben ziehen
Setup: Die Beine unter der Auflage sichern und beide Seiten des hohen V-Griffs mit Handflächen zueinander fassen.
Starting position: Die Beine unter der Auflage sichern und beide Seiten des hohen V-Griffs mit Handflächen zueinander fassen.
Ordered execution: 1. Die Beine unter der Auflage sichern und beide Seiten des hohen V-Griffs mit Handflächen zueinander fassen.
2. Den Griff mit leicht zurückgeneigtem Oberkörper zur oberen Brust ziehen und die Ellenbogen seitlich anlegen.
3. Den Griff langsam über dem Brustkorb anheben lassen und die Schultern aktiv führen.
Finish and reset: Den Griff langsam über dem Brustkorb anheben lassen und die Schultern aktiv führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rumpfwinkel konstant halten; Nur unter direkter Aufsicht mit geprüftem Seilweg üben und bei Ausweichen des Kopfes abbrechen
Quality criteria: Den Rumpfwinkel konstant halten. Nur unter direkter Aufsicht mit geprüftem Seilweg üben und bei Ausweichen des Kopfes abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rumpfwinkel konstant halten. Den Griff früher wenden.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit geprüftem Seilweg üben und bei Ausweichen des Kopfes abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit geprüftem Seilweg üben und bei Ausweichen des Kopfes abbrechen.
Fallback: Den Griff früher wenden
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close V-handle cable pulldown
Summary: Pull down with elbows close to the body
Purpose: Pull down with elbows close to the body
Setup: Secure the legs under the pad and hold both sides of the high V handle with palms facing each other.
Starting position: Secure the legs under the pad and hold both sides of the high V handle with palms facing each other.
Ordered execution: 1. Secure the legs under the pad and hold both sides of the high V handle with palms facing each other.
2. Lean back slightly and pull to the upper chest with the elbows close to the sides.
3. Allow the handle to rise slowly above the chest keeping the shoulders active.
Finish and reset: Allow the handle to rise slowly above the chest keeping the shoulders active.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain a constant trunk angle; Require direct supervision with a clear cable path and stop if the head has to dodge
Quality criteria: Maintain a constant trunk angle. Require direct supervision with a clear cable path and stop if the head has to dodge.
Common mistakes and corrections: Control is lost. → Maintain a constant trunk angle. Reverse the handle sooner.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with a clear cable path and stop if the head has to dodge.
Prerequisites: Understand the stop signal. Require direct supervision with a clear cable path and stop if the head has to dodge.
Fallback: Reverse the handle sooner
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated knees under pads, one cable to close V grip overhead, pull to upper chest and return.'),
  ('named/hazel/twin-v1.png','2445b1dccfd99b79f1e60e1194cc64c88e5eda818e7cbac9abaf8b4499c69ae4',2146,732,'twin handle parallel grip lat pulldown','0818','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3ee99c25-cc10-40b4-b12c-0ed975ccde57

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Latzug am Doppelkabel mit zwei Einzelgriffen
Summary: Beide Kabel gleichzeitig und gleich weit ziehen
Purpose: Beide Kabel gleichzeitig und gleich weit ziehen
Setup: Im Sitz mit gesicherten Oberschenkeln zwei hohe Einzelgriffe auf Schulterbreite mit Handflächen nach vorne nehmen.
Starting position: Im Sitz mit gesicherten Oberschenkeln zwei hohe Einzelgriffe auf Schulterbreite mit Handflächen nach vorne nehmen.
Ordered execution: 1. Im Sitz mit gesicherten Oberschenkeln zwei hohe Einzelgriffe auf Schulterbreite mit Handflächen nach vorne nehmen.
2. Beide Griffe mit gleichem Tempo vor den Schultern bis zur oberen Brust ziehen.
3. Die Arme gemeinsam wieder öffnen und beide Gewichtsblöcke ruhig abstellen.
Finish and reset: Die Arme gemeinsam wieder öffnen und beide Gewichtsblöcke ruhig abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Hände bleiben auf derselben Höhe; Nur unter direkter Aufsicht mit gleich eingestellten Kabeln beginnen und bei einseitigem Wegkippen stoppen
Quality criteria: Beide Hände bleiben auf derselben Höhe. Nur unter direkter Aufsicht mit gleich eingestellten Kabeln beginnen und bei einseitigem Wegkippen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Hände bleiben auf derselben Höhe. Beide Gewichtsblöcke leichter einstellen lassen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit gleich eingestellten Kabeln beginnen und bei einseitigem Wegkippen stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit gleich eingestellten Kabeln beginnen und bei einseitigem Wegkippen stoppen.
Fallback: Beide Gewichtsblöcke leichter einstellen lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Twin high-cable pulldown with separate handles
Summary: Pull both cables together over the same distance
Purpose: Pull both cables together over the same distance
Setup: Sit with thighs secured holding two high handles at shoulder width with palms forward.
Starting position: Sit with thighs secured holding two high handles at shoulder width with palms forward.
Ordered execution: 1. Sit with thighs secured holding two high handles at shoulder width with palms forward.
2. Pull both grips at equal speed in front of the shoulders to the upper chest.
3. Open the arms together and settle both weight stacks gently.
Finish and reset: Open the arms together and settle both weight stacks gently.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both hands at the same height; Require direct supervision with equally set cables and stop for one-sided tilt
Quality criteria: Keep both hands at the same height. Require direct supervision with equally set cables and stop for one-sided tilt.
Common mistakes and corrections: Control is lost. → Keep both hands at the same height. Have both stacks set lighter.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with equally set cables and stop for one-sided tilt.
Prerequisites: Understand the stop signal. Require direct supervision with equally set cables and stop for one-sided tilt.
Fallback: Have both stacks set lighter
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated between two high pulleys, separate single handles. Pull both hands from high to chest and return.'),
  ('named/hazel/alternating-v1.png','9995fa1154b9a330ebf906c33ecec1ca4cf224d6502e5e9f323c152b892130fc',2172,724,'alternate lateral pulldown','0007','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 23013e96-f588-4501-aa81-147dcef2399b

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Wechselseitiger Latzug am Doppelkabel im Sitz
Summary: Einen Zugarm bewegen und die Gegenseite stabilisieren
Purpose: Einen Zugarm bewegen und die Gegenseite stabilisieren
Setup: Mit gesicherten Oberschenkeln die zwei hohen Einzelgriffe am Doppelkabel leicht außerhalb der Schultern fassen.
Starting position: Mit gesicherten Oberschenkeln die zwei hohen Einzelgriffe am Doppelkabel leicht außerhalb der Schultern fassen.
Ordered execution: 1. Mit gesicherten Oberschenkeln die zwei hohen Einzelgriffe am Doppelkabel leicht außerhalb der Schultern fassen.
2. Einen Griff vor die Schulter ziehen und den anderen Arm oben leicht gebeugt lassen.
3. Den unteren Griff langsam nach oben bringen und aus der ruhigen Mitte die Seite wechseln.
Finish and reset: Den unteren Griff langsam nach oben bringen und aus der ruhigen Mitte die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Beckenseiten bleiben auf dem Sitz; Nur unter direkter Aufsicht nach stabilem beidarmigem Zug üben und bei Rumpfdrehung abbrechen
Quality criteria: Beide Beckenseiten bleiben auf dem Sitz. Nur unter direkter Aufsicht nach stabilem beidarmigem Zug üben und bei Rumpfdrehung abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Beckenseiten bleiben auf dem Sitz. Zunächst beide Griffe gemeinsam führen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem beidarmigem Zug üben und bei Rumpfdrehung abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem beidarmigem Zug üben und bei Rumpfdrehung abbrechen.
Fallback: Zunächst beide Griffe gemeinsam führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating seated twin-cable pulldown
Summary: Move one pulling arm while stabilizing the opposite side
Purpose: Move one pulling arm while stabilizing the opposite side
Setup: Secure the thighs and grasp the two high independent cable handles just outside the shoulders.
Starting position: Secure the thighs and grasp the two high independent cable handles just outside the shoulders.
Ordered execution: 1. Secure the thighs and grasp the two high independent cable handles just outside the shoulders.
2. Pull one grip down in front of its shoulder leaving the other arm high and slightly bent.
3. Bring the lower handle up slowly and change sides from a still center.
Finish and reset: Bring the lower handle up slowly and change sides from a still center.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both sides of the pelvis on the seat; Use direct supervision after a steady two-arm pull and stop for trunk rotation
Quality criteria: Keep both sides of the pelvis on the seat. Use direct supervision after a steady two-arm pull and stop for trunk rotation.
Common mistakes and corrections: Control is lost. → Keep both sides of the pelvis on the seat. Move the handles together first.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision after a steady two-arm pull and stop for trunk rotation.
Prerequisites: Understand the stop signal. Use direct supervision after a steady two-arm pull and stop for trunk rotation.
Fallback: Move the handles together first
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated between dual towers. Left hand stays high. Only right arm pulls its handle to shoulder then returns overhead.'),
  ('named/hazel/rope-v1.png','465d263e20055113c623d94b7bf763fe5c00aebcf61d671ff9fb7e8ff752815b',2172,724,'cable lateral pulldown (with rope attachment) core','nFHk9fU','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 00396699-670d-41ec-9a97-335484dbc9a2

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Seilzug von oben zu den Rippen im Stand
Summary: Mit gebeugten Ellenbogen seitlich nach unten ziehen
Purpose: Mit gebeugten Ellenbogen seitlich nach unten ziehen
Setup: Vor dem hohen Kabelzug stabil stehen und die Enden des Seilgriffs mit den Handflächen zueinander nehmen.
Starting position: Vor dem hohen Kabelzug stabil stehen und die Enden des Seilgriffs mit den Handflächen zueinander nehmen.
Ordered execution: 1. Vor dem hohen Kabelzug stabil stehen und die Enden des Seilgriffs mit den Handflächen zueinander nehmen.
2. Die Ellenbogen beugen und die Seilenden zu beiden Seiten des Brustkorbs ziehen.
3. Die Arme kontrolliert nach oben strecken und das Seil gespannt halten.
Finish and reset: Die Arme kontrolliert nach oben strecken und das Seil gespannt halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Bauch bleibt fest und die Knie weich; Unter direkter Aufsicht nur bei sicherem Stand üben und bei Rücklage stoppen
Quality criteria: Der Bauch bleibt fest und die Knie weich. Unter direkter Aufsicht nur bei sicherem Stand üben und bei Rücklage stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Bauch bleibt fest und die Knie weich. Mit niedrigerer Griffhöhe beginnen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nur bei sicherem Stand üben und bei Rücklage stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nur bei sicherem Stand üben und bei Rücklage stoppen.
Fallback: Mit niedrigerer Griffhöhe beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing high rope pull to the ribs
Summary: Pull down beside the body with bent elbows
Purpose: Pull down beside the body with bent elbows
Setup: Stand firmly facing the high pulley and take the rope ends with palms facing each other.
Starting position: Stand firmly facing the high pulley and take the rope ends with palms facing each other.
Ordered execution: 1. Stand firmly facing the high pulley and take the rope ends with palms facing each other.
2. Bend the elbows pulling the rope ends to either side of the rib cage.
3. Extend the arms upward under control keeping the cable taut.
Finish and reset: Extend the arms upward under control keeping the cable taut.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Brace the abdomen and keep the knees soft; Use direct supervision with stable footing and stop if leaning back
Quality criteria: Brace the abdomen and keep the knees soft. Use direct supervision with stable footing and stop if leaning back.
Common mistakes and corrections: Control is lost. → Brace the abdomen and keep the knees soft. Begin with a lower grip position.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with stable footing and stop if leaning back.
Prerequisites: Understand the stop signal. Use direct supervision with stable footing and stop if leaning back.
Fallback: Begin with a lower grip position
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing facing high pulley rope attachment. Arms high, bend elbows bringing rope ends to ribs then reach upward.'),
  ('named/hazel/one-v2.png','c5972e81144a8740d52f1fbbe652ee9eeecef865c3e3de49efd32af2d70e6a49',2172,724,'cable one arm pulldown','3563','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: dabae21f-e309-40f8-9d62-5aa30e1d23d7

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Einarmiger Latzug am hohen Kabel im Stand
Summary: Eine Seite des Rückens bei stabilem Stand einsetzen
Purpose: Eine Seite des Rückens bei stabilem Stand einsetzen
Setup: Im sicheren Stand vor der hohen Rolle einen Einzelgriff mit Handfläche nach vorn nehmen und den Arm lang lassen.
Starting position: Im sicheren Stand vor der hohen Rolle einen Einzelgriff mit Handfläche nach vorn nehmen und den Arm lang lassen.
Ordered execution: 1. Im sicheren Stand vor der hohen Rolle einen Einzelgriff mit Handfläche nach vorn nehmen und den Arm lang lassen.
2. Den Ellenbogen zur seitlichen Rippe ziehen und beide Füße fest am Boden lassen.
3. Den Arm langsam nach oben verlängern und vor dem Seitenwechsel den Griff sichern.
Finish and reset: Den Arm langsam nach oben verlängern und vor dem Seitenwechsel den Griff sichern.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Brustbein zeigt zur Rolle; Nur unter direkter Aufsicht mit gut erreichbarem Griff üben und bei seitlichem Ausweichen stoppen
Quality criteria: Das Brustbein zeigt zur Rolle. Nur unter direkter Aufsicht mit gut erreichbarem Griff üben und bei seitlichem Ausweichen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Brustbein zeigt zur Rolle. Mit weniger Zug beginnen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit gut erreichbarem Griff üben und bei seitlichem Ausweichen stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit gut erreichbarem Griff üben und bei seitlichem Ausweichen stoppen.
Fallback: Mit weniger Zug beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing single-arm high cable pulldown
Summary: Engage one side of the back while standing steady
Purpose: Engage one side of the back while standing steady
Setup: Stand securely facing the high pulley taking a single handle with palm forward and the arm long.
Starting position: Stand securely facing the high pulley taking a single handle with palm forward and the arm long.
Ordered execution: 1. Stand securely facing the high pulley taking a single handle with palm forward and the arm long.
2. Draw the elbow to the side ribs with both feet firmly planted.
3. Lengthen the arm upward slowly and secure the handle before switching sides.
Finish and reset: Lengthen the arm upward slowly and secure the handle before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the breastbone toward the pulley; Require direct supervision with the handle in easy reach and stop for sideways sway
Quality criteria: Keep the breastbone toward the pulley. Require direct supervision with the handle in easy reach and stop for sideways sway.
Common mistakes and corrections: Control is lost. → Keep the breastbone toward the pulley. Start with less resistance.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with the handle in easy reach and stop for sideways sway.
Prerequisites: Understand the stop signal. Require direct supervision with the handle in easy reach and stop for sideways sway.
Fallback: Start with less resistance
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Right side profile, standing, right hand only on high cable grip. Pull elbow to side and return overhead. Use three-quarter front view. Athlete''s right hand holds the single cable in all three panels, appearing on viewer''s LEFT throughout, right elbow bends in step 2. Left hand on the hip, clearly visible on viewer''s RIGHT in ALL panels. Keep both arms visible.'),
  ('named/hazel/cross-v1.png','1f48ff5778bfcf187651168288c6f0d32718fd3f68bf2ea98836bf7c7e231c59',2172,724,'cable cross-over lateral pulldown','0153','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0aa786da-f500-439f-843f-ce4180c9f604

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Brust / Chest, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Diagonaler Doppelzug von außen zur Mitte am Kabel
Summary: Die Arme gegen zwei seitliche Züge nach unten führen
Purpose: Die Arme gegen zwei seitliche Züge nach unten führen
Setup: Zwischen zwei schulterhohen Rollen mit leicht gebeugten Knien stehen und die seitlichen Einzelgriffe nehmen.
Starting position: Zwischen zwei schulterhohen Rollen mit leicht gebeugten Knien stehen und die seitlichen Einzelgriffe nehmen.
Ordered execution: 1. Zwischen zwei schulterhohen Rollen mit leicht gebeugten Knien stehen und die seitlichen Einzelgriffe nehmen.
2. Beide Arme mit weichen Ellenbogen schräg nach unten vor das Becken führen und die Hände getrennt lassen.
3. Die Arme langsam wieder öffnen und die Kabel vor den Schultern bremsen.
Finish and reset: Die Arme langsam wieder öffnen und die Kabel vor den Schultern bremsen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände bleiben jeweils auf ihrer Körperseite; Unter direkter Aufsicht mit gleichen Zuggewichten und freier Bahn üben und bei Schulterdruck stoppen
Quality criteria: Die Hände bleiben jeweils auf ihrer Körperseite. Unter direkter Aufsicht mit gleichen Zuggewichten und freier Bahn üben und bei Schulterdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände bleiben jeweils auf ihrer Körperseite. Den seitlichen Startwinkel verringern.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit gleichen Zuggewichten und freier Bahn üben und bei Schulterdruck stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit gleichen Zuggewichten und freier Bahn üben und bei Schulterdruck stoppen.
Fallback: Den seitlichen Startwinkel verringern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Diagonal double cable pull toward center
Summary: Bring the arms down against two lateral pulls
Purpose: Bring the arms down against two lateral pulls
Setup: Stand between shoulder-height pulleys with knees soft and take both side handles.
Starting position: Stand between shoulder-height pulleys with knees soft and take both side handles.
Ordered execution: 1. Stand between shoulder-height pulleys with knees soft and take both side handles.
2. Sweep both arms diagonally down in front of the pelvis with soft elbows keeping the hands apart.
3. Reopen slowly braking the cables just ahead of shoulder level.
Finish and reset: Reopen slowly braking the cables just ahead of shoulder level.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep each hand on its own side of the body; Use direct supervision with equal loads and a clear path and stop for shoulder pressure
Quality criteria: Keep each hand on its own side of the body. Use direct supervision with equal loads and a clear path and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep each hand on its own side of the body. Reduce the starting width.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with equal loads and a clear path and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Use direct supervision with equal loads and a clear path and stop for shoulder pressure.
Fallback: Reduce the starting width
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view standing between two shoulder-height pulleys. Arms wide, draw both handles down to hips in front without crossing, return.'),
  ('named/hazel/straight-v1.png','85e26ffbcf5c0417defb948be8a91ee778c471b1f9aaf9f740c9a62a9768af04',2172,724,'cable straight arm pulldown','0238','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: dbbd2ff4-b795-4a7f-a0db-833ca9390bc5

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Ziehen / Pull

German exercise reference
Name: Kabelzug mit langen Armen und gerader Stange
Summary: Die Stange mit fast festem Ellenbogenwinkel senken
Purpose: Die Stange mit fast festem Ellenbogenwinkel senken
Setup: Mit weichen Knien vor dem hohen Kabel leicht vorlehnen und die gerade Stange schulterbreit im Obergriff vor den Schultern halten.
Starting position: Mit weichen Knien vor dem hohen Kabel leicht vorlehnen und die gerade Stange schulterbreit im Obergriff vor den Schultern halten.
Ordered execution: 1. Mit weichen Knien vor dem hohen Kabel leicht vorlehnen und die gerade Stange schulterbreit im Obergriff vor den Schultern halten.
2. Die Stange mit langen Armen im Bogen an die Oberschenkel führen.
3. Die Stange kontrolliert bis knapp über Schulterhöhe steigen lassen.
Finish and reset: Die Stange kontrolliert bis knapp über Schulterhöhe steigen lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen bleiben zum Becken ausgerichtet; Nur unter direkter Aufsicht mit sicherer Übernahme üben und bei Rückenschwung abbrechen
Quality criteria: Die Rippen bleiben zum Becken ausgerichtet. Nur unter direkter Aufsicht mit sicherer Übernahme üben und bei Rückenschwung abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen bleiben zum Becken ausgerichtet. Die Stange tiefer starten lassen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit sicherer Übernahme üben und bei Rückenschwung abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit sicherer Übernahme üben und bei Rückenschwung abbrechen.
Fallback: Die Stange tiefer starten lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Straight-arm cable pulldown with a straight bar
Summary: Lower a bar with an almost fixed elbow angle
Purpose: Lower a bar with an almost fixed elbow angle
Setup: Lean slightly forward on soft knees facing the high pulley holding a straight bar in front of the shoulders with hands over it at shoulder width.
Starting position: Lean slightly forward on soft knees facing the high pulley holding a straight bar in front of the shoulders with hands over it at shoulder width.
Ordered execution: 1. Lean slightly forward on soft knees facing the high pulley holding a straight bar in front of the shoulders with hands over it at shoulder width.
2. Sweep the bar toward the thighs with long arms.
3. Allow the bar to rise under control to just above shoulder level.
Finish and reset: Allow the bar to rise under control to just above shoulder level.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs aligned with the pelvis; Require direct supervision with safe pickup and stop for swinging of the back
Quality criteria: Keep ribs aligned with the pelvis. Require direct supervision with safe pickup and stop for swinging of the back.
Common mistakes and corrections: Control is lost. → Keep ribs aligned with the pelvis. Start the bar lower.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with safe pickup and stop for swinging of the back.
Prerequisites: Understand the stop signal. Require direct supervision with safe pickup and stop for swinging of the back.
Fallback: Start the bar lower
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view slight hip hinge. Straight bar with taut high cable moves from shoulder height to thighs and back with long arms.'),
  ('named/hazel/long-v1.png','510e97aa1c28495bcad9fc9a995368eae4e4b6b3b481e2e3c128a4d8ae189ff7',2172,724,'cable straight arm pulldown (with rope)','0237','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e04685e7-395d-4032-93d0-a85ea486f546

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Ziehen / Pull

German exercise reference
Name: Geradarmiger Seilzug am hohen Kabel bis zur Hüfte
Summary: Die Seilenden mit langen Armen zur Hüfte ziehen
Purpose: Die Seilenden mit langen Armen zur Hüfte ziehen
Setup: Vor der hohen Rolle das Seil mit leicht gebeugten Ellenbogen auf Schulterhöhe halten und die Hüfte etwas zurücknehmen.
Starting position: Vor der hohen Rolle das Seil mit leicht gebeugten Ellenbogen auf Schulterhöhe halten und die Hüfte etwas zurücknehmen.
Ordered execution: 1. Vor der hohen Rolle das Seil mit leicht gebeugten Ellenbogen auf Schulterhöhe halten und die Hüfte etwas zurücknehmen.
2. Die Hände im Bogen zu den Außenseiten der Oberschenkel führen und das Seil unten leicht öffnen.
3. Beide Enden langsam auf gleiche Höhe vor den Körper zurückführen.
Finish and reset: Beide Enden langsam auf gleiche Höhe vor den Körper zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Ellenbogenwinkel bleibt nahezu unverändert; Nur unter direkter Aufsicht mit festem Seilgriff beginnen und bei Griffverlust sofort sichern lassen
Quality criteria: Der Ellenbogenwinkel bleibt nahezu unverändert. Nur unter direkter Aufsicht mit festem Seilgriff beginnen und bei Griffverlust sofort sichern lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Ellenbogenwinkel bleibt nahezu unverändert. Den Bogen verkürzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit festem Seilgriff beginnen und bei Griffverlust sofort sichern lassen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit festem Seilgriff beginnen und bei Griffverlust sofort sichern lassen.
Fallback: Den Bogen verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Straight-arm high cable rope pull to the hips
Summary: Pull the rope ends to the hips with long arms
Purpose: Pull the rope ends to the hips with long arms
Setup: Face the high pulley holding the rope at shoulder height with elbows soft and hips slightly back.
Starting position: Face the high pulley holding the rope at shoulder height with elbows soft and hips slightly back.
Ordered execution: 1. Face the high pulley holding the rope at shoulder height with elbows soft and hips slightly back.
2. Sweep the hands to the outside of the thighs spreading the rope ends a little at the bottom.
3. Return both ends slowly to equal height in front of the body.
Finish and reset: Return both ends slowly to equal height in front of the body.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbow angle nearly unchanged; Require direct supervision with a firm grip and get immediate assistance if the rope slips
Quality criteria: Keep the elbow angle nearly unchanged. Require direct supervision with a firm grip and get immediate assistance if the rope slips.
Common mistakes and corrections: Control is lost. → Keep the elbow angle nearly unchanged. Shorten the arc.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with a firm grip and get immediate assistance if the rope slips.
Prerequisites: Understand the stop signal. Require direct supervision with a firm grip and get immediate assistance if the rope slips.
Fallback: Shorten the arc
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing slightly hinged with long arms. Two ends of short rope attached to single high cable at shoulder level. Sweep to hips then back.'),
  ('named/hazel/seated-v1.png','88534044fd16c2d64f59c52c3da0a66e1de3b414411f02d36f373735dddf4463',2172,724,'cable straight back seated row','0239','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3acc4d26-6b8b-433d-96be-7c6982f1468d

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 2), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Latissimus / Lats

Movement patterns: Ziehen / Pull

German exercise reference
Name: Rudern im Sitz am tiefen Doppelkabel im Obergriff
Summary: Beide Schulterblätter beim Zug nach hinten führen
Purpose: Beide Schulterblätter beim Zug nach hinten führen
Setup: Mit festen Füßen auf den Stützen beide tiefen Kabelgriffe im Obergriff fassen und den Rücken lang lassen.
Starting position: Mit festen Füßen auf den Stützen beide tiefen Kabelgriffe im Obergriff fassen und den Rücken lang lassen.
Ordered execution: 1. Mit festen Füßen auf den Stützen beide tiefen Kabelgriffe im Obergriff fassen und den Rücken lang lassen.
2. Die Griffe Richtung Oberbauch ziehen und die Ellenbogen seitlich am Körper vorbeiführen.
3. Die Arme nach vorne öffnen und die Kabel dabei gleichmäßig bremsen.
Finish and reset: Die Arme nach vorne öffnen und die Kabel dabei gleichmäßig bremsen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie bleiben leicht gebeugt; Unter direkter Aufsicht mit sicheren Fußstützen üben und bei Rundung des Rückens stoppen
Quality criteria: Die Knie bleiben leicht gebeugt. Unter direkter Aufsicht mit sicheren Fußstützen üben und bei Rundung des Rückens stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie bleiben leicht gebeugt. Den Weg nach vorne begrenzen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit sicheren Fußstützen üben und bei Rundung des Rückens stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit sicheren Fußstützen üben und bei Rundung des Rückens stoppen.
Fallback: Den Weg nach vorne begrenzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated overhand low twin-cable row
Summary: Draw the shoulder blades back while rowing
Purpose: Draw the shoulder blades back while rowing
Setup: Plant the feet on the supports and hold both low cable grips from above with the back long.
Starting position: Plant the feet on the supports and hold both low cable grips from above with the back long.
Ordered execution: 1. Plant the feet on the supports and hold both low cable grips from above with the back long.
2. Pull toward the upper abdomen bringing the elbows past the sides of the body.
3. Reach forward with both arms braking the cables evenly.
Finish and reset: Reach forward with both arms braking the cables evenly.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knees slightly bent; Use direct supervision with secure footrests and stop if the back rounds
Quality criteria: Keep the knees slightly bent. Use direct supervision with secure footrests and stop if the back rounds.
Common mistakes and corrections: Control is lost. → Keep the knees slightly bent. Limit the forward reach.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with secure footrests and stop if the back rounds.
Prerequisites: Understand the stop signal. Use direct supervision with secure footrests and stop if the back rounds.
Fallback: Limit the forward reach
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit facing two low pulleys holding handles palms down, row both to stomach then reach.'),
  ('named/hazel/broad-v1.png','b9c5e1aba8edb83bff07cee532b77889106e31dae0cda3999c1967a9ccb47da7',2149,732,'cable seated wide-grip row','0159','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 35120e72-d650-484a-bee0-dd998e86f5e0

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Breite Latzugstange / Wide lat pulldown bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Latissimus / Lats, secondary: Hintere Schulter / Rear Deltoids

Movement patterns: Ziehen / Pull

German exercise reference
Name: Breites Kabelrudern zur unteren Brust im Sitz
Summary: Den oberen Rücken über einen breiteren Zug kräftigen
Purpose: Den oberen Rücken über einen breiteren Zug kräftigen
Setup: Die breite Latzugstange am Ruderzug von oben fassen und mit gestützten Füßen aufrecht sitzen.
Starting position: Die breite Latzugstange am Ruderzug von oben fassen und mit gestützten Füßen aufrecht sitzen.
Ordered execution: 1. Die breite Latzugstange am Ruderzug von oben fassen und mit gestützten Füßen aufrecht sitzen.
2. Die Stange zur unteren Brust führen und die Ellenbogen unter Schulterhöhe nach außen ziehen.
3. Die Arme langsam wieder öffnen und beide Schultern gleich weit nach vorne lassen.
Finish and reset: Die Arme langsam wieder öffnen und beide Schultern gleich weit nach vorne lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Rumpf bleibt über dem Becken; Nur unter direkter Aufsicht bei bequemer Griffweite üben und bei Schulterhochzug anhalten
Quality criteria: Der Rumpf bleibt über dem Becken. Nur unter direkter Aufsicht bei bequemer Griffweite üben und bei Schulterhochzug anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Der Rumpf bleibt über dem Becken. Etwas enger greifen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht bei bequemer Griffweite üben und bei Schulterhochzug anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht bei bequemer Griffweite üben und bei Schulterhochzug anhalten.
Fallback: Etwas enger greifen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide seated cable row to the lower chest
Summary: Strengthen the upper back with a wider pull
Purpose: Strengthen the upper back with a wider pull
Setup: Take the wide lat bar from above at the rowing pulley and sit tall with supported feet.
Starting position: Take the wide lat bar from above at the rowing pulley and sit tall with supported feet.
Ordered execution: 1. Take the wide lat bar from above at the rowing pulley and sit tall with supported feet.
2. Draw the bar toward the lower chest moving the elbows outward below shoulder height.
3. Open the arms slowly letting both shoulders travel forward equally.
Finish and reset: Open the arms slowly letting both shoulders travel forward equally.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the trunk over the pelvis; Require direct supervision with a comfortable width and stop for shrugging
Quality criteria: Keep the trunk over the pelvis. Require direct supervision with a comfortable width and stop for shrugging.
Common mistakes and corrections: Control is lost. → Keep the trunk over the pelvis. Move the hands a little closer.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with a comfortable width and stop for shrugging.
Prerequisites: Understand the stop signal. Require direct supervision with a comfortable width and stop for shrugging.
Fallback: Move the hands a little closer
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated wide hands on wide bar attached to low cable, row toward lower chest elbows open then release.'),
  ('named/hazel/high-v1.png','8af7d3f6d5945f354364a44016a4aa68d22e5091ece9ec764a0f6c80019befb4',2172,724,'cable reverse-grip straight back seated high row','0208','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 50b8ab50-3817-4c78-b771-9191d2a4201f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Hohes Kabelrudern im Sitz mit Untergriff
Summary: Die Ellenbogen gegen den hohen Zug nach unten führen
Purpose: Die Ellenbogen gegen den hohen Zug nach unten führen
Setup: Aufrecht vor der erhöhten Rolle sitzen und die gerade Zugstange schulterbreit mit Handflächen nach oben nehmen.
Starting position: Aufrecht vor der erhöhten Rolle sitzen und die gerade Zugstange schulterbreit mit Handflächen nach oben nehmen.
Ordered execution: 1. Aufrecht vor der erhöhten Rolle sitzen und die gerade Zugstange schulterbreit mit Handflächen nach oben nehmen.
2. Die Stange schräg abwärts zum Brustbein ziehen und die Ellenbogen nah am Rumpf lassen.
3. Die Arme nach vorne oben verlängern und die Stange kontrolliert abbremsen.
Finish and reset: Die Arme nach vorne oben verlängern und die Stange kontrolliert abbremsen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Handgelenke bleiben gerade; Unter direkter Aufsicht mit passender Rollenhöhe üben und bei Unterarmziehen abbrechen
Quality criteria: Die Handgelenke bleiben gerade. Unter direkter Aufsicht mit passender Rollenhöhe üben und bei Unterarmziehen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Handgelenke bleiben gerade. Eine niedrigere Zugbahn wählen lassen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit passender Rollenhöhe üben und bei Unterarmziehen abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit passender Rollenhöhe üben und bei Unterarmziehen abbrechen.
Fallback: Eine niedrigere Zugbahn wählen lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated high cable row with underhand grip
Summary: Draw the elbows down against a high cable
Purpose: Draw the elbows down against a high cable
Setup: Sit upright facing a raised pulley and grasp the straight bar at shoulder width with palms up.
Starting position: Sit upright facing a raised pulley and grasp the straight bar at shoulder width with palms up.
Ordered execution: 1. Sit upright facing a raised pulley and grasp the straight bar at shoulder width with palms up.
2. Pull diagonally down toward the breastbone keeping the elbows near the trunk.
3. Reach forward and up braking the bar under control.
Finish and reset: Reach forward and up braking the bar under control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrists straight; Use direct supervision with the pulley height fitted and stop for forearm strain
Quality criteria: Keep the wrists straight. Use direct supervision with the pulley height fitted and stop for forearm strain.
Common mistakes and corrections: Control is lost. → Keep the wrists straight. Have the pulley set lower.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with the pulley height fitted and stop for forearm strain.
Prerequisites: Understand the stop signal. Use direct supervision with the pulley height fitted and stop for forearm strain.
Fallback: Have the pulley set lower
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated facing a slightly raised forward cable, hands palms up on straight bar. Row down toward chest then reach.'),
  ('named/hazel/narrow-v1.png','46a1a7431f0cc97953c6118c44dedf3713754699c3cacbb1c6b706f3dc283bba',2172,724,'cable seated high row (v-bar)','0213','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7b80d2d5-61c8-4ba9-b5f4-41f330a2ff8e

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: V-Griff für Kabelzug / Cable V handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Hohes Kabelrudern mit V-Griff im Sitz
Summary: Den engen Griff zur Rumpfmitte ziehen
Purpose: Den engen Griff zur Rumpfmitte ziehen
Setup: Vor dem hohen Ruderzug mit aufgestellten Füßen sitzen und den V-Griff mit beiden Händen parallel fassen.
Starting position: Vor dem hohen Ruderzug mit aufgestellten Füßen sitzen und den V-Griff mit beiden Händen parallel fassen.
Ordered execution: 1. Vor dem hohen Ruderzug mit aufgestellten Füßen sitzen und den V-Griff mit beiden Händen parallel fassen.
2. Die Ellenbogen eng nach hinten unten führen und den Griff zur unteren Brust ziehen.
3. Dem Kabel langsam nach vorne oben folgen und den Rumpf stabil halten.
Finish and reset: Dem Kabel langsam nach vorne oben folgen und den Rumpf stabil halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Schulterblätter bewegen sich gleichzeitig; Nur unter direkter Aufsicht nach sicherer Griffübernahme üben und bei Rücklage stoppen
Quality criteria: Beide Schulterblätter bewegen sich gleichzeitig. Nur unter direkter Aufsicht nach sicherer Griffübernahme üben und bei Rücklage stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Schulterblätter bewegen sich gleichzeitig. Mit kürzerem Zug beginnen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach sicherer Griffübernahme üben und bei Rücklage stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach sicherer Griffübernahme üben und bei Rücklage stoppen.
Fallback: Mit kürzerem Zug beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: High seated cable row with V handle
Summary: Draw a close handle toward the midline
Purpose: Draw a close handle toward the midline
Setup: Sit facing the high rowing pulley with feet planted and take the V handle with both palms inward.
Starting position: Sit facing the high rowing pulley with feet planted and take the V handle with both palms inward.
Ordered execution: 1. Sit facing the high rowing pulley with feet planted and take the V handle with both palms inward.
2. Bring the elbows close down and back drawing the grip toward the lower chest.
3. Follow the cable forward and up slowly with the torso steady.
Finish and reset: Follow the cable forward and up slowly with the torso steady.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Move both shoulder blades together; Require direct supervision with a safe grip pickup and stop for backward lean
Quality criteria: Move both shoulder blades together. Require direct supervision with a safe grip pickup and stop for backward lean.
Common mistakes and corrections: Control is lost. → Move both shoulder blades together. Begin with a shorter pull.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with a safe grip pickup and stop for backward lean.
Prerequisites: Understand the stop signal. Require direct supervision with a safe grip pickup and stop for backward lean.
Fallback: Begin with a shorter pull
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Sit facing high rowing cable at head height, pull close V handle toward lower chest then reach.'),
  ('named/hazel/ends-v1.png','12234a532053f43e36a907624d8eab52096e333f9a6a98d337bd568c8783286e',2172,724,'cable rope crossover seated row','1320','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3e7bfeb9-a701-4188-b8c9-a953265904db

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Hintere Schulter / Rear Deltoids

Movement patterns: Ziehen / Pull

German exercise reference
Name: Rudern im Sitz mit geteiltem Seilgriff am Kabel
Summary: Die Seilenden neben die Rippen ziehen
Purpose: Die Seilenden neben die Rippen ziehen
Setup: Mit aufgestellten Füßen am Ruderzug sitzen und je ein Ende des Seilgriffs mit Daumen oben umfassen.
Starting position: Mit aufgestellten Füßen am Ruderzug sitzen und je ein Ende des Seilgriffs mit Daumen oben umfassen.
Ordered execution: 1. Mit aufgestellten Füßen am Ruderzug sitzen und je ein Ende des Seilgriffs mit Daumen oben umfassen.
2. Beide Hände Richtung Brust führen und die Enden knapp neben dem Rumpf auseinanderziehen.
3. Die Hände parallel nach vorne führen und die Gewichte ohne Aufprall absetzen.
Finish and reset: Die Hände parallel nach vorne führen und die Gewichte ohne Aufprall absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen bleiben unter den Schultern; Unter direkter Aufsicht nur bei sicherem Seilgriff üben und bei nachlassender Handspannung stoppen
Quality criteria: Die Ellenbogen bleiben unter den Schultern. Unter direkter Aufsicht nur bei sicherem Seilgriff üben und bei nachlassender Handspannung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen bleiben unter den Schultern. Die Seilenden weniger weit trennen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nur bei sicherem Seilgriff üben und bei nachlassender Handspannung stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nur bei sicherem Seilgriff üben und bei nachlassender Handspannung stoppen.
Fallback: Die Seilenden weniger weit trennen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated cable row with split rope ends
Summary: Pull the rope ends beside the ribs
Purpose: Pull the rope ends beside the ribs
Setup: Sit with feet supported at the rowing pulley taking one rope end per hand with thumbs up.
Starting position: Sit with feet supported at the rowing pulley taking one rope end per hand with thumbs up.
Ordered execution: 1. Sit with feet supported at the rowing pulley taking one rope end per hand with thumbs up.
2. Pull both hands toward the chest spreading the ends just outside the trunk.
3. Reach forward with hands parallel and settle the weights quietly.
Finish and reset: Reach forward with hands parallel and settle the weights quietly.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbows below the shoulders; Use direct supervision with a secure rope grip and stop if the hands start slipping
Quality criteria: Keep elbows below the shoulders. Use direct supervision with a secure rope grip and stop if the hands start slipping.
Common mistakes and corrections: Control is lost. → Keep elbows below the shoulders. Separate the ends less.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with a secure rope grip and stop if the hands start slipping.
Prerequisites: Understand the stop signal. Use direct supervision with a secure rope grip and stop if the hands start slipping.
Fallback: Separate the ends less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated facing rowing machine pulley. Pull short rope ends beside ribs then extend arms.'),
  ('named/hazel/swap-v1.png','a0d380690b93c8e26684488920a2d1ce8f1de775af043627d55f8242e0fb4741',2172,724,'cable seated one arm alternate row','0214','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 663a0c82-a51e-42a1-b737-45f741f61ed0

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1), Tragbare Flachbank mit durchgehender Auflage / Portable flat bench with full support (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Kabelrudern im Wechsel auf der Flachbank
Summary: Abwechselnd mit einem Arm ohne Mitdrehen ziehen
Purpose: Abwechselnd mit einem Arm ohne Mitdrehen ziehen
Setup: Auf einer gesicherten Flachbank vor dem tiefen Kabel sitzen und den Einzelgriff mit einer Hand fassen.
Starting position: Auf einer gesicherten Flachbank vor dem tiefen Kabel sitzen und den Einzelgriff mit einer Hand fassen.
Ordered execution: 1. Auf einer gesicherten Flachbank vor dem tiefen Kabel sitzen und den Einzelgriff mit einer Hand fassen.
2. Den Ellenbogen an den Rippen vorbeiziehen und die freie Hand auf dem Oberschenkel ablegen.
3. Den Griff langsam zurückführen und erst bei entlastetem Kabel zur anderen Hand wechseln.
Finish and reset: Den Griff langsam zurückführen und erst bei entlastetem Kabel zur anderen Hand wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken bleibt gerade auf der Bank; Unter direkter Aufsicht mit sicherem Handwechsel üben und bei Rutschen der Bank abbrechen
Quality criteria: Das Becken bleibt gerade auf der Bank. Unter direkter Aufsicht mit sicherem Handwechsel üben und bei Rutschen der Bank abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken bleibt gerade auf der Bank. Nur eine Seite pro Durchgang üben.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit sicherem Handwechsel üben und bei Rutschen der Bank abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit sicherem Handwechsel üben und bei Rutschen der Bank abbrechen.
Fallback: Nur eine Seite pro Durchgang üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating single-handle cable row on a flat bench
Summary: Alternate arms without turning the body
Purpose: Alternate arms without turning the body
Setup: Sit on a secured flat bench facing the low pulley and take the single handle in one hand.
Starting position: Sit on a secured flat bench facing the low pulley and take the single handle in one hand.
Ordered execution: 1. Sit on a secured flat bench facing the low pulley and take the single handle in one hand.
2. Pull the elbow past the ribs resting the free hand on the thigh.
3. Guide the handle back slowly and change hands only after unloading the cable.
Finish and reset: Guide the handle back slowly and change hands only after unloading the cable.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis square on the bench; Use direct supervision with a safe hand change and stop if the bench shifts
Quality criteria: Keep the pelvis square on the bench. Use direct supervision with a safe hand change and stop if the bench shifts.
Common mistakes and corrections: Control is lost. → Keep the pelvis square on the bench. Work one side per set.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with a safe hand change and stop if the bench shifts.
Prerequisites: Understand the stop signal. Use direct supervision with a safe hand change and stop if the bench shifts.
Fallback: Work one side per set
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on flat bench facing low cable. Near hand only holding one handle rows to ribs then reaches again. Far hand resting on thigh.'),
  ('named/hazel/kayak-v1.png','53d3e8c270a41b5bc48a9b267e3c3d85f1dc62e7638d7fc32bf00cd57190eb0c',2172,724,'cable thibaudeau kayak row','2464','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9aa4f8c0-f018-40e7-84ce-4b1b2dcc5504

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmiges Rudern in Vorlage am tiefen Kabel im Sitz
Summary: Einseitig aus stabiler Hüftbeugung ziehen
Purpose: Einseitig aus stabiler Hüftbeugung ziehen
Setup: Im Sitz am tiefen Block den Rumpf aus den Hüften leicht vorneigen und einen Einzelgriff vor dem Knie fassen.
Starting position: Im Sitz am tiefen Block den Rumpf aus den Hüften leicht vorneigen und einen Einzelgriff vor dem Knie fassen.
Ordered execution: 1. Im Sitz am tiefen Block den Rumpf aus den Hüften leicht vorneigen und einen Einzelgriff vor dem Knie fassen.
2. Die Hand seitlich zum Becken ziehen und die Schulter dabei vom Ohr wegführen.
3. Den Arm langsam nach vorne strecken und erst nach dem Satz die Seite wechseln.
Finish and reset: Den Arm langsam nach vorne strecken und erst nach dem Satz die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken in der Vorlage lang halten; Nur unter direkter Aufsicht nach stabilem Hüftknick üben und bei Rundung abbrechen
Quality criteria: Den Rücken in der Vorlage lang halten. Nur unter direkter Aufsicht nach stabilem Hüftknick üben und bei Rundung abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken in der Vorlage lang halten. Mit aufrechtem Rumpf rudern.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Hüftknick üben und bei Rundung abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Hüftknick üben und bei Rundung abbrechen.
Fallback: Mit aufrechtem Rumpf rudern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm hinged seated low cable row
Summary: Pull on one side from a stable hip hinge
Purpose: Pull on one side from a stable hip hinge
Setup: Sit at the low pulley leaning forward slightly from the hips and take a single grip in front of the knee.
Starting position: Sit at the low pulley leaning forward slightly from the hips and take a single grip in front of the knee.
Ordered execution: 1. Sit at the low pulley leaning forward slightly from the hips and take a single grip in front of the knee.
2. Draw the hand beside the hip keeping the shoulder away from the ear.
3. Extend the arm slowly forward and change sides only after the set.
Finish and reset: Extend the arm slowly forward and change sides only after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain a long back in the forward lean; Require direct supervision after a steady hinge and stop if the spine rounds
Quality criteria: Maintain a long back in the forward lean. Require direct supervision after a steady hinge and stop if the spine rounds.
Common mistakes and corrections: Control is lost. → Maintain a long back in the forward lean. Row upright.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision after a steady hinge and stop if the spine rounds.
Prerequisites: Understand the stop signal. Require direct supervision after a steady hinge and stop if the spine rounds.
Fallback: Row upright
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated with forward hip hinge, near hand on single low cable handle. Row to hip then release.'),
  ('named/hazel/incline-v1.png','af7416599426986a609ae3dfbb94ab3a2a86abaf323727f0dd156feffb274a12',2172,724,'cable incline bench row','1318','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 73a6658e-a004-47a4-89bd-8b5af65b388f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Latissimus / Lats

Movement patterns: Ziehen / Pull

German exercise reference
Name: Kabelrudern mit gerader Stange an der Schrägbank
Summary: Den Rücken beim Rudern mit Brustauflage kräftigen
Purpose: Den Rücken beim Rudern mit Brustauflage kräftigen
Setup: Die Schrägbank zum tiefen Kabel ausrichten und mit aufliegender Brust die gerade Stange von oben fassen.
Starting position: Die Schrägbank zum tiefen Kabel ausrichten und mit aufliegender Brust die gerade Stange von oben fassen.
Ordered execution: 1. Die Schrägbank zum tiefen Kabel ausrichten und mit aufliegender Brust die gerade Stange von oben fassen.
2. Die Stange zum unteren Rand des Brustpolsters ziehen und die Ellenbogen nach hinten führen.
3. Die Arme langsam nach vorne unten verlängern und die Brust auf der Bank lassen.
Finish and reset: Die Arme langsam nach vorne unten verlängern und die Brust auf der Bank lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Stange bleibt frei von der Bank; Unter direkter Aufsicht nur mit gesicherter Bank und freiem Zugweg üben und bei Kontakt mit dem Rahmen stoppen
Quality criteria: Die Stange bleibt frei von der Bank. Unter direkter Aufsicht nur mit gesicherter Bank und freiem Zugweg üben und bei Kontakt mit dem Rahmen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Stange bleibt frei von der Bank. Den Zugweg verkleinern.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht nur mit gesicherter Bank und freiem Zugweg üben und bei Kontakt mit dem Rahmen stoppen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht nur mit gesicherter Bank und freiem Zugweg üben und bei Kontakt mit dem Rahmen stoppen.
Fallback: Den Zugweg verkleinern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Straight-bar incline bench cable row
Summary: Strengthen the back while rowing with chest support
Purpose: Strengthen the back while rowing with chest support
Setup: Align the incline bench toward the low pulley and support the chest taking the straight bar from above.
Starting position: Align the incline bench toward the low pulley and support the chest taking the straight bar from above.
Ordered execution: 1. Align the incline bench toward the low pulley and support the chest taking the straight bar from above.
2. Draw the bar toward the lower edge of the chest pad driving the elbows back.
3. Lengthen the arms forward and down slowly keeping chest contact.
Finish and reset: Lengthen the arms forward and down slowly keeping chest contact.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bar clear of the bench; Use direct supervision with secured bench and clear cable path and stop for frame contact
Quality criteria: Keep the bar clear of the bench. Use direct supervision with secured bench and clear cable path and stop for frame contact.
Common mistakes and corrections: Control is lost. → Keep the bar clear of the bench. Shorten the pull.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with secured bench and clear cable path and stop for frame contact.
Prerequisites: Understand the stop signal. Use direct supervision with secured bench and clear cable path and stop for frame contact.
Fallback: Shorten the pull
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Chest supported on short incline bench facing low cable. Both hands on straight bar below bench. Row bar toward lower ribs then reach.'),
  ('named/hazel/chest-v1.png','38bd9a7f4f2eaf2f6f207179b007fc9f7b15d4c1f6b021048e94a881d476a09c',2172,724,'cable rope extension incline bench row','1322','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ccd064a0-819f-45d6-b75b-b2641640d97f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1), Schrägbank / Incline bench (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Hintere Schulter / Rear Deltoids

Movement patterns: Ziehen / Pull

German exercise reference
Name: Seilrudern an der Schrägbank zum oberen Brustkorb
Summary: Die hinteren Schultern beim höheren Zug mitnehmen
Purpose: Die hinteren Schultern beim höheren Zug mitnehmen
Setup: Mit Bruststütze auf der Schrägbank vor dem tiefen Kabel sitzen und beide Seilenden im Neutralgriff nehmen.
Starting position: Mit Bruststütze auf der Schrägbank vor dem tiefen Kabel sitzen und beide Seilenden im Neutralgriff nehmen.
Ordered execution: 1. Mit Bruststütze auf der Schrägbank vor dem tiefen Kabel sitzen und beide Seilenden im Neutralgriff nehmen.
2. Die Hände neben die obere Brust ziehen und die Ellenbogen leicht nach außen führen.
3. Die Seilenden schräg nach vorne unten begleiten und den Kontakt zum Polster halten.
Finish and reset: Die Seilenden schräg nach vorne unten begleiten und den Kontakt zum Polster halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken lang lassen; Nur unter direkter Aufsicht mit fester Bank und freier Seilbahn üben und bei Schulterdruck abbrechen
Quality criteria: Den Nacken lang lassen. Nur unter direkter Aufsicht mit fester Bank und freier Seilbahn üben und bei Schulterdruck abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken lang lassen. Zur unteren Brust ziehen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit fester Bank und freier Seilbahn üben und bei Schulterdruck abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit fester Bank und freier Seilbahn üben und bei Schulterdruck abbrechen.
Fallback: Zur unteren Brust ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Incline bench cable rope row to the upper chest
Summary: Engage the rear shoulders on a higher row
Purpose: Engage the rear shoulders on a higher row
Setup: Sit with chest supported on an incline bench facing the low cable and take both rope ends with palms inward.
Starting position: Sit with chest supported on an incline bench facing the low cable and take both rope ends with palms inward.
Ordered execution: 1. Sit with chest supported on an incline bench facing the low cable and take both rope ends with palms inward.
2. Draw the hands beside the upper chest moving elbows slightly out.
3. Follow the rope ends forward and down maintaining pad contact.
Finish and reset: Follow the rope ends forward and down maintaining pad contact.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Require direct supervision with a fixed bench and clear rope path and stop for shoulder pressure
Quality criteria: Keep the neck long. Require direct supervision with a fixed bench and clear rope path and stop for shoulder pressure.
Common mistakes and corrections: Control is lost. → Keep the neck long. Pull toward the lower chest.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with a fixed bench and clear rope path and stop for shoulder pressure.
Prerequisites: Understand the stop signal. Require direct supervision with a fixed bench and clear rope path and stop for shoulder pressure.
Fallback: Pull toward the lower chest
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Incline bench chest support facing low cable pulley. Both hands draw rope ends beside upper chest then release.'),
  ('named/hazel/kneel-v1.png','de0ed78925b040b7df7a45c1e3d422bafcf3a3991485bbf6397186925a4d9420',2172,724,'cable kneeling rear delt row (with rope) (male) expanded','eZ79rbI','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9f27e735-ad47-4eeb-959a-acc13d8d9ac2

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Bizeps / Biceps, secondary: Trapezmuskel / Trapezius, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Seilrudern im hohen Kniestand am tiefen Kabel
Summary: Den hinteren Schulterbereich bei ruhigem Becken belasten
Purpose: Den hinteren Schulterbereich bei ruhigem Becken belasten
Setup: Auf einer rutschfesten Matte vor der tiefen Rolle aufrecht knien und die Seilenden mit Daumen oben fassen.
Starting position: Auf einer rutschfesten Matte vor der tiefen Rolle aufrecht knien und die Seilenden mit Daumen oben fassen.
Ordered execution: 1. Auf einer rutschfesten Matte vor der tiefen Rolle aufrecht knien und die Seilenden mit Daumen oben fassen.
2. Die Hände zur Brust ziehen und die Ellenbogen unter Schulterhöhe nach außen führen.
3. Die Arme nach vorne unten strecken und das Becken über den Knien halten.
Finish and reset: Die Arme nach vorne unten strecken und das Becken über den Knien halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Bauch bleibt aktiv; Nur unter direkter Aufsicht mit schmerzfreiem Kniestand üben und bei Gleichgewichtsverlust abbrechen
Quality criteria: Der Bauch bleibt aktiv. Nur unter direkter Aufsicht mit schmerzfreiem Kniestand üben und bei Gleichgewichtsverlust abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Bauch bleibt aktiv. Im sicheren Sitz rudern.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit schmerzfreiem Kniestand üben und bei Gleichgewichtsverlust abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit schmerzfreiem Kniestand üben und bei Gleichgewichtsverlust abbrechen.
Fallback: Im sicheren Sitz rudern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Tall-kneeling low cable rope row
Summary: Work the rear shoulders with a steady pelvis
Purpose: Work the rear shoulders with a steady pelvis
Setup: Kneel tall on a nonslip mat facing the low pulley and take the rope ends with thumbs up.
Starting position: Kneel tall on a nonslip mat facing the low pulley and take the rope ends with thumbs up.
Ordered execution: 1. Kneel tall on a nonslip mat facing the low pulley and take the rope ends with thumbs up.
2. Pull the hands toward the chest taking the elbows out below shoulder height.
3. Lengthen the arms forward and down keeping the pelvis over the knees.
Finish and reset: Lengthen the arms forward and down keeping the pelvis over the knees.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the abdomen active; Use direct supervision with comfortable kneeling and stop for loss of balance
Quality criteria: Keep the abdomen active. Use direct supervision with comfortable kneeling and stop for loss of balance.
Common mistakes and corrections: Control is lost. → Keep the abdomen active. Row from stable sitting.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with comfortable kneeling and stop for loss of balance.
Prerequisites: Understand the stop signal. Use direct supervision with comfortable kneeling and stop for loss of balance.
Fallback: Row from stable sitting
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Kneel tall on mat facing low pulley. Both hands row rope ends toward chest elbows out then release.'),
  ('named/hazel/single-v2.png','c28f8cf793ef3fbfdbc7e436cc70fa8e53ef1d346910480782049ff9729493eb',2172,724,'cable one arm straight back high row (kneeling)','0193','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8b9648ab-11ec-448f-ba4a-72652ff36045

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Einarmiges Kabelrudern im hohen Kniestand
Summary: Mit einem Arm gegen den Zug stabil bleiben
Purpose: Mit einem Arm gegen den Zug stabil bleiben
Setup: Auf einer Matte vor der Rolle in Brusthöhe aufrecht knien und den Einzelgriff mit einer Hand nehmen.
Starting position: Auf einer Matte vor der Rolle in Brusthöhe aufrecht knien und den Einzelgriff mit einer Hand nehmen.
Ordered execution: 1. Auf einer Matte vor der Rolle in Brusthöhe aufrecht knien und den Einzelgriff mit einer Hand nehmen.
2. Den Ellenbogen nach hinten führen und den Griff an die seitlichen Rippen ziehen.
3. Den Arm langsam nach vorne führen und vor dem Seitenwechsel den Zug entlasten.
Finish and reset: Den Arm langsam nach vorne führen und vor dem Seitenwechsel den Zug entlasten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die freie Hand ruht an der Hüfte; Nur unter direkter Aufsicht nach stabilem Kniestand üben und bei Rumpfdrehung stoppen
Quality criteria: Die freie Hand ruht an der Hüfte. Nur unter direkter Aufsicht nach stabilem Kniestand üben und bei Rumpfdrehung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die freie Hand ruht an der Hüfte. Im Sitz mit gestützten Füßen ziehen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach stabilem Kniestand üben und bei Rumpfdrehung stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach stabilem Kniestand üben und bei Rumpfdrehung stoppen.
Fallback: Im Sitz mit gestützten Füßen ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm cable row in tall kneeling
Summary: Stay stable against a one-sided pull
Purpose: Stay stable against a one-sided pull
Setup: Kneel tall on a mat facing a chest-height pulley and take the handle in one hand.
Starting position: Kneel tall on a mat facing a chest-height pulley and take the handle in one hand.
Ordered execution: 1. Kneel tall on a mat facing a chest-height pulley and take the handle in one hand.
2. Move the elbow back drawing the grip toward the side ribs.
3. Reach slowly forward and unload the cable before switching sides.
Finish and reset: Reach slowly forward and unload the cable before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the free hand on the hip; Require direct supervision after steady kneeling and stop for trunk rotation
Quality criteria: Rest the free hand on the hip. Require direct supervision after steady kneeling and stop for trunk rotation.
Common mistakes and corrections: Control is lost. → Rest the free hand on the hip. Row seated with feet supported.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision after steady kneeling and stop for trunk rotation.
Prerequisites: Understand the stop signal. Require direct supervision after steady kneeling and stop for trunk rotation.
Fallback: Row seated with feet supported
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Tall kneeling on mat facing chest-height pulley. Near arm only pulls a single handle to ribs then extends. Front three quarter view facing viewer LEFT. Only RIGHT hand (viewer left) holds handle throughout. Left hand (viewer right) stays visibly planted on left hip in all three illustrations. No switching.'),
  ('named/hazel/low-v1.png','49039e099794b4a41178017995c62b900306ecc5fc4715e07a90f9ba8efb981f',2172,724,'side cable high row (kneeling)','0167','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4d149e56-e5d6-4fb6-8a02-c4b201d6dfbc

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Latissimus / Lats

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Rudern mit der Kabelstange im Fersensitz
Summary: Den Rücken beim Zug zum Oberbauch kräftigen
Purpose: Den Rücken beim Zug zum Oberbauch kräftigen
Setup: Auf einer Matte bequem im Fersensitz vor der erhöhten Rolle sitzen und die Stange schulterbreit im Obergriff nehmen.
Starting position: Auf einer Matte bequem im Fersensitz vor der erhöhten Rolle sitzen und die Stange schulterbreit im Obergriff nehmen.
Ordered execution: 1. Auf einer Matte bequem im Fersensitz vor der erhöhten Rolle sitzen und die Stange schulterbreit im Obergriff nehmen.
2. Die gerade Stange schräg nach unten zum Oberbauch ziehen und die Ellenbogen am Körper vorbeiführen.
3. Die Arme kontrolliert nach vorne oben verlängern und die Schultern unten halten.
Finish and reset: Die Arme kontrolliert nach vorne oben verlängern und die Schultern unten halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Gewicht bleibt gleichmäßig auf beiden Seiten; Nur unter direkter Aufsicht bei angenehmem Fersensitz üben und bei Kniedruck aufhören
Quality criteria: Das Gewicht bleibt gleichmäßig auf beiden Seiten. Nur unter direkter Aufsicht bei angenehmem Fersensitz üben und bei Kniedruck aufhören.
Common mistakes and corrections: Kontrolle geht verloren. → Das Gewicht bleibt gleichmäßig auf beiden Seiten. Auf einen normalen Sitz wechseln.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht bei angenehmem Fersensitz üben und bei Kniedruck aufhören.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht bei angenehmem Fersensitz üben und bei Kniedruck aufhören.
Fallback: Auf einen normalen Sitz wechseln
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Heel-sitting straight-bar cable row
Summary: Strengthen the back while pulling to the upper abdomen
Purpose: Strengthen the back while pulling to the upper abdomen
Setup: Sit comfortably on the heels on a mat facing a raised pulley and take the straight bar from above at shoulder width.
Starting position: Sit comfortably on the heels on a mat facing a raised pulley and take the straight bar from above at shoulder width.
Ordered execution: 1. Sit comfortably on the heels on a mat facing a raised pulley and take the straight bar from above at shoulder width.
2. Draw the bar diagonally down toward the upper abdomen moving the elbows past the body.
3. Reach forward and up slowly with the shoulders low.
Finish and reset: Reach forward and up slowly with the shoulders low.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep weight evenly shared between sides; Use direct supervision with comfortable heel sitting and stop for knee pressure
Quality criteria: Keep weight evenly shared between sides. Use direct supervision with comfortable heel sitting and stop for knee pressure.
Common mistakes and corrections: Control is lost. → Keep weight evenly shared between sides. Switch to regular sitting.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with comfortable heel sitting and stop for knee pressure.
Prerequisites: Understand the stop signal. Use direct supervision with comfortable heel sitting and stop for knee pressure.
Fallback: Switch to regular sitting
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Seated on heels on mat facing raised cable. Row straight bar down toward upper belly, release.'),
  ('named/hazel/rear-v2.png','6b64d8e84413ca907cb454fe9814b0bcc716dd87ac586551253bac7d1d246187',2172,724,'cable rear delt row (stirrups)','0202','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: dae456e2-1137-4e0e-a658-7276f2c353b7

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmiger Zug zur hinteren Schulter am tiefen Kabel
Summary: Die hintere Schulter in leichter Vorlage einsetzen
Purpose: Die hintere Schulter in leichter Vorlage einsetzen
Setup: Im Schrittstand vor der tiefen Rolle aus der Hüfte vorbeugen und den Einzelgriff mit Handfläche nach unten greifen.
Starting position: Im Schrittstand vor der tiefen Rolle aus der Hüfte vorbeugen und den Einzelgriff mit Handfläche nach unten greifen.
Ordered execution: 1. Im Schrittstand vor der tiefen Rolle aus der Hüfte vorbeugen und den Einzelgriff mit Handfläche nach unten greifen.
2. Den Ellenbogen schräg nach hinten außen führen und die Hand seitlich zur Brust ziehen.
3. Den Griff langsam zur Rolle führen und vor dem Wechsel den Stand neu einrichten.
Finish and reset: Den Griff langsam zur Rolle führen und vor dem Wechsel den Stand neu einrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben zur Rolle ausgerichtet; Nur unter direkter Aufsicht mit stabiler Vorlage beginnen und bei Aufdrehen abbrechen
Quality criteria: Die Schultern bleiben zur Rolle ausgerichtet. Nur unter direkter Aufsicht mit stabiler Vorlage beginnen und bei Aufdrehen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben zur Rolle ausgerichtet. Den Ellenbogen körpernäher führen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit stabiler Vorlage beginnen und bei Aufdrehen abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit stabiler Vorlage beginnen und bei Aufdrehen abbrechen.
Fallback: Den Ellenbogen körpernäher führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm low cable rear shoulder row
Summary: Engage the rear shoulder in a slight hinge
Purpose: Engage the rear shoulder in a slight hinge
Setup: Stagger the feet facing the low pulley and hinge at the hips taking the single grip palm down.
Starting position: Stagger the feet facing the low pulley and hinge at the hips taking the single grip palm down.
Ordered execution: 1. Stagger the feet facing the low pulley and hinge at the hips taking the single grip palm down.
2. Drive the elbow diagonally back and out drawing the hand beside the chest.
3. Guide the grip slowly toward the pulley and reset the stance before changing sides.
Finish and reset: Guide the grip slowly toward the pulley and reset the stance before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulders square to the pulley; Require direct supervision with a steady hinge and stop if twisting open
Quality criteria: Keep the shoulders square to the pulley. Require direct supervision with a steady hinge and stop if twisting open.
Common mistakes and corrections: Control is lost. → Keep the shoulders square to the pulley. Keep the elbow closer.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with a steady hinge and stop if twisting open.
Prerequisites: Understand the stop signal. Require direct supervision with a steady hinge and stop if twisting open.
Fallback: Keep the elbow closer
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing staggered stance in hip hinge toward low pulley. Only near arm pulls single handle toward side chest, elbow out then release. Turn athlete toward viewer so both arms visible. Only RIGHT hand (viewer''s left) pulls from low pulley in every panel. Opposite left hand (viewer''s right) rests on left thigh in ALL three frames. Keep the same stance and show both hands.'),
  ('named/hazel/both-v1.png','d2fbf41aa1b12bcb09bb32bc36571f0a594c7c0540aca309ba647c3ceabd1d17',2172,724,'cable rear delt row (with rope)','0203','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9b1de7ae-7759-47f6-b023-a3ef7e6b7544

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Hintere Schulter / Rear Deltoids, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Seilrudern in Vorlage für die hinteren Schultern am Kabel
Summary: Die Arme bei gebeugter Hüfte nach hinten führen
Purpose: Die Arme bei gebeugter Hüfte nach hinten führen
Setup: Mit weichen Knien vor dem tiefen Block vorbeugen und beide Seilenden mit Handflächen zueinander halten.
Starting position: Mit weichen Knien vor dem tiefen Block vorbeugen und beide Seilenden mit Handflächen zueinander halten.
Ordered execution: 1. Mit weichen Knien vor dem tiefen Block vorbeugen und beide Seilenden mit Handflächen zueinander halten.
2. Den Seilgriff zur Brust ziehen und die Ellenbogen seitlich bis knapp unter die Schulterlinie anheben.
3. Die Hände langsam nach vorne unten führen und den Hüftwinkel beibehalten.
Finish and reset: Die Hände langsam nach vorne unten führen und den Hüftwinkel beibehalten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Brust bleibt offen und der Nacken lang; Nur unter direkter Aufsicht mit sicherem Hüftknick üben und bei Rückenrundung stoppen
Quality criteria: Die Brust bleibt offen und der Nacken lang. Nur unter direkter Aufsicht mit sicherem Hüftknick üben und bei Rückenrundung stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Brust bleibt offen und der Nacken lang. Aufrechter mit höherer Rolle ziehen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit sicherem Hüftknick üben und bei Rückenrundung stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit sicherem Hüftknick üben und bei Rückenrundung stoppen.
Fallback: Aufrechter mit höherer Rolle ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent-over cable rope row for rear shoulders
Summary: Drive the arms back with the hips hinged
Purpose: Drive the arms back with the hips hinged
Setup: Hinge on soft knees facing the low pulley and hold the rope ends with palms inward.
Starting position: Hinge on soft knees facing the low pulley and hold the rope ends with palms inward.
Ordered execution: 1. Hinge on soft knees facing the low pulley and hold the rope ends with palms inward.
2. Row the rope toward the chest taking the elbows out just below the shoulder line.
3. Guide the hands forward and down slowly maintaining the hip angle.
Finish and reset: Guide the hands forward and down slowly maintaining the hip angle.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest open and the neck long; Use direct supervision with a steady hinge and stop for spinal rounding
Quality criteria: Keep the chest open and the neck long. Use direct supervision with a steady hinge and stop for spinal rounding.
Common mistakes and corrections: Control is lost. → Keep the chest open and the neck long. Row more upright with the pulley higher.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with a steady hinge and stop for spinal rounding.
Prerequisites: Understand the stop signal. Use direct supervision with a steady hinge and stop for spinal rounding.
Fallback: Row more upright with the pulley higher
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing bent forward from hips facing low cable. Row rope ends to chest elbows wide then return.'),
  ('named/hazel/squat-v1.png','112f95d7b3801bfd334d0a71d725c37dfdbbb461b504ebadb6b00433b8172704',2172,724,'cable squat row (with rope attachment) heavy','Y8dOJlH','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5b5aeabf-ecb7-4cff-b3cc-8aaffa1fdbf7

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Seilgriff für Kabelzug / Cable rope attachment (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Latissimus / Lats, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull, Kniebeuge / Squat

German exercise reference
Name: Flache Kniebeuge mit Seilrudern am Kabel
Summary: Beinspannung halten und den Rücken einsetzen
Purpose: Beinspannung halten und den Rücken einsetzen
Setup: Schulterbreit vor dem hüfthohen Kabel stehen und das Seil mit langen Armen fassen.
Starting position: Schulterbreit vor dem hüfthohen Kabel stehen und das Seil mit langen Armen fassen.
Ordered execution: 1. Schulterbreit vor dem hüfthohen Kabel stehen und das Seil mit langen Armen fassen.
2. Mit belasteten Fersen eine flache Kniebeuge halten und beide Seilenden zum Bauch ziehen.
3. Die Arme zuerst wieder öffnen und dann über beide Füße aufstehen.
Finish and reset: Die Arme zuerst wieder öffnen und dann über beide Füße aufstehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie folgen den Fußspitzen; Nur unter direkter Aufsicht nach getrennt geübter Kniebeuge und Ruderbewegung beginnen und bei Vorlage durch Zug stoppen
Quality criteria: Die Knie folgen den Fußspitzen. Nur unter direkter Aufsicht nach getrennt geübter Kniebeuge und Ruderbewegung beginnen und bei Vorlage durch Zug stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie folgen den Fußspitzen. Zunächst im Stand ziehen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht nach getrennt geübter Kniebeuge und Ruderbewegung beginnen und bei Vorlage durch Zug stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht nach getrennt geübter Kniebeuge und Ruderbewegung beginnen und bei Vorlage durch Zug stoppen.
Fallback: Zunächst im Stand ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow squat with cable rope row
Summary: Maintain leg tension while engaging the back
Purpose: Maintain leg tension while engaging the back
Setup: Stand shoulder width facing a hip-height cable and take the rope with long arms.
Starting position: Stand shoulder width facing a hip-height cable and take the rope with long arms.
Ordered execution: 1. Stand shoulder width facing a hip-height cable and take the rope with long arms.
2. Hold a shallow squat with heels grounded and row both rope ends to the abdomen.
3. First extend the arms again and then stand up through both feet.
Finish and reset: First extend the arms again and then stand up through both feet.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees toward toes; Require direct supervision after separate squat and row practice and stop if pulled forward
Quality criteria: Track knees toward toes. Require direct supervision after separate squat and row practice and stop if pulled forward.
Common mistakes and corrections: Control is lost. → Track knees toward toes. Row standing first.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision after separate squat and row practice and stop if pulled forward.
Prerequisites: Understand the stop signal. Require direct supervision after separate squat and row practice and stop if pulled forward.
Fallback: Row standing first
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing facing hip-high cable holding rope ends, shallow squat with row to belly, stand reaching forward.'),
  ('named/hazel/turn-v1.png','fc3216d8424fd0ad9e8af98b4dfa6006f2e70ea3cb149d8cb1d00d3ed455bbdf',2172,724,'cable standing twist row (v-bar)','0234','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1253934b-9b51-40fa-9dea-e8658dc41c85

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: V-Griff für Kabelzug / Cable V handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Latissimus / Lats, secondary: Seitlicher Core / Obliques

Movement patterns: Ziehen / Pull, Rotieren / Rotate

German exercise reference
Name: Rudern im Stand mit kleiner Drehung am Kabel und V-Griff
Summary: Eine kurze Brustkorbdrehung in den Zug einbauen
Purpose: Eine kurze Brustkorbdrehung in den Zug einbauen
Setup: Vor der brusthohen Rolle mit weichen Knien stehen und den V-Griff mit beiden Händen fassen.
Starting position: Vor der brusthohen Rolle mit weichen Knien stehen und den V-Griff mit beiden Händen fassen.
Ordered execution: 1. Vor der brusthohen Rolle mit weichen Knien stehen und den V-Griff mit beiden Händen fassen.
2. Den Griff zur Brust ziehen und den Brustkorb wenige Grad zu einer Seite drehen.
3. Zur Mitte zurückdrehen und die Arme vor dem Richtungswechsel kontrolliert öffnen.
Finish and reset: Zur Mitte zurückdrehen und die Arme vor dem Richtungswechsel kontrolliert öffnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie bleiben in Richtung der Füße ausgerichtet; Nur unter direkter Aufsicht mit leichter Last und sicherem geradem Zug beginnen und bei Rückenzug abbrechen
Quality criteria: Die Knie bleiben in Richtung der Füße ausgerichtet. Nur unter direkter Aufsicht mit leichter Last und sicherem geradem Zug beginnen und bei Rückenzug abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie bleiben in Richtung der Füße ausgerichtet. Ohne Drehung rudern.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit leichter Last und sicherem geradem Zug beginnen und bei Rückenzug abbrechen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit leichter Last und sicherem geradem Zug beginnen und bei Rückenzug abbrechen.
Fallback: Ohne Drehung rudern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing V-handle cable row with small rotation
Summary: Add a small rib cage turn to the row
Purpose: Add a small rib cage turn to the row
Setup: Stand on soft knees facing the chest-high pulley and take the V grip in both hands.
Starting position: Stand on soft knees facing the chest-high pulley and take the V grip in both hands.
Ordered execution: 1. Stand on soft knees facing the chest-high pulley and take the V grip in both hands.
2. Row to the chest and rotate the rib cage a few degrees toward one side.
3. Return to center and reach forward under control before changing direction.
Finish and reset: Return to center and reach forward under control before changing direction.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knees in line with the feet; Use direct supervision with a light load after steady straight rows and stop for back strain
Quality criteria: Keep the knees in line with the feet. Use direct supervision with a light load after steady straight rows and stop for back strain.
Common mistakes and corrections: Control is lost. → Keep the knees in line with the feet. Row without turning.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with a light load after steady straight rows and stop for back strain.
Prerequisites: Understand the stop signal. Use direct supervision with a light load after steady straight rows and stop for back strain.
Fallback: Row without turning
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing facing chest-high pulley. Pull V handle to chest with tiny torso turn, reach forward.'),
  ('named/hazel/twist-v1.png','2a5520b884010d651c430aaebf0552309f61171f34497c6366ab9207b9387d4f',2172,724,'cable twisting pull','0244','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 689bd019-e009-4630-950d-c33c7cbb0774

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bizeps / Biceps, secondary: Latissimus / Lats, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull, Rotieren / Rotate

German exercise reference
Name: Einarmiger Kabelzug mit kleiner Drehung vom tiefen Block
Summary: Die schräge Bauchmuskulatur beim einseitigen Zug einsetzen
Purpose: Die schräge Bauchmuskulatur beim einseitigen Zug einsetzen
Setup: Mit schulterbreitem Stand zum tiefen Block ausrichten und einen Einzelgriff vor dem Körper nehmen.
Starting position: Mit schulterbreitem Stand zum tiefen Block ausrichten und einen Einzelgriff vor dem Körper nehmen.
Ordered execution: 1. Mit schulterbreitem Stand zum tiefen Block ausrichten und einen Einzelgriff vor dem Körper nehmen.
2. Die Hand zur seitlichen Taille ziehen und den Brustkorb leicht zur Zughand mitdrehen.
3. Die Mitte wiederfinden und den Griff vor dem Handwechsel kontrolliert ablegen.
Finish and reset: Die Mitte wiederfinden und den Griff vor dem Handwechsel kontrolliert ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Bewegung bleibt klein und fließend; Nur unter direkter Aufsicht mit kontrolliertem einarmigem Zug üben und bei Rückendruck anhalten
Quality criteria: Die Bewegung bleibt klein und fließend. Nur unter direkter Aufsicht mit kontrolliertem einarmigem Zug üben und bei Rückendruck anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Bewegung bleibt klein und fließend. Den Brustkorb frontal lassen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit kontrolliertem einarmigem Zug üben und bei Rückendruck anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit kontrolliertem einarmigem Zug üben und bei Rückendruck anhalten.
Fallback: Den Brustkorb frontal lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm low cable pull with a small turn
Summary: Engage the obliques while pulling on one side
Purpose: Engage the obliques while pulling on one side
Setup: Stand shoulder width facing the low pulley and take one grip in front of the body.
Starting position: Stand shoulder width facing the low pulley and take one grip in front of the body.
Ordered execution: 1. Stand shoulder width facing the low pulley and take one grip in front of the body.
2. Pull the hand beside the waist turning the chest slightly toward the working hand.
3. Return to center and park the grip under control before changing hands.
Finish and reset: Return to center and park the grip under control before changing hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the movement small and smooth; Require direct supervision after a controlled single-arm pull and stop for back pressure
Quality criteria: Keep the movement small and smooth. Require direct supervision after a controlled single-arm pull and stop for back pressure.
Common mistakes and corrections: Control is lost. → Keep the movement small and smooth. Keep the chest facing forward.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision after a controlled single-arm pull and stop for back pressure.
Prerequisites: Understand the stop signal. Require direct supervision after a controlled single-arm pull and stop for back pressure.
Fallback: Keep the chest facing forward
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing facing low pulley. Near hand rows cable grip toward waist with small upper body turn, then returns.'),
  ('named/hazel/rotate-v1.png','b82da2efaff32293e5e28933ee5b0bdf9a77c489be4770f58f4955ddb5767a1f',2172,724,'pointed cable palm rotational row','1319','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1e53e9a0-3dfc-4cbc-bbb7-9b7866d04d4f

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Einzelgriff für Kabelzug / Single cable handle (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einarmiges Kabelrudern mit Unterarmdrehung im Stand
Summary: Zug und Drehung des Unterarms koordinieren
Purpose: Zug und Drehung des Unterarms koordinieren
Setup: Im Stand den drehbaren Einzelgriff am hüfthohen Kabel mit Handfläche nach unten fassen.
Starting position: Im Stand den drehbaren Einzelgriff am hüfthohen Kabel mit Handfläche nach unten fassen.
Ordered execution: 1. Im Stand den drehbaren Einzelgriff am hüfthohen Kabel mit Handfläche nach unten fassen.
2. Den Griff zur Taille ziehen und dabei die Handfläche bequem nach oben drehen.
3. Den Arm langsam öffnen und die Handfläche beim Zurückführen wieder zum Boden drehen.
Finish and reset: Den Arm langsam öffnen und die Handfläche beim Zurückführen wieder zum Boden drehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Der Ellenbogen bleibt nah am Körper; Nur unter direkter Aufsicht mit frei drehendem Griff üben und bei Handgelenkdruck stoppen
Quality criteria: Der Ellenbogen bleibt nah am Körper. Nur unter direkter Aufsicht mit frei drehendem Griff üben und bei Handgelenkdruck stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Der Ellenbogen bleibt nah am Körper. Nur bis zum neutralen Griff drehen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht mit frei drehendem Griff üben und bei Handgelenkdruck stoppen.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht mit frei drehendem Griff üben und bei Handgelenkdruck stoppen.
Fallback: Nur bis zum neutralen Griff drehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing single-arm cable row with forearm rotation
Summary: Coordinate a row with forearm rotation
Purpose: Coordinate a row with forearm rotation
Setup: Stand holding a swiveling single grip at a waist-high cable with palm down.
Starting position: Stand holding a swiveling single grip at a waist-high cable with palm down.
Ordered execution: 1. Stand holding a swiveling single grip at a waist-high cable with palm down.
2. Pull toward the waist rotating the palm comfortably upward.
3. Reach forward slowly turning the palm back toward the floor on the return.
Finish and reset: Reach forward slowly turning the palm back toward the floor on the return.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the elbow close to the body; Use direct supervision with a freely turning grip and stop for wrist pressure
Quality criteria: Keep the elbow close to the body. Use direct supervision with a freely turning grip and stop for wrist pressure.
Common mistakes and corrections: Control is lost. → Keep the elbow close to the body. Rotate only to neutral.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Use direct supervision with a freely turning grip and stop for wrist pressure.
Prerequisites: Understand the stop signal. Use direct supervision with a freely turning grip and stop for wrist pressure.
Fallback: Rotate only to neutral
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing facing waist-high pulley. One handle near hand only. Palm down out in front then palm up as it reaches waist then reach forward.'),
  ('named/hazel/upper-v1.png','ef49d69380a1d377adebf6103766d8ca2f403ca76552da9b68ab159294a82e93',2172,724,'cable upper row','1324','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8298a412-2185-40c6-932f-d487721518b3

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Hintere Schulter / Rear Deltoids

Movement patterns: Ziehen / Pull

German exercise reference
Name: Hohes Rudern im Stand mit gerader Kabelstange
Summary: Den oberen Rücken im waagerechten Zug kräftigen
Purpose: Den oberen Rücken im waagerechten Zug kräftigen
Setup: Aufrecht vor der brusthohen Rolle stehen und die gerade Stange etwas weiter als schulterbreit von oben greifen.
Starting position: Aufrecht vor der brusthohen Rolle stehen und die gerade Stange etwas weiter als schulterbreit von oben greifen.
Ordered execution: 1. Aufrecht vor der brusthohen Rolle stehen und die gerade Stange etwas weiter als schulterbreit von oben greifen.
2. Die Stange zur oberen Brust ziehen und die Ellenbogen unter Schulterhöhe nach außen führen.
3. Die Arme langsam wieder öffnen und die Stange in Brusthöhe halten.
Finish and reset: Die Arme langsam wieder öffnen und die Stange in Brusthöhe halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Füße bleiben fest am Boden; Unter direkter Aufsicht mit sicherem Stand üben und bei Zurücklehnen abbrechen
Quality criteria: Beide Füße bleiben fest am Boden. Unter direkter Aufsicht mit sicherem Stand üben und bei Zurücklehnen abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Füße bleiben fest am Boden. Die Stange zur Brustmitte ziehen.
Safety notes: Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Unter direkter Aufsicht mit sicherem Stand üben und bei Zurücklehnen abbrechen.
Prerequisites: Stoppsignal verstehen. Unter direkter Aufsicht mit sicherem Stand üben und bei Zurücklehnen abbrechen.
Fallback: Die Stange zur Brustmitte ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing high cable row with a straight bar
Summary: Strengthen the upper back in a horizontal row
Purpose: Strengthen the upper back in a horizontal row
Setup: Stand upright facing the chest-high pulley and take the straight bar overhand slightly wider than shoulder width.
Starting position: Stand upright facing the chest-high pulley and take the straight bar overhand slightly wider than shoulder width.
Ordered execution: 1. Stand upright facing the chest-high pulley and take the straight bar overhand slightly wider than shoulder width.
2. Draw the bar toward the upper chest moving elbows out below shoulder height.
3. Reach forward slowly keeping the bar at chest height.
Finish and reset: Reach forward slowly keeping the bar at chest height.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both feet firmly planted; Require direct supervision with a stable stance and stop for backward lean
Quality criteria: Keep both feet firmly planted. Require direct supervision with a stable stance and stop for backward lean.
Common mistakes and corrections: Control is lost. → Keep both feet firmly planted. Draw the bar to mid chest.
Safety notes: Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct supervision with a stable stance and stop for backward lean.
Prerequisites: Understand the stop signal. Require direct supervision with a stable stance and stop for backward lean.
Fallback: Draw the bar to mid chest
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Stand facing chest-height cable. Long arms forward, row straight bar toward upper chest elbows out then release.'),
  ('named/hazel/upright-v1.png','33da8f5cb8e8240dc0ac2c38ea6f57a5cd8a5065e7a1e21b2a6b1a0cf29da990',2172,724,'cable upright row','0246','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5f3e1eba-229b-4c2b-bc1a-f2902b6bb158

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Gerade Zugstange für Kabelzug / Straight cable bar (quantity 1), Kabelzug / Cable machine (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Bizeps / Biceps, secondary: Trapezmuskel / Trapezius

Movement patterns: Ziehen / Pull

German exercise reference
Name: Kurzer aufrechter Zug mit Stange am tiefen Kabel
Summary: Die Schultern im kurzen Aufwärtszug belasten
Purpose: Die Schultern im kurzen Aufwärtszug belasten
Setup: Aufrecht vor der tiefen Rolle stehen und die gerade Stange im breiten Obergriff vor den Oberschenkeln halten.
Starting position: Aufrecht vor der tiefen Rolle stehen und die gerade Stange im breiten Obergriff vor den Oberschenkeln halten.
Ordered execution: 1. Aufrecht vor der tiefen Rolle stehen und die gerade Stange im breiten Obergriff vor den Oberschenkeln halten.
2. Die Stange dicht vor dem Körper nur zum Oberbauch ziehen und die Ellenbogen deutlich unter Schulterhöhe lassen.
3. Mit langen Handgelenken die Stange langsam zu den Oberschenkeln zurückführen.
Finish and reset: Mit langen Handgelenken die Stange langsam zu den Oberschenkeln zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern bleiben weg von den Ohren; Nur unter direkter Fachaufsicht bei freier Schulterbewegung üben und bei Einklemmen sofort anhalten
Quality criteria: Die Schultern bleiben weg von den Ohren. Nur unter direkter Fachaufsicht bei freier Schulterbewegung üben und bei Einklemmen sofort anhalten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern bleiben weg von den Ohren. Nur bis zur Taille ziehen.
Safety notes: Nur für Erwachsene. Nur im Studio nach Geräteeinweisung. Seil, Steckstift, Griff und Karabiner prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Fachaufsicht bei freier Schulterbewegung üben und bei Einklemmen sofort anhalten.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Fachaufsicht bei freier Schulterbewegung üben und bei Einklemmen sofort anhalten.
Fallback: Nur bis zur Taille ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short upright straight-bar low cable row
Summary: Load the shoulders in a short upward row
Purpose: Load the shoulders in a short upward row
Setup: Stand tall facing the low pulley holding a straight bar with a wide overhand grip in front of the thighs.
Starting position: Stand tall facing the low pulley holding a straight bar with a wide overhand grip in front of the thighs.
Ordered execution: 1. Stand tall facing the low pulley holding a straight bar with a wide overhand grip in front of the thighs.
2. Pull close to the body only to the upper abdomen keeping elbows well below shoulder height.
3. With straight wrists lower the bar slowly back to the thighs.
Finish and reset: With straight wrists lower the bar slowly back to the thighs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders away from the ears; Require direct expert supervision with free shoulder motion and stop immediately for pinching
Quality criteria: Keep shoulders away from the ears. Require direct expert supervision with free shoulder motion and stop immediately for pinching.
Common mistakes and corrections: Control is lost. → Keep shoulders away from the ears. Pull only to the waist.
Safety notes: Adults only. Gym only after machine instruction. Check the cable, selector pin, grip and carabiner. Stop for pain, uncertainty or loss of control. Require direct expert supervision with free shoulder motion and stop immediately for pinching.
Prerequisites: Understand the stop signal. Require direct expert supervision with free shoulder motion and stop immediately for pinching.
Fallback: Pull only to the waist
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing low cable machine straight bar on cable from below, overhand hands. Lift bar from thighs to upper belly elbows below shoulders then lower.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN import_proposals e ON e.original=m.import_name AND e.source_id=m.source_id
WHERE NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.storage_key=m.file_name);

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
INSERT INTO schema_migrations(version,name) VALUES (135,'gym_cable_rows');

COMMIT;
