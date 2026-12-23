BEGIN TRANSACTION;

-- Do not infer permission from the legacy importer's default audience flags.
-- Preserve local classification changes, explicit age limits and trainer reviews.
CREATE TEMP TABLE raw_imports AS
SELECT e.id,e.canonical_name
FROM exercises e
JOIN exercise_details de ON de.exercise_id=e.id AND de.locale='de'
JOIN exercise_details en ON en.exercise_id=e.id AND en.locale='en'
WHERE e.seed_key IS NULL AND e.min_age IS NULL AND NOT e.archived
  AND e.suitable_for_kids IS NULL AND e.suitable_for_youth IS NULL AND e.suitable_for_adults IS NULL
  AND de.level_1='Bewegungsumfang oder Last reduzieren.'
  AND en.level_1='Shorten the range of motion or reduce the load.'
  AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
    AND r.source_type='dataset' AND r.provider IN ('hasaneyldrm/exercises-dataset','exercisedb.dev'))
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=e.id::VARCHAR)
  AND NOT EXISTS (SELECT 1 FROM exercise_media_assets m WHERE m.exercise_id=e.id AND m.media_type IN ('image','illustration') AND m.review_status<>'rejected');
-- Normalized original instruction sequences and equipment checked against both providers.
-- Keep historical rows and source URLs. Do not merge a locally used or edited copy.
CREATE TEMP TABLE matching_imports AS
SELECT e.id,e.canonical_name,sha256(string_agg(t.locale||t.name||t.instructions,'' ORDER BY t.locale)) AS fingerprint
FROM exercises e JOIN exercise_translations t ON t.exercise_id=e.id
WHERE e.seed_key IS NULL AND NOT e.archived GROUP BY 1,2;

CREATE TEMP TABLE consolidation AS
SELECT l.id AS winner,r.id AS loser
FROM (VALUES
  ('push-up on lower arms','ba1b8b98f55644e94c0af465d4e9341a02a56e670e7b7812967846c54d060386','push-up on lower arms - resistance variation','7366767479dc3f89c9740317e5efecf4e3e2949aab8eaac5aed34dc1ecd2ad4e'),
  ('hanging pike · Import','3c10afeaa31db675d3ebc836ba43eae1db411737833196a331886d3db295f602','hanging pike weak','ea6b616e94813d00f6c6aeb5ac6a5f6b1b0b82433adb64120bbff34d00e911f9'),
  ('suspended abdominal fallout','9833d6baa255aa308e47cf0cb84b432e474ec2913baff0a6969481c0dd82848e','suspended abdominal fallout - inclined variation','c5b62e5d3bad7d8b34b6c8671397707cc65e21c9f17f14c0dc7800b941485cdd')
) v(keeper,keeper_hash,copy_name,copy_hash)
JOIN matching_imports l ON l.canonical_name=v.keeper AND l.fingerprint=v.keeper_hash
JOIN matching_imports r ON r.canonical_name=v.copy_name AND r.fingerprint=v.copy_hash
JOIN raw_imports i ON i.id=r.id JOIN raw_imports kept ON kept.id=l.id
WHERE (SELECT string_agg(equipment_id::varchar,',' ORDER BY equipment_id) FROM exercise_equipment WHERE exercise_id=l.id)=(SELECT string_agg(equipment_id::varchar,',' ORDER BY equipment_id) FROM exercise_equipment WHERE exercise_id=r.id)
 AND (SELECT string_agg(body_region_id||emphasis,',' ORDER BY body_region_id) FROM exercise_body_regions WHERE exercise_id=l.id)=(SELECT string_agg(body_region_id||emphasis,',' ORDER BY body_region_id) FROM exercise_body_regions WHERE exercise_id=r.id)
 AND EXISTS (SELECT 1 FROM exercise_source_references s WHERE s.exercise_id=l.id AND s.source_type='dataset')
  AND NOT EXISTS (SELECT 1 FROM exercise_source_references s WHERE s.exercise_id=r.id AND s.source_type<>'dataset')
  AND NOT EXISTS (SELECT 1 FROM exercise_duplicate_tasks t WHERE t.status<>'open'
    AND ((t.left_exercise_id=l.id AND t.right_exercise_id=r.id) OR (t.left_exercise_id=r.id AND t.right_exercise_id=l.id)))
  AND NOT EXISTS (SELECT 1 FROM exercise_environment_reviews v WHERE v.exercise_id=r.id AND (v.reviewed_by IS NOT NULL OR v.review_status='approved'))
  AND NOT EXISTS (SELECT 1 FROM exercise_progression_relations p WHERE r.id IN (p.exercise_id,p.related_exercise_id))
  AND NOT EXISTS (SELECT 1 FROM training_station_cards p WHERE r.id IN (p.exercise_id,p.item_exercise_id))
  AND NOT EXISTS (SELECT 1 FROM ai_exercise_drafts p WHERE r.id=p.approved_exercise_id)
  AND NOT EXISTS (SELECT 1 FROM user_exercise_favorites v WHERE v.exercise_id=r.id)
  AND NOT EXISTS (SELECT 1 FROM training_items v WHERE v.exercise_id=r.id)
  AND NOT EXISTS (SELECT 1 FROM exercise_media_assets v WHERE v.exercise_id=r.id)
  AND NOT EXISTS (SELECT 1 FROM exercise_image_generation_jobs v WHERE v.exercise_id=r.id)
  AND NOT EXISTS (SELECT 1 FROM club_youth_safety_profile_restrictions v WHERE v.exercise_id=r.id)
  AND NOT EXISTS (SELECT 1 FROM exercise_seed_quality_reviews v WHERE v.exercise_id=r.id);

INSERT OR IGNORE INTO exercise_aliases
SELECT c.winner,t.locale,t.name FROM consolidation c JOIN exercise_translations t ON t.exercise_id=c.loser
UNION SELECT c.winner,a.locale,a.alias FROM consolidation c JOIN exercise_aliases a ON a.exercise_id=c.loser;
UPDATE exercise_source_references SET exercise_id=c.winner FROM consolidation c WHERE exercise_id=c.loser;
UPDATE exercises SET archived=true FROM consolidation c WHERE id=c.loser;
UPDATE exercise_duplicate_tasks SET status='merged',resolution_decision='keep_one',resolved_at=current_timestamp
FROM consolidation c WHERE status='open' AND ((left_exercise_id=c.winner AND right_exercise_id=c.loser)
 OR (left_exercise_id=c.loser AND right_exercise_id=c.winner));
INSERT INTO exercise_duplicate_tasks (left_exercise_id,right_exercise_id,similarity_score,classification,reasons,status,resolution_decision,resolved_at)
SELECT winner,loser,1,'same','Gleiche Bewegung, normalisierte Quellschritte und Ausstattung','merged','keep_one',current_timestamp
FROM consolidation c WHERE NOT EXISTS (SELECT 1 FROM exercise_duplicate_tasks t
 WHERE (t.left_exercise_id=c.winner AND t.right_exercise_id=c.loser) OR (t.left_exercise_id=c.loser AND t.right_exercise_id=c.winner));
-- Only retire a redundant comparison if the retained entry already has the same open comparison.
UPDATE exercise_duplicate_tasks t SET status='ignored',resolution_decision='duplicate_comparison',resolved_at=current_timestamp
FROM consolidation c WHERE t.status='open' AND c.loser IN (t.left_exercise_id,t.right_exercise_id)
 AND EXISTS (SELECT 1 FROM exercise_duplicate_tasks other WHERE other.status='open'
   AND c.winner IN (other.left_exercise_id,other.right_exercise_id)
   AND IF(t.left_exercise_id=c.loser,t.right_exercise_id,t.left_exercise_id) IN (other.left_exercise_id,other.right_exercise_id));
DELETE FROM raw_imports WHERE id IN (SELECT loser FROM consolidation);
DROP TABLE consolidation;
-- Fixed incline, decline and support benches are not interchangeable with a field box.
INSERT OR IGNORE INTO equipment (seed_key,name_de,name_en,quantity_available) VALUES
 ('external-preacher-bench','Curlpult','Preacher bench',0),
 ('external-incline-bench','Schrägbank','Incline bench',0),
 ('external-decline-bench','Negativbank','Decline bench',0),
 ('external-back-extension','Hyperextensionsbank','Hyperextension bench',0);

CREATE TEMP TABLE bench_setup AS
SELECT e.id,CASE
 WHEN contains(t.instructions,'preacher') THEN 'external-preacher-bench'
 WHEN contains(t.instructions,'hyperextension bench') THEN 'external-back-extension'
 WHEN contains(t.instructions,'decline bench') THEN 'external-decline-bench'
 ELSE 'external-incline-bench' END AS gear
FROM raw_imports e JOIN exercise_translations t ON t.exercise_id=e.id AND t.locale='en'
JOIN exercises x ON x.id=e.id AND x.outdoor_suitable IS NULL
JOIN (VALUES
  ('barbell decline bench press','3c93d237a4311dc8616ee063320119091d845e55872bdf0f3ad2b01591030260'),
  ('barbell decline bent arm pullover','db22143cc488b28f486c477400bd6e2a74e809ff6636e913b6e603feb826a506'),
  ('barbell decline close grip to skull press','fef03ba2f89de345ae300dc149f16d0a84891e4add53d83e4b2d170da7f41614'),
  ('barbell decline pullover','5e1c5b6fa10c2959d63abd0d3830a46be99e6a93849409022f198d61a1f5e0d6'),
  ('barbell decline wide-grip pullover','caf6ecc0647dcf3612e78baba1c6908f486dea07bf59c6e6816a13c3ddd885a8'),
  ('barbell incline bench press seated','990e62c15ba28417740bcabb74149fabbb1779e6ce462020e03d8fbe0155dfeb'),
  ('barbell incline close grip bench press','440bd0939368de252e5e7955997efd734f44d38f6fab510242b27893fa472a16'),
  ('barbell incline reverse-grip press','3cf1a3b8a86800fd47ec6d40f4cfa9145467665dd41cdb48fde700dbba733b75'),
  ('barbell incline row','a494e805ef2a920eae24ca831f4fdbfc469e5be2e73e9772163f96544717620a'),
  ('barbell incline shoulder raise','aa18543bf4f6d589066d521df55112b129ea33dfaa9001daef31e2c7c2ac5d68'),
  ('barbell prone incline curl','ee7799b69ee25b68b5dcd27a2900575c3c05224d170f9a04e46105e7649a4e75'),
  ('barbell prone incline curl with intensive','a6010d08123e26a37163a31d4e8a9a329619fa6a5e3b47be1288a9ad5393a26a'),
  ('barbell reverse grip decline bench press','687915316e15944036e3ef404c62276174cac65228e5f186a464af1edc6ade16'),
  ('barbell reverse grip incline bench press','1d52009a312307048b81e0a08d50d3450c1ee4de5ba8e282bfea3450c8660325'),
  ('barbell reverse grip incline bench row','7d526cdda22d535123c93b1cb1006ffdeb99964cfcc5a366ad08926e574e7d76'),
  ('barbell reverse preacher curl inclined','5ebb31c5c7d3e7b8eb80947184f76918d9e6b475ab38d4a6aa40e37fdeaa7d8a'),
  ('decline crunch','428e38bc69499246a78f855dd056880f7398af1af8fd837d6e547a6f4274e151'),
  ('decline sit-up','d2bf486f913dd1cbcdc1481123fc87577d4806b6d8cb33e824e20347343b085a'),
  ('dumbbell alternate hammer preacher curl','d67a661f680bf2bc4154021e0f17140321338d528033612a322edb212f6b6316'),
  ('dumbbell decline fly','82bea5f9b3d2b62d7c68bfaa3e23ff37126fbb64d9be6396b3d577e2034b4c2c'),
  ('dumbbell decline hammer press','f7a8ecd36166f1a6f183b7dfe0d972f67a1278e3bd0c2700f337237986ddf9f4'),
  ('dumbbell decline one arm fly','fb3c38ed6b86205d7887620a4b8c37117247e8e498f910af0240fff0ea6cbd62'),
  ('dumbbell decline one arm hammer press','9614c78033093277c4d91ab29b7e41547e8d0133dc0b2902f16559e8c6250a9f'),
  ('dumbbell decline shrug','dd5d05a4a7dc29c27e409ba8986b5f08b948c081048923a1e2697af2cc410d5d'),
  ('dumbbell decline shrug - rigid variation','10f5557dad90265d00b13db7ef9071fa292177d097ce710f568734e1dbae57ab'),
  ('dumbbell decline triceps extension','df7acd8fb286efd4c1b347383fc93120add73b3007afa20299f44d28b0d37a58'),
  ('dumbbell decline twist fly','b5cef16152f8df7842166ddc58769f97dca783eef95ae738b835ac1c22c74c15'),
  ('dumbbell incline alternate press','eff1bf7d8876b8932c0efb2a4811bf82af347a3709b248ddfe987ab4b7a39e90'),
  ('dumbbell incline biceps curl','09bfab0877b356df6087524339381abbc26c236484c3795a8e6b5431a1e1a8e7'),
  ('dumbbell incline breeding','d9217376a090cce389d32ff6c93c4967a75f513000fdf428489cbf76522fb2ef'),
  ('dumbbell incline fly','bd75cac1a82fba528869927549bb6c2f253dcfd49e6a531e8832c0dff403734c'),
  ('dumbbell incline fly on exercise ball','823a705f2a202d5bcaad34d15453a97146794a1b86f670e6938a35efbd69edc8'),
  ('dumbbell incline hammer curl','037aa6e7619650472886ef961465d729f30814ecd25085949875e981e57d48a0'),
  ('dumbbell incline hammer press','e6c719dea36dcd75924071ea16ca27fcba1e5911dc0da7cb8dc1930e21dccfa1'),
  ('dumbbell incline one arm fly','bfcd8b199b29c96c99d56ba58fc4c85b7820a1661491c12833e95831b62dc9cd'),
  ('dumbbell incline one arm hammer press','41b7f7c1bff742c5af7436c1fd0d4f35a9ca14153fb06bd170289a673b74e96f'),
  ('dumbbell incline palm-in press','327a60296fc9a90b7c38d90267dfee72b9935257dab353186e137ffcf83bd8a4'),
  ('dumbbell incline raise','d6a4444ba47a2ab5f797a9961f83b0543446b53393f901e8c50ea82f4b7dafec'),
  ('dumbbell incline rear lateral raise','f2acc3c00b06ce783813a0db661781bbaff3a75187ecd7bae83bf7135d409c13'),
  ('dumbbell incline row','72892bcc78583c64d4b5b1317bd66feb02151742a1f83b0e59bc522f60830d4e'),
  ('dumbbell incline shoulder raise','0ea5bf5e9c15afc6c36c279f8f433831003fb023a7e67eea088abf755e98773f'),
  ('dumbbell incline shrug','aff8012a8bebc98e2176b2bc4f6e200f181e782a68ba0cfbc442c75f1743486c'),
  ('dumbbell incline triceps extension','2e18ccfca2135710245bd51c08906017864e3313a43d8315b639f3dba3846b9c'),
  ('dumbbell incline twisted flyes','e5f314f30b5976b8e870ce1d6d2ffd0fdaf0d323453a004499ff99618a7a3e6d'),
  ('dumbbell incline two arm extension','ff5ad27fe3568cc22aec1288a353fb0e767a761e56b37d1d5ca08c72af2e5655'),
  ('dumbbell one arm decline chest press','ee734da2c076e40315a3e381a0736004438f79588db3401280a9912337a82ff9'),
  ('dumbbell one arm hammer preacher curl','213570a85952f0c13c567d22b78ccb2ad3d5a25bc016ea9df0815eed65bb4ff9'),
  ('dumbbell one arm incline chest press','1f461d24c393120c92b669351ef95647cdf559c63817b95d397dc5b86575f453'),
  ('dumbbell one arm reverse preacher curl','bb5ba45f82b949e73dac4c879dfbcbcd85057ff9e031c18d5a14ba931f2c4b7b'),
  ('dumbbell one arm zottman preacher curl','3b336bef46aca8f69ff41ba43ade91bde030855cd9e22fe048b12ee76b77eb20'),
  ('dumbbell palms in incline bench press','cd30b7f52b4aef558e9e053bf1db0a76473d859d33d35e19217e8dbde6405388'),
  ('dumbbell reverse grip incline bench one arm row','6d7f39348c5997f9e0d2abd837e69bbe43e2c449598ea416cda9a5e9f6b883e8'),
  ('dumbbell reverse grip incline bench two arm row','a0964d050282e9517b51f31989463cea93a4765b76765fafd0d8d9aaa83535da'),
  ('dumbbell reverse preacher curl','951481f130a1df3740dc3cce32ab48dcb2ec25e6940140ec39b11c5f7e489161'),
  ('dumbbell seated preacher curl','26cec3e7bf7f5aa7dc81ca0b6ac6a990e44552de4766908b40caeaed2e1f2ead'),
  ('dumbbell standing one arm curl (over incline bench)','7457dc8ca686afec432a36ce18ef866d5ad5f47c82ff4eaa417b857d25127253'),
  ('dumbbell standing zottman preacher curl','0a0cd1ddbe4f618c96db648ed4d3226c41344d127258be5fc1167710a7d6c274'),
  ('ez barbell close grip preacher curl','4bcce5b78a1a146ad152ac0f1637aabcbfa6f64db4e0a396f71a4766ee728979'),
  ('ez barbell decline close grip face press','09cfcc0fd0231c043ca0a21cf04f2a87495455f2f3b233fc857f62d737a26e30'),
  ('ez barbell decline triceps extension','771f647d487e5f32c3743a975ba3f71ea6b264ea172ef063b35874f6626ca5fa'),
  ('ez barbell incline triceps extension','bd90c27675bb5c634e659d21c80bb487f288ee013783e0313508419cbd1c1970'),
  ('hyperextension','e6620d73344e673587ffd32434449459c992cc4730a57a2a21a8c3d961a71f21'),
  ('hyperextension (on bench)','fb5b50ab0f99dd6e20e6f7cb72397013f9afcda09c889bf768ff525cbec638fb'),
  ('incline leg hip raise (leg straight)','b290e7199b32cff0db080efa7cce5f52f1bebdd5806df02be1b1fc19d827b172'),
  ('incline twisting sit-up','277d727d92705b9c36cff57e97ed7c4ec821e11c5ab10328df3f7c46282eb63f'),
  ('weighted decline sit-up','d53821acfa01b56800408be31e9887cfc99b81246327b1746e22ddb10b2215a9')
) b(original,fingerprint) ON b.original=e.canonical_name
JOIN matching_imports mi ON mi.id=e.id AND mi.fingerprint=b.fingerprint;

INSERT OR IGNORE INTO exercise_tags (exercise_id,tag_id) SELECT id,'fitnessstudio' FROM bench_setup;
UPDATE exercises SET outdoor_suitable=false WHERE id IN (SELECT id FROM bench_setup);
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM bench_setup);
DELETE FROM exercise_equipment WHERE exercise_id IN (SELECT id FROM bench_setup)
 AND equipment_id IN (SELECT id FROM equipment WHERE seed_key='external-body-weight');
INSERT OR IGNORE INTO exercise_equipment(exercise_id,equipment_id,quantity_required)
SELECT b.id,q.id,1 FROM bench_setup b JOIN equipment q ON b.gear=q.seed_key;
DROP TABLE bench_setup;
-- A completed import is not evidence of beginner suitability.
UPDATE exercises SET risk_level='high',difficulty='advanced',supervision='direct',
  progression_required=true,coordination_complexity='complex'
WHERE id IN (SELECT id FROM raw_imports WHERE canonical_name IN
  ('hanging pike · Import','suspended abdominal fallout','push-up on lower arms',
   'dumbbell incline fly on exercise ball','smith leg press','smith behind neck press',
   'smith standing behind head military press','cable wide grip rear pulldown behind neck'))
 AND risk_level='low' AND difficulty='beginner' AND supervision='normal';
UPDATE exercise_details SET difficulty='advanced',supervision='direct'
WHERE exercise_id IN (SELECT e.id FROM exercises e JOIN raw_imports i ON e.id=i.id
 WHERE e.difficulty='advanced' AND e.supervision='direct' AND e.risk_level='high')
 AND difficulty='beginner' AND supervision='normal';
DROP TABLE matching_imports;

DROP TABLE raw_imports;

-- Keep the original gym names as aliases. Bind each revision to the original instructions.
CREATE TEMP TABLE term_review AS
SELECT e.id,v.* FROM (VALUES
  ('active style cable pushdown','ec76826fe1eead871b55c077a334cb0288258019fec82ca75b62b3e4871da38b','Trizepsdrücken am Kabelzug – dynamische Variante','Dynamic cable triceps pushdown','',''),
  ('alternate lateral pulldown','2722ff0a14c6fdb59ce5f801a145c73514fbf83fa868506235682365b3e3c69b','Latzug im Wechsel am Kabelzug','Alternating cable pulldown','',''),
  ('assisted chest dip (kneeling)','669f6095824ea0686f70d50350d745b640ab5ce5a37b07afdb4d5d83e81b4e9e','Brust-Dips mit Knieunterstützung am Gerät','Machine-assisted chest dips with knee support','',''),
  ('assisted parallel close grip pull-up','0af4839c384f13306498c5f3a1b4ee6c79b4d48c6e73cfb9fdf0110477721d72','Unterstützter Klimmzug im engen Parallelgriff am Gerät','Machine-assisted close neutral-grip pull-up','',''),
  ('assisted pull-up inclined','04a1104331e6bb3d79439159919f418d17638cd871eea5692233c80690750aa0','Unterstützter Klimmzug in Schräglage am Gerät','Inclined machine-assisted pull-up','',''),
  ('assisted standing chin-up','5d34c23cb299748de48e4144c3502d0339c35b2ca7c3e46151a8ca403730cca3','Klimmzug im Obergriff mit Standhilfe am Gerät','Assisted standing overhand pull-up','lats,upper-back,biceps,forearms-grip','pull'),
  ('assisted standing chin-up with focused','332c9f9c8981d13a311e63c5d55a6d1ec23a63185d068f683bdbef439a0728b7','Klimmzug im Obergriff mit Standhilfe – Zusatzvariante','Assisted standing overhand pull-up – alternate version','lats,upper-back,biceps,forearms-grip','pull'),
  ('assisted triceps dip (kneeling)','73f3c5c4c67f1dcc7f77c2082f2020fb152fe0d29caff0ed2de6771e6a549777','Trizeps-Dips mit Knieunterstützung am Gerät','Machine-assisted triceps dips with knee support','',''),
  ('assisted wide-grip chest dip (kneeling)','ec8e5a580aed5aa9175c8d8c35e5c3a0598a57d87854029cfb77d719734452c2','Breite Brust-Dips mit Knieunterstützung am Gerät','Wide machine-assisted chest dips with knee support','',''),
  ('cable alternate shoulder press','3a60e9b594569445e120f347778d7c60dd39cca1f742c48ac8e1895e0ba4d64f','Schulterdrücken im Wechsel am Kabelzug','Cable alternate shoulder press','',''),
  ('cable alternate triceps extension','c765b15b2b318bddc5dba1717cef654af4337d65cc746c7b66a682815e4e240d','Trizepsstrecken im Wechsel am Kabelzug','Cable alternate triceps extension','',''),
  ('cable assisted inverse leg curl','22c83676ecb1fee2566ffa67b5942980a74144052f8c42abeb45d0e6f8fc27da','Beinbeugen mit Fußschlaufen am Kabelzug','Cable leg curl with ankle attachment','hamstrings,calves','pull'),
  ('cable bar lateral pulldown','61fa992632f1f3c3ec8a4873d87a70eaa9042c848c9c58d664dea747ce118929','Latzug mit Stange am Kabelzug','Cable bar lateral pulldown','',''),
  ('cable bench press','c1252aae1b762e132a20ecd0220135fed4d6df7d4ef0db3ccd87d71d92a0c2d0','Bankdrücken am Kabelzug','Cable bench press','',''),
  ('cable concentration curl','2592fff6a0e713a14404f567509c1dfbcb4fa3f91b80b5e51f905343a5efdc8f','Konzentrationscurl am Kabelzug','Cable concentration curl','',''),
  ('cable concentration extension (on knee)','feeed2b4239461a5e1d4ab25e59b22dfcf28cd42740f2bd676187fbc766276ca','Trizepsstrecken mit Ellenbogen am Knie am Kabelzug','Cable concentration extension (on knee)','',''),
  ('cable cross-over lateral pulldown','f685efca018654f87986bb5bce76d1826e763556841ccf81199c87eed2c6398b','Überkreuzter Latzug am Kabelzug','Cable cross-over lateral pulldown','',''),
  ('cable cross-over revers fly','7b5d504a8d2f77755036e1bae7f251c459f2e9f0704713938d4063a63b6a2587','Rückwärtiges Armöffnen mit gekreuzten Seilen am Kabelzug','Crossed-cable reverse fly','',''),
  ('cable cross-over variation','cdfda4f0d4cd37f218bfbb6b9d54eff28b9b9e3f6be2ad9aaae2e251daa0258b','Überkreuzziehen am Kabelzug','Cable cross-over variation','',''),
  ('cable deadlift','4f8fc59b53cd622e62323341a307293677cece155b4beb0d6263ab2ffebe4bcd','Kreuzheben am Kabelzug','Cable deadlift','',''),
  ('cable decline fly','26fa6118d1d65798d2ee071386f54d7766f5fbb40a91feab06c870cd7bd30457','Fliegende auf der Negativbank am Kabelzug','Cable decline fly','',''),
  ('cable decline one arm press','bfa70258ac24f484707756f60ee081af7489d70a4f4145ab55545f4f565a2205','Einarmiges Drücken auf der Negativbank am Kabelzug','Cable decline one arm press','',''),
  ('cable decline press','0a2e0eb9e822da5f8332b0615439c26954c8a65ad1a74e44664dda6c349bb447','Drücken auf der Negativbank am Kabelzug','Cable decline press','',''),
  ('cable drag curl','9482ba0c65f3bf37ee7143d6cabe9a21d903c3422865c8c0600343ac3cedca49','Bizepscurl mit nach hinten geführten Ellenbogen am Kabelzug','Cable drag curl','',''),
  ('cable forward raise','0e5cc9da349af6f0153c617a1cc0faf787b649d9de0ddaebc23bdb3535a2d0e7','Armheben nach vorne am Kabelzug','Cable forward raise','',''),
  ('cable front raise','933f815c076ea1deb1968aaff755756b0508ae437debac1c8a702b08dc996888','Frontheben am Kabelzug','Cable front raise','',''),
  ('cable front shoulder raise','55539ea7aa649ae3b6a0a9c7e5b6d28c77e507d3b32a19f9143c645ed2378bce','Frontheben im Obergriff am Kabelzug','Overhand cable front raise','',''),
  ('cable hammer curl (with rope)','8f38a3bd33aee06da2d21f2022f5149352e93a02f1a2fa5c4a3bed5b9d61ea4a','Hammercurl mit Seil am Kabelzug','Cable hammer curl (with rope)','',''),
  ('cable high pulley overhead tricep extension','681c369fe2f12cae6c729ed7d981216a0e0fc3fe9f4b5ddbdefec837a2342f85','Trizepsstrecken über Kopf am oberen Block am Kabelzug','Cable high pulley overhead triceps extension','',''),
  ('cable hip adduction','cd7c4a6222b546825689617aa36bf4d07574ac7d4dcdb54c569748c6436b620e','Bein nach innen führen am Kabelzug','Cable hip adduction','adductors,hips','pull'),
  ('cable incline bench press','273538d43896cb946de228965e37e2db3059b753a508b63054c20f544a9d657f','Schrägbankdrücken am Kabelzug','Cable incline bench press','',''),
  ('cable incline bench row','97b8f4b7a9559c6acdab8370e4ec64ad0085824edf36481bb6e73e69dc621bcd','Rudern an der Schrägbank am Kabelzug','Cable incline bench row','',''),
  ('cable incline bench row - elite variation','331806b0bfa316984077151da3210d3c1f1174f62bbc1e6fc50a819dc1f8f21a','Rudern an der Schrägbank – Zusatzvariante am Kabelzug','Incline bench cable row – alternate version','',''),
  ('cable incline fly','e65935a46972ad4efc092fb59bbcc8856e5ad2db76b60bddf261ad4675dc1bf5','Fliegende auf der Schrägbank am Kabelzug','Cable incline fly','',''),
  ('cable incline fly (on stability ball)','8bf4903083698e79d19a81b5a436d29f592063633b1dc39969d34fc149a942c5','Fliegende in Schräglage auf dem Gymnastikball am Kabelzug','Cable incline fly (on stability ball)','',''),
  ('cable incline pushdown','aa94783ba99a4bd8ea0a8cdd1fe754486f6e0769b845ce5771d8239c4bd1690d','Trizepsdrücken in Schräglage am Kabelzug','Cable incline pushdown','',''),
  ('cable incline triceps extension','ee27533e713c5a5a901e3ed4bfee231e3e170b7d3fde371bae8d7c572dfa357b','Trizepsstrecken an der Schrägbank am Kabelzug','Cable incline triceps extension','',''),
  ('cable judo flip','5b62a4e1b7ba66b4a42f168f0615b7f0985ef177f70d8b312abe3a6474916096','Judowurf-Bewegung am Kabelzug','Cable judo flip','',''),
  ('cable judo flip with static','054b5b74b6937cc90300a595b86e37282048380abb72639093ff82561a527ac0','Judowurf-Bewegung – Zusatzvariante am Kabelzug','Cable judo turn – alternate version','',''),
  ('cable kickback','cd50e74a0bd88ed94dbe1c36dfbb9d739846f2fa80bb5fdd34be4126f9dd1cb5','Trizeps-Kickback am Kabelzug','Cable kickback','',''),
  ('cable kneeling crunch','4da3c3a3119f8f137e9c6f5878a1debe64621aa57d49b83c5694e476de7b2b7b','Crunch im Knien am Kabelzug','Cable kneeling crunch','',''),
  ('cable kneeling crunch - gentle variation','3bc3b35336573206ef3ced31817b71bb77acc4210a686f95060b257ae4883a63','Crunch im Knien – sanfte Variante am Kabelzug','Cable kneeling crunch - gentle variation','',''),
  ('cable kneeling rear delt row (with rope) (male) expanded','4bb7af9c63d8e469894738874b6a7e52891be0f8a93bd23e3331dc6306b787b0','Rudern im Knien mit Seil für die hintere Schulter am Kabelzug','Kneeling rope row for rear delts','',''),
  ('cable kneeling triceps extension','7cc31a359c896eff686d35811415b47cc1383d3f2825585a1ae8e4f9a0e8c398','Trizepsstrecken im Knien am Kabelzug','Cable kneeling triceps extension','',''),
  ('cable lat pulldown full range of motion','1241416bdd11a96eef2605e0f8d22492bcdfe8d1c6182326dfa293bdcc6f240a','Latzug mit vollem Bewegungsweg am Kabelzug','Cable lat pulldown full range of motion','',''),
  ('cable lateral pulldown (with rope attachment) core','c4ff9ef5e1d8293675725d2907a595fe0055764e9da9d595a0c223a42ae84f2d','Latzug mit Seil am Kabelzug','Cable lat pulldown with rope','',''),
  ('cable lateral pulldown with v-bar','e7cde63d021ffb289d3ac4233f2a3bc75c2f7d4c7538c39c0d9c9990b766a511','Latzug mit V-Griff am Kabelzug','Cable lateral pulldown with V-bar','',''),
  ('cable low fly','ffb0f2e07cee48fc4144440225011943ba0cbeeab890f0ea7feefb40439164a2','Fliegende von unten am Kabelzug','Cable low fly','',''),
  ('cable low seated row controlled','94d52564635561bc12360cd4edb42ab5a36de51c8a7c466ac7648f338df6f7e6','Kontrolliertes Rudern im Sitzen am tiefen Block am Kabelzug','Controlled low seated cable row','',''),
  ('cable lying bicep curl','d5809c95f14e2ec0bdf3ee5a11908735813fd962cf125c9d3026c57a751e9a32','Bizepscurl im Liegen am Kabelzug','Cable lying bicep curl','',''),
  ('cable lying close-grip curl','f9e2dad624a961f5872ad4decc426b49d8acfb4dd03c53d0252e2defdf328b02','Bizepscurl im Liegen mit engem Griff am Kabelzug','Cable lying close-grip curl','',''),
  ('cable lying extension pullover (with rope attachment)','5ce0fe1aa50ab6085185abfef655efe636c9318eb36f2de4bb0d4841fd478563','Überzug im Liegen mit Seil am Kabelzug','Cable lying extension pullover (with rope attachment)','',''),
  ('cable lying fly','a5bba6450c9acd9171ac0952512412291110562a495cb50d2baae4c19b3cecdf','Fliegende im Liegen am Kabelzug','Cable lying fly','',''),
  ('cable lying triceps extension v. 2','384c180e81c211b56f5c62033c6271a4fe6d82cb4af57b412a76bb542fc09063','Trizepsstrecken im Liegen – Variante 2 am Kabelzug','Cable lying triceps extension v. 2','',''),
  ('cable middle fly','586b29290e50d892dda676e03b3ae2a90054163e868a31779566b28f5cbd775f','Fliegende auf Brusthöhe am Kabelzug','Cable middle fly','',''),
  ('cable one arm curl','89bdad7c19042ed446511404e724a36c01ac44a98f4731db248aab859ab584de','Einarmiger Bizepscurl am Kabelzug','Cable one arm curl','',''),
  ('cable one arm decline chest fly','5e45ad71acc1fb9060cc3fb114739ee7322eb401af8b87f1e79d70225d72eeff','Einarmige Fliegende auf der Negativbank am Kabelzug','Cable one arm decline chest fly','',''),
  ('cable one arm incline fly on exercise ball','eb70d68cc90d6276aa43c3969774904b8110dda33d5aecb7e953ff3b50ad7e26','Einarmige Fliegende in Schräglage auf dem Gymnastikball am Kabelzug','Cable one arm incline fly on exercise ball','',''),
  ('cable one arm incline press','86ef24221bd4e7bf82ebe1ce760307734e1e44eb47f4d3c1ff530490ccfcd5ce','Einarmiges Schrägbankdrücken am Kabelzug','Cable one arm incline press','',''),
  ('cable one arm incline press on exercise ball','1be6b960c77cf0b6ff32d0fd54d8560f2a6c86cc1049d07dc68d3d737eec09c5','Einarmiges Schrägdrücken auf dem Gymnastikball am Kabelzug','Cable one arm incline press on exercise ball','',''),
  ('cable one arm incline press with rigid','b445af087665c05d3a8701b99bcf691aed023c9a5973a3c2a880ecb43c0f8a03','Einarmiges Schrägdrücken mit stabilem Rumpf am Kabelzug','Single-arm incline cable press with steady torso','',''),
  ('cable one arm lateral bent-over','a638fbc56a17b803967370e7abfdebcf72708c99cbd219c71ba8039f35befdd9','Vorgebeugtes einarmiges Seitheben am Kabelzug','Cable one arm lateral bent-over','',''),
  ('cable one arm pulldown','3c2b6924ef6477e23a86f7b3ca677d3bb1b8050616679c9eb4a8c437d27fd134','Einarmiger Latzug am Kabelzug','Cable one arm pulldown','',''),
  ('cable one arm reverse preacher curl','8b963c68eeee479dd20b99be8be04c9d5edf5c5425c13f78dd1b4aa3d416e966','Einarmiger Curl im Obergriff mit Armauflage am Kabelzug','Cable one arm reverse preacher curl','',''),
  ('cable one arm straight back high row (kneeling)','9f2e0baf0eeb115c5c6b3d92ca03f09c5a229ea1ea159750921057a6dc3d6380','Einarmiges hohes Rudern im Knien am Kabelzug','Cable one arm straight back high row (kneeling)','',''),
  ('cable one arm tricep pushdown','9c2cc4f828672d87b58217c5155b1663f311a85578cbd6da9902a04ad0bdfdba','Einarmiges Trizepsdrücken am Kabelzug','Cable one arm triceps pushdown','',''),
  ('cable overhead curl','d6314c9a00ff55ec1ffdd86eba180b64dff5dc185518118528fba0d2a2487bb6','Bizepscurl über Kopf am Kabelzug','Cable overhead curl','',''),
  ('cable overhead curl on exercise ball','8e6d3b0eb1bb710a6d497855becdbb7fc0eb4773b171a5075ab2e793dfe0ef6e','Bizepscurl über Kopf auf dem Gymnastikball am Kabelzug','Cable overhead curl on exercise ball','',''),
  ('cable overhead triceps extension (rope attachment)','7ff6adf758fb12ab9dcc03ac35a7e14e483aa4fa104e56e65a603e28ae9877bb','Trizepsstrecken über Kopf mit Seil am Kabelzug','Cable overhead triceps extension (rope attachment)','',''),
  ('cable preacher curl','34caa74ff6221472607c6901e78e6d4a27b0103225d1509929fbc0b7312190c3','Bizepscurl mit Armauflage am Kabelzug','Cable preacher curl','',''),
  ('cable press on exercise ball','681814285aab4617b3d8ed86f884f29f992f5f138dfcbaed64eaeeac79fb43b0','Brustdrücken auf dem Gymnastikball am Kabelzug','Cable press on exercise ball','',''),
  ('cable pull through (with rope)','117f99b923254f09ffd9be2305589aaf01c59ce59d1e80f9f99218c2908cad31','Durchziehen des Seils zwischen den Beinen am Kabelzug','Cable pull through (with rope)','',''),
  ('cable pulldown','e7c5eb5a12abb6a177e23e93f19d39f6460266040aac9798998b81d625998e02','Latzug am Kabelzug','Cable pulldown','',''),
  ('cable pulldown (pro lat bar)','ece084dac5e76f1294384bcca9b619f91e6e72820a1dd0d7e236d76d16b6bd73','Latzug mit breiter Griffstange am Kabelzug','Cable pulldown (pro lat bar)','',''),
  ('cable pulldown bicep curl','1166371640811d38246e8e9bbdf0fc9927d287535824fd20107a8e4caffe2d2f','Bizepscurl von oben am Kabelzug','Cable pulldown bicep curl','',''),
  ('cable pushdown','f574910661570c9c12c214287bde35d3173c2d362cbad854a1e9b6c73a271230','Trizepsdrücken am Kabelzug','Cable pushdown','',''),
  ('cable pushdown (straight arm) v. 2','fe5308713755c1746a0ecc4a934947fe140a2b14f1cdf579f94cf3a5af6e9846','Drücken mit gestreckten Armen – Variante 2 am Kabelzug','Cable pushdown (straight arm) v. 2','',''),
  ('cable pushdown (with rope attachment)','a90c1cf86d2bb66879ea2d65d0bc635d538139783c6123de21f2ec6c96abfd21','Trizepsdrücken mit Seil am Kabelzug','Cable pushdown (with rope attachment)','',''),
  ('cable rear delt row (stirrups)','25d02dd6de7d8e8b42467a6b574071334959b5005f7f9589338c84b74bf6459d','Rudern mit Einzelgriff für die hintere Schulter am Kabelzug','Cable rear delt row (stirrups)','',''),
  ('cable rear delt row (with rope)','e5966c462ae6e9b99db35049ce3269b8e6657a0fe23ab08b8b281477fa5103d1','Rudern mit Seil für die hintere Schulter am Kabelzug','Cable rear delt row (with rope)','',''),
  ('cable rear drive','456d1dc5fcb817f8f9814043bc371e7031789b6257f30d03f63e7198f1db1926','Zug nach hinten am Kabelzug','Cable rear drive','',''),
  ('cable rear pulldown','8d7bb023caa6e5231aacb68ed1b9138af506d08ce23d45a656fad8120e43fcb5','Latzug nach hinten am Kabelzug','Cable rear pulldown','',''),
  ('cable reverse grip triceps pushdown (sz-bar) (with arm blaster)','d748bbc1712ca05600fd2cd77023b4e46f7d8dd028584a74129db172bd0cbce3','Trizepsdrücken im Untergriff mit SZ-Stange und Armstütze am Kabelzug','Cable reverse grip triceps pushdown (sz-bar) (with arm blaster)','',''),
  ('cable reverse wrist curl','8afdc2c13769e630bfc7b646fc856e9bf4470052cf6cf375b319f28702c6f55e','Handgelenkstrecken am Kabelzug','Cable reverse wrist curl','',''),
  ('cable reverse-grip pushdown','a4cdeaf4836db36728d7fa84f26f17b2acaa3a3473a8050cf15541a091759bcd','Trizepsdrücken im Untergriff am Kabelzug','Cable reverse-grip pushdown','',''),
  ('cable reverse-grip straight back seated high row','7bf916a49b215da4d487282f8be9dbc78b43d66ab24a8786c63d73ab0d9964bf','Hohes Rudern im Sitzen und Untergriff am Kabelzug','Cable reverse-grip straight back seated high row','',''),
  ('cable rope crossover seated row','7871aa166ac16a94bec66b87dc00534b3e7515933e6e1febe6f1eacd99f7fa8e','Überkreuztes Rudern im Sitzen mit Seil am Kabelzug','Cable rope crossover seated row','',''),
  ('cable rope extension incline bench row','a234cc617be5af690c2552683923b2286b008a735da84b112c7f22e109d2cae3','Rudern mit Seil an der Schrägbank am Kabelzug','Cable rope extension incline bench row','',''),
  ('cable rope hammer preacher curl','d7e1021c076cda3a50849e1008bd7a65ed3d856dfbbac7a1162cad236c491fff','Hammercurl mit Seil und Armauflage am Kabelzug','Cable rope hammer preacher curl','',''),
  ('cable rope incline tricep extension','a282deab988679be5285bb46c9f63f1c1f68f9b4927b1aa9846d5b09df0b59e1','Trizepsstrecken mit Seil auf der Schrägbank am Kabelzug','Cable rope incline triceps extension','',''),
  ('cable rope incline tricep extension - reverse variation','20058ed5eb17982d713e23a1a4c8e12a7dddbc8b6e918dcbb5a549c051442229','Trizepsstrecken mit Seil auf der Schrägbank – Griffvariante am Kabelzug','Cable rope incline triceps extension - reverse variation','',''),
  ('cable rope lying on floor tricep extension','d046aed1e65a1577e9dcd4ac203934e2bcbc82cd291cc8cca340c2b45a0ebde0','Trizepsstrecken mit Seil in Bodenlage am Kabelzug','Cable rope lying on floor triceps extension','',''),
  ('cable rope one arm hammer preacher curl','52f32cbcbf65adbf9c0d4b87a99c517c033412f50378e241703efd4cdadc7458','Einarmiger Hammercurl mit Seil und Armauflage am Kabelzug','Cable rope one arm hammer preacher curl','',''),
  ('cable russian twists (on stability ball)','1d13bd1021c73c006e3c6e5a17898f6f3ee7e12058c5edf4e00f6af3801f2a10','Rumpfdrehung auf dem Gymnastikball am Kabelzug','Cable russian twists (on stability ball)','',''),
  ('cable seated chest press','5ec54449f25842c280fd10f2ca8690da05fd95b3643b4ec647b8291f020b833b','Brustdrücken im Sitzen am Kabelzug','Cable seated chest press','',''),
  ('cable seated crunch','e420b54b90da9e0c6f6ee75f7c3218decd5620b60ff3a91640d970234104f835','Crunch im Sitzen am Kabelzug','Cable seated crunch','',''),
  ('cable seated curl','8e3718863ac70869a210614d6a26b402abc5b7dff0ef69603704c1473bc307d1','Bizepscurl im Sitzen am Kabelzug','Cable seated curl','',''),
  ('cable seated high row (v-bar)','a110ec9ca44d2e54955ee06b907c96330e29db570193e7174680e7e8a3f09c96','Hohes Rudern im Sitzen mit V-Griff am Kabelzug','Cable seated high row (V-bar)','',''),
  ('cable seated one arm alternate row','704b907c4640726e999b23ab02c6956ee7476fc713a3b9832b257ba8cb18fb31','Einarmiges Rudern im Sitzen im Wechsel am Kabelzug','Cable seated one arm alternate row','',''),
  ('cable seated one arm concentration curl','a0cbb6d7402a030469d2b41052ea5105990e992cdad539827e4b0ced973d9cef','Einarmiger Konzentrationscurl im Sitzen am Kabelzug','Cable seated one arm concentration curl','',''),
  ('cable seated rear lateral raise','1929d96d227ae876c70d45e73965b18f322155b2b5ede1167f552b3a0d4b1c6e','Vorgebeugtes Seitheben im Sitzen am Kabelzug','Cable seated rear lateral raise','',''),
  ('cable seated row with reverse','f26d30463764c92b66f05cb0fdc16602bfcc71d41cd2919fe7daa50a552729c1','Rudern im Sitzen im Obergriff am Kabelzug','Seated overhand cable row','',''),
  ('cable seated shoulder internal rotation','7b94d3f202b9a57effd28a2ad59cb19f60bb1e19dfbec67395ecb12a7dd2431e','Schulterinnenrotation im Sitzen am Kabelzug','Cable seated shoulder internal rotation','',''),
  ('cable seated twist','b1cfb15ec29d5f869759217179b379ac731309f59b13aa40e16337f878257f28','Rumpfdrehung im Sitzen am Kabelzug','Cable seated twist','obliques,abs,core','rotate'),
  ('cable seated wide-grip row','74f15833d8e1f38591e870ebff4012e534abc1039c859284977444f7a8b05c09','Breites Rudern im Sitzen am Kabelzug','Cable seated wide-grip row','',''),
  ('cable shrug','ed30eba06e1e48655919ea9ee1f12d9f0527ab55e596e1d40f23a34216ca846d','Schulterheben am Kabelzug','Cable shrug','upper-back,shoulders','pull'),
  ('cable side bend','be3de780aadef65d254fbd3c929dfcdf9713fd16241a1d3f9e29538d718248c2','Seitneigung am Kabelzug','Cable side bend','',''),
  ('cable side bend crunch (bosu ball)','00edd3d997f4da342fb176f950dd8653cd7ab549f23d4224661cb811af5f119f','Seitlicher Crunch auf der Balance-Halbkugel am Kabelzug','Cable side bend crunch (balance dome)','',''),
  ('cable side crunch','ace600b7b90a428d21bd2b21481e2fcce233eff55ed936bd24934cba2e065ef7','Seitlicher Crunch am Kabelzug','Cable side crunch','',''),
  ('cable squat row (with rope attachment) heavy','4f020be74db1f5aba630e86e2644116453dfda6e7e1ad654426cd82b41d9fb3e','Kniebeuge mit Rudern am Seil am Kabelzug','Cable squat row with rope attachment','',''),
  ('cable squatting curl','d28a87b3903606ddefeb9aa24a6b7c47a9869b1e31d83729bdd785cf25af1870','Bizepscurl in der Hocke am Kabelzug','Cable squatting curl','',''),
  ('cable standing back wrist curl','5b8cc2f622a4e03c45204d1a5b115fb0e13474846475dc9053117ca263df16e7','Handgelenkstrecken im Stand am Kabelzug','Cable standing back wrist curl','',''),
  ('cable standing calf raise','46f4df86cef9bcd6367e3b09043f4187a916d153e9b839afec7dce5a904360fb','Wadenheben im Stand am Kabelzug','Cable standing calf raise','calves,ankles-feet','push'),
  ('cable standing cross-over high reverse fly','7d9ebffbd9a1d578bd8a298b94d34820e04d4bb18da6f6439538c311b60ad843','Rückwärtiges Armöffnen im Stand mit gekreuzten Seilen am Kabelzug','Cable standing cross-over high reverse fly','',''),
  ('cable standing crunch','d2ee6619c6ff7a23268411dd1db06492525428b03edc0150fa58170d5c367be1','Crunch im Stand am Kabelzug','Cable standing crunch','',''),
  ('cable standing crunch (with rope attachment)','7ffe30ef8e2f16eb59960a2a4bf983dab36cd1e00de79c56a9cfdb3c90ca6cde','Crunch im Stand mit Seil am Kabelzug','Cable standing crunch (with rope attachment)','',''),
  ('cable standing fly','a6a9c08aaa29c0dabf14c9227e5ac5f851a93535604c925b545ab771bf4131c5','Fliegende im Stand am Kabelzug','Cable standing fly','',''),
  ('cable standing hip extension','8ccdd022c1b185a3d5fd8e2253210baceccfeb755845e55c39f7fd9fe48ffbba','Hüftstreckung im Stand am Kabelzug','Cable standing hip extension','glutes,hamstrings,core','hinge'),
  ('cable standing inner curl','0d3de9c411bc6cd76565a581c3742cef871badf0decf56684ca60f075f44010a','Bizepscurl nach innen im Stand am Kabelzug','Cable standing inner curl','',''),
  ('cable standing lift','18e2cf12f1b234b22288a5b073f3a42112a8798fa47a6da0b0449cc3b0e8f4a3','Anheben im Stand am Kabelzug','Cable standing lift','',''),
  ('cable standing one arm triceps extension','3c3d868480485e2dc3598c3a41972c9d61677c7322c981da4ef15fafccec4eef','Einarmiges Trizepsstrecken im Stand am Kabelzug','Cable standing one arm triceps extension','',''),
  ('cable standing one leg calf raise','c58338d6c6ef49d49c8530df743fb0e3b16d4b070021608bac7dfae77435192d','Einbeiniges Wadenheben im Stand am Kabelzug','Cable standing one leg calf raise','calves,ankles-feet','push'),
  ('cable standing pulldown (with rope)','2f45683b6d04f5206214a820d85fa812dfffb5c4f217d3fad6b7199612fa47ff','Latzug im Stand mit Seil am Kabelzug','Cable standing pulldown (with rope)','',''),
  ('cable standing reverse grip one arm overhead tricep extension','adbdabb28ff4b5712a41265c9ddefbb3407982a6cfd61fdbd8c8ecffef9e9094','Einarmiges Trizepsstrecken über Kopf im Untergriff am Kabelzug','Cable standing reverse grip one arm overhead triceps extension','',''),
  ('cable standing shoulder external rotation','c8092ca2a663a12fd837b909807f22fd03b6fb5b22a5d49a4532e638523ef635','Schulteraußenrotation im Stand am Kabelzug','Cable standing shoulder external rotation','',''),
  ('cable standing twist row (v-bar)','4822d643f61b6e6995a5b2cad9bd1bef759fb1c4811d4425753daa04d34efc31','Rudern mit Rumpfdrehung im Stand und V-Griff am Kabelzug','Cable standing twist row (V-bar)','',''),
  ('cable standing up straight crossovers','3c07dd493c73a36ecef5f0c6df87756e4c81ea830bb7d471bcca3bc28a0eec62','Überkreuzziehen im aufrechten Stand am Kabelzug','Cable standing up straight crossovers','',''),
  ('cable straight arm pulldown','e6bdd3aa28d64f38837f86a6e8b39ac345c3aad4985624a5207ab82ac0fc2cac','Latzug mit gestreckten Armen am Kabelzug','Cable straight arm pulldown','lats,shoulders,triceps,core','pull'),
  ('cable straight arm pulldown (with rope)','02f3ccce15965a9984a5213951045b5522a8be59a5777e7294035b5561efcef0','Latzug mit gestreckten Armen und Seil am Kabelzug','Cable straight arm pulldown (with rope)','lats,shoulders,triceps,core','pull'),
  ('cable straight back seated row','3efaefd40c99aa44a8d1547da7534160ba304453794f25bb09015559ec1e6ab9','Aufrechtes Rudern im Sitzen am Kabelzug','Cable straight back seated row','',''),
  ('cable supine reverse fly','a279c7098449278b67f86f0de1360bb09955051bde226b613f15b14fa36d3cb5','Rückwärtiges Armöffnen in Rückenlage am Kabelzug','Cable supine reverse fly','',''),
  ('cable thibaudeau kayak row','69671793f2ff5fb7d1a4dafff57660e25c7193a977223c7907c8c3192fe34fe6','Kajakzug am Kabelzug','Cable thibaudeau kayak row','',''),
  ('cable triceps pushdown (v-bar) (with arm blaster)','48e909b6d52213041a5a92e41e98fcef36a29bec0bf8056a2af3423ace1459f9','Trizepsdrücken mit V-Griff und Armstütze am Kabelzug','Cable triceps pushdown (V-bar) (with arm blaster)','',''),
  ('cable tuck reverse crunch','64ca632c93dad38aebd67ff86174e80e9c0b0941058fa7da1f19e87cb6278a03','Umgekehrter Crunch mit Kniezug am Kabelzug','Cable tuck reverse crunch','',''),
  ('cable twist','8c21ddf7017a43733dcf948c542fed2745bf0347c8f85361a6580ea2af4d797c','Rumpfdrehung am Kabelzug','Cable twist','obliques,abs,core','rotate'),
  ('cable twist (up-down)','d676ceb2404dfe2baed64d604c01599a1035715276d640581cf06d7a5fddb33c','Rumpfdrehung von oben nach unten am Kabelzug','Cable twist (up-down)','obliques,abs,core','rotate'),
  ('cable twisting pull','7e4ad37dba855310f12d7d5655937ec42ace55451ec3bfe2cd656ce5a0c671d8','Zug mit Rumpfdrehung am Kabelzug','Cable twisting pull','',''),
  ('cable twisting pull with intensified','caeda0df42f476e29d324e49d5d4334fded74e5487e592d96109996a8b5cc3e6','Zug mit Rumpfdrehung – Zusatzvariante am Kabelzug','Rotational cable pull – alternate version','',''),
  ('cable two arm curl on incline bench','eb414509730e5e0f2d3b9150beb02da1289322976d28ff72a997826e48633a1e','Beidarmiger Curl auf der Schrägbank am Kabelzug','Cable two arm curl on incline bench','',''),
  ('cable two arm tricep kickback','138fab2f6dad5933df5867e28a193da24cdfdce85b4df2e5a4e05d446cfc7a78','Beidarmiger Trizeps-Kickback am Kabelzug','Cable two arm triceps kickback','',''),
  ('cable underhand pulldown','01308631bf3769783ca45c4222af2626f1fb5e736ddcc3b41aa290621e8e4012','Latzug im Untergriff am Kabelzug','Cable underhand pulldown','',''),
  ('cable upper chest crossovers','29bd1e8395b7123effc7c4fdcb24f208894f28670e1c9de1bd0766e9528ed4b8','Überkreuzziehen zur oberen Brust am Kabelzug','Cable upper chest crossovers','',''),
  ('cable upper row','9f70d828aaf4e9d84ab9f37fd7ed6dc1e669057ecdabda7d912b1f42fcf63c62','Hohes Rudern am Kabelzug','Cable upper row','',''),
  ('cable upright row','097cbe8c4d053e99d4e172ceff157d31e96183dea55a13db036f9c83f0c18203','Aufrechtes Rudern am Kabelzug','Cable upright row','',''),
  ('cable wide grip rear pulldown behind neck','31d35cb69ded8ecc3fa8bc69c13469f0c908002d56622810377fd815deca45cd','Breiter Latzug hinter den Kopf am Kabelzug','Cable wide grip rear pulldown behind neck','',''),
  ('cable wrist curl','27ada7a437662d6b04d2e6c97478279ba657c07944f410f672566d8ed7212d15','Handgelenkbeugen am Kabelzug','Cable wrist curl','',''),
  ('cycle cross trainer','f8175d5a22c0317c520f66e7dbae2e02ef54bf050b95b258e41b29ec7f0d0813','Treten am Sitz-Crosstrainer','Seated cross trainer pedalling','full-body,quadriceps,glutes,hamstrings,calves','mixed'),
  ('deep smith machine reverse decline close grip bench press','e9981a07f3d14de5a89beddec16f62a64ab8c7278acf49381840a14097fddca3','Enges Negativbankdrücken an der Multipresse – tiefe Variante','Deep close-grip decline press on Smith machine','',''),
  ('flexible cable triceps pushdown (v-bar)','e453d68774ba2c777f4e8fc964de0474a580334947383e56b8a5ca8d794bfdc8','Trizepsdrücken mit V-Griff am Kabelzug','Cable triceps pushdown with V-bar','',''),
  ('gentle style cable pulldown (pro lat bar)','b6e80e3ac2a7009f4a92548b585150eaf0170c7d3cfb7769f2ad59173b2e7e9e','Sanfter Latzug mit breiter Griffstange am Kabelzug','Gentle wide-bar cable pulldown','',''),
  ('glute-ham raise','31a8c6f6d82201d88bb60ad07a5ebb2c17865982738cd9b85dc1bfca4861765c','Beinbeugen mit Rumpfheben am Glute-Ham-Gerät','Glute-ham raise on developer','hamstrings,glutes,lower-back,core','hinge,pull'),
  ('hack calf raise','309198eb0529871bdb292740c0e416562a8bb5f3574dcbfb732f85d8c8a3fa69','Wadenheben am Hackenschmidt-Gerät','Hack machine calf raise','calves,ankles-feet','push'),
  ('hack one leg calf raise','5fe19aadd2ca5e5b7127323c95b4d2b624c2e29ded5ba25e32e5761aad7a93a2','Einbeiniges Wadenheben am Hackenschmidt-Gerät','Single-leg hack machine calf raise','calves,ankles-feet','push'),
  ('inverse leg curl (on pull-up cable machine)','a667f3de189eabc8da5ccd731f40b2a29bca36f5ccd0917d116756fdfb13e0a2','Beinbeugen in Bauchlage mit Fußschlaufen am Kabelzug','Prone cable leg curl with ankle straps','hamstrings,calves','pull'),
  ('inverted style smith seated shoulder press','c2f55187f07b399d847b9e64c80a39e706ae2f7f982166aabe7d4036657eadfa','Schulterdrücken im Sitzen an der Multipresse – Zusatzvariante','Seated Smith machine shoulder press – alternate version','',''),
  ('lever alternate leg press','460b1e0f270d06ec4400db3243e44be6a73301adfb14675c6f17845a1468c3f1','Beinpresse im Wechsel am Gerät','Alternate leg press on machine','quadriceps,glutes,hamstrings,calves','squat,push'),
  ('lever assisted chin-up','e49a47987bd001d6122842a4c3f0234c586a791df7bd1d2f888a502c35e6218b','Unterstützter Klimmzug im Obergriff am Gerät','Machine-assisted overhand pull-up','lats,upper-back,biceps,forearms-grip','pull'),
  ('lever assisted chin-up with twisted','9611279f27cbd652de28db933d91dfee056258071a9c42c92b52856550233427','Unterstützter Klimmzug im Obergriff – Zusatzvariante am Gerät','Machine-assisted overhand pull-up – alternate version','lats,upper-back,biceps,forearms-grip','pull'),
  ('lever back extension','fa52114b6c601875d02d792157aef0347ae66ed5df9ab1084537b44f21a1b9a1','Rückenstrecken im Sitzen am Gerät','Back extension on machine','',''),
  ('lever bicep curl','4c5541e2668c17762435a803c85bc915f6518721c4283f0909f5c2445f728ca6','Bizepscurl am Gerät','Bicep curl on machine','',''),
  ('lever deadlift','b35faa11a5816c70758a2597104748e512466ff3bf182cdee0917bcd8708436c','Hüftstreckung im Sitzen gegen die Fußplatte am Gerät','Seated machine hip extension against footplate','glutes,hamstrings,core','hinge'),
  ('lever decline chest press','8c93a82a80d2cb0c3de53e87708ed9dfbf9ba7937387adb30e4d8d90b9b66cfb','Brustdrücken im Obergriff am Gerät','Machine chest press with overhand grip','',''),
  ('lever donkey calf raise','e94aa1adb9114c223a7a9227905d22e6f8426e3ed6cd9dabbf38fb1720137154','Wadenheben in Vorneigung am Gerät','Donkey calf raise on machine','calves,ankles-feet','push'),
  ('lever front pulldown','a87cede0eb3ccefc9443565c825dc5c45e3d25d8674fe137ee66ac060a75ead8','Latzug vor die Brust am Gerät','Front pulldown on machine','',''),
  ('lever gripless shrug','4071dbfdad0533fbbfe8822f5dc61953f544e7d2537c49a8a468f3c49b0d48e6','Schulterheben ohne Handgriff am Gerät','Gripless shrug on machine','upper-back,shoulders','pull'),
  ('lever gripper hands','b6faab01a6b095652bca200f804b853901a93888456c1ca97d0bfa09b7d81faa','Grifftrainer für beide Hände am Gerät','Machine grip squeeze','forearms-grip','mixed'),
  ('lever hammer grip preacher curl','e8fd4abf7fe2d776961ba31f4e857dcaa443a0d30e913c0ebd07e8edbf7f6186','Hammercurl mit Armauflage am Gerät','Hammer grip preacher curl on machine','',''),
  ('lever high row','2114dfe97a590d0dd4afe4d101809496e4b42da9f872a1fbaa4c81a3407fb4f3','Hohes Rudern am Gerät','High row on machine','',''),
  ('lever hip extension v. 2','461fbade8a02e554dc0ebd2de3a78a5c91d3f22d4f173e041718a5e20ecefe33','Hüftstreckung nach hinten am Gerät','Hip extension on machine','glutes,hamstrings,core','hinge'),
  ('lever horizontal one leg press','1f44701129350a2f9ae8463c9c2dd9c7c529ae470860c20651fdb298e164bb1a','Horizontale einbeinige Beinpresse am Gerät','Horizontal one leg press on machine','quadriceps,glutes,hamstrings,calves','squat,push'),
  ('lever incline chest press v. 2','0284b7861710488ee475acaa5b6dfc1444355b6a329da13d6263ce0fdf10a14c','Schräges Brustdrücken am Gerät','Incline chest press on machine','',''),
  ('lever kneeling leg curl','50c06636d7b7c9f9d12eb1d775647ca892285f05d4550d444db824df8b619fbd','Beinbeugen im Knien am Gerät','Kneeling leg curl on machine','hamstrings,calves','pull'),
  ('lever kneeling twist','1db7d8871e6db9fd50badb4a9d0674f1f71adc8903deb4547d7b75566e1880c3','Rumpfdrehung im Knien am Gerät','Kneeling twist on machine','obliques,abs,core','rotate'),
  ('lever lateral raise','21846a3af782d83623f6f0c4759af780853425ee0f4f9dc69970754f871b254a','Seitheben am Gerät','Lateral raise on machine','',''),
  ('lever leg extension','f5e2a2cc04265e925d0d9fd4d18a3bc36585218098192d1fe1b595671258ead5','Beinstrecken am Gerät','Leg extension on machine','quadriceps','push'),
  ('lever lying leg curl','4516b516e7b0c5457f7f4935c256f994c41d01d9cb2d36e5808c51e45853d52c','Beinbeugen in Bauchlage am Gerät','Lying leg curl on machine','hamstrings,calves','pull'),
  ('lever lying two-one leg curl','dd8527d304719d62c3b9d840d2811ece3a59b06ac7a408a6fef63c2759c074db','Beinbeugen im Sitzen mit Fußpolster am Gerät','Seated machine curl with ankle pad','hamstrings,calves','pull'),
  ('lever military press','4c547c8967e08588b230210e31ac3d798f2be051259f79edea38d85bceca66bf','Schulterdrücken im Obergriff am Gerät','Military press on machine','',''),
  ('lever military press with strength','8f6fe86154f9e82c1d83053ea86c4e1ae730d13f1a5a544bb49b3080f8acc791','Schulterdrücken im Obergriff – Zusatzvariante am Gerät','Machine overhead press – alternate version','',''),
  ('lever narrow grip seated row','f899ae752627c2fa494a8f18d58fa813aae81943f2f00b8e7003c365c5822f2f','Rudern im Sitzen mit engem Griff am Gerät','Narrow grip seated row on machine','',''),
  ('lever one arm lateral high row','9c999d628945fe07dbcfc40a1cb86dd74544f15ae4ec00b1f9d01a542d6002a0','Einarmiges hohes Rudern von der Seite am Gerät','One arm lateral high row on machine','',''),
  ('lever one arm lateral wide pulldown','52310258763662d333a2ee772ee3533fec737dc6ea48501970ab51aebf353d55','Einarmiger Latzug von außen am Gerät','One arm lateral wide pulldown on machine','',''),
  ('lever one arm shoulder press','1091d884c529af0f64c219479bebc162f97944eed7eee151aecd86d7f6fde2c4','Einarmiges Schulterdrücken am Gerät','One arm shoulder press on machine','',''),
  ('lever overhand triceps dip','4e7d8ceaca197851f7de84a32068e176e7dc550cfa775a5be19befa5f308a2c3','Trizeps-Dips im Obergriff am Gerät','Overhand triceps dip on machine','',''),
  ('lever preacher curl v. 2','f678b4b969064faf4cb9184d1ad412c4fd99d4a1de768962380994abd253672b','Bizepscurl mit Armauflage am Gerät','Preacher curl on machine','',''),
  ('lever pullover','2d01b2e8c0804a379e27b14da8ee4855cf2235d29609fdbf7281136190b7f7f3','Überzug am Gerät','Pullover on machine','',''),
  ('lever reverse grip lateral pulldown','263c3fea119a345384779b1f76a56a9cee1aa2f8050ddf193ed5ebf02e7ffeec','Latzug im Obergriff am Gerät','Overhand machine pulldown','',''),
  ('lever reverse grip preacher curl','3ec8b90227cd4636a29a8ae0217b2cdc35d563aa458c53a676bdb4b626006471','Bizepscurl mit Armauflage im Untergriff am Gerät','Underhand machine preacher curl','',''),
  ('lever reverse grip vertical row','46c3c7aab5ef8918ad548390d238002d9f4c6b3b85163b68524103f59a927b19','Vertikales Rudern im Untergriff am Gerät','Reverse grip vertical row on machine','',''),
  ('lever reverse hyperextension','a6d7061172e63bb476627f326d61da2584546da3d642355d5f1aad67e028493d','Beinheben nach hinten in Bauchlage am Gerät','Reverse hyperextension on machine','',''),
  ('lever rotary calf','495ba6ad702dfce35c0f72eca46be9d40308fd8bf07d8e05c1383a2d9d00d14e','Wadenpresse mit Drehachse am Gerät','Rotary calf on machine','calves,ankles-feet','push'),
  ('lever seated calf press','7c40f85512e168ad83a1b4632cc57ae0a2178cbd648726c17d14a424dff0e827','Wadenpresse im Sitzen am Gerät','Seated calf press on machine','calves,ankles-feet','push'),
  ('lever seated calf raise','e984e7cce5e87e088d32dde33321f520d45e3296d01b1dd195c0367c179a6989','Wadenheben im Sitzen am Gerät','Seated calf raise on machine','calves,ankles-feet','push'),
  ('lever seated crunch (chest pad)','88bba10c5cdf2e3232f4a958b88f55686b483563bd72fff05c0732ac031a416e','Crunch im Sitzen mit Brustpolster am Gerät','Seated crunch (chest pad) on machine','',''),
  ('lever seated crunch v. 2','bb57da4d35e5a5d59c9d36410b9723ea57e5bda9f24cbb5638de588de27b728c','Crunch im Sitzen am Gerät','Seated crunch on machine','',''),
  ('lever seated dip','3d8362ae36e670765080c83c3862b7cd8fb1cab2421811dd3f14c1024424b9a3','Dips im Sitzen am Gerät','Seated dip on machine','',''),
  ('lever seated fly','8f9eed2a93e8d0b5dcd0bab990c62e939e7c1a1b3fdc79fb8a1e0c1d30fc29d6','Fliegende im Sitzen am Gerät','Seated fly on machine','',''),
  ('lever seated good morning','3f0362f8d16854650fd4e1391a271346e61c5e2dcb0805670b446d475172741b','Hüftknick im Sitzen am Gerät','Seated machine hip hinge','hamstrings,glutes,lower-back,core','hinge'),
  ('lever seated hip abduction','08d0d683129e32dafa60133b3a0d80916fb3d54a6aac0e5bbe7fb9033cc407ab','Beine im Sitzen nach außen drücken am Gerät','Seated hip abduction on machine','hips,glutes','push'),
  ('lever seated hip adduction','fa2567a6479d3e9aabd604ef8f295d35d112d700ae3654408dfcd92f446ec20f','Beine im Sitzen zusammenführen am Gerät','Seated hip adduction on machine','adductors,hips','pull'),
  ('lever seated leg curl','981996d076038fc6657e910437024ddce20864264f226902faad67ab1d8a6b71','Beinbeugen im Sitzen am Gerät','Seated leg curl on machine','hamstrings,calves','pull'),
  ('lever seated leg raise crunch','0fdf3b04868e70cceed14ff35cac0b35844c7d0c79dab4f8ed3528543a380940','Crunch mit Beinheben im Sitzen am Gerät','Seated leg raise crunch on machine','',''),
  ('lever seated reverse fly','d5fc0530088e6a5ba4e9d1e015b79736e8de9924a3ac3747f595205e8298c2fa','Rückwärtiges Armöffnen im Sitzen am Gerät','Seated reverse fly on machine','',''),
  ('lever seated reverse fly (parallel grip)','030ce420f295de60b68f48412ce35a69e2394b7270f845004d96fef44f03dd1d','Rückwärtiges Armöffnen im Sitzen mit Parallelgriff am Gerät','Seated reverse fly (parallel grip) on machine','',''),
  ('lever seated row','363a78bf5e560f89f42469989d8f66c240934d35a43683fd77a5c31a0a585a4c','Rudern im Sitzen am Gerät','Seated row on machine','',''),
  ('lever seated squat calf raise on leg press machine','1f474499c41714ec2b95b381b11a9f3a950664360cd0370a5cb3798e2c8506a9','Wadenheben an der Beinpresse im Sitzen am Gerät','Seated calf raise on leg press machine','calves,ankles-feet','push'),
  ('lever shoulder press v. 2','53d2fe0844c31b37dd8a2e790f1334426b10cdf54e8e0916bbcf563443aa6da2','Schulterdrücken am Gerät','Shoulder press on machine','',''),
  ('lever shrug','19abe6d30146127d2250833bfdf4b8cf5905d7f2867bfe261ac3f21ffec85ea2','Schulterheben am Gerät','Shrug on machine','upper-back,shoulders','pull'),
  ('lever standing calf raise','3fbb3816900588e40aea529bf7d39c284d462e13821a9fa6e56dd847dad83ee9','Wadenheben im Stand am Gerät','Standing calf raise on machine','calves,ankles-feet','push'),
  ('lever t bar row','f08814bf8be2866d58d74cc91f653ed90fcd9eeb9f086b213e3ec9678baf234c','Rudern an der T-Stange am Gerät','T bar row on machine','',''),
  ('lever t-bar reverse grip row','49f52e81f6ddb14a97c1926ea971012c2ef178a63604ddbea90b43505dd34588','Rudern an der T-Stange im Untergriff am Gerät','T-bar reverse grip row on machine','',''),
  ('lever triceps extension','674a38c55395a619c3c9e1dd8a13f98e0657881d1d2cfda2f7d804815ccd242a','Trizepsstrecken am Gerät','Triceps extension on machine','',''),
  ('lever unilateral row','8eca88189846f6f30c870822d3ded338e772f9d4f575b49085a18779257894ed','Einarmiges Rudern am Gerät','Unilateral row on machine','',''),
  ('light lever standing chest press','2e9dbdb2e5cb52a3fdf686478494277562d266111c91167e70b17cfe7e6fa73b','Leichtes Brustdrücken im Stand am Gerät','Light standing machine chest press','',''),
  ('machine inner chest press','3da82128d32988993c4f3708f19a6dbe56afe7b38b520b44dcdb692d37ab310c','Brustpresse am Gerät mit gebeugten Ellenbogen','Machine chest press from bent elbows','',''),
  ('pointed cable palm rotational row','ec4b30e9f6ddf00f0eba0bd8ec2548fd53b5f01c9738fd9134d40774557c2099','Rudern mit Griffdrehung am Kabelzug','Cable row with rotating grip','',''),
  ('precision style lever bent-over row with v-bar','a57b986cf7ed6270840a77e328f8e7ef742ae7709984a02f01caf55789d72acf','Vorgebeugtes Rudern am Gerät mit V-Griff','Bent-over machine row with V-grip','',''),
  ('side cable high row (kneeling)','d2846956c13a96fef788ccca0ec7a41552e8ecf2950a45e48ea914fedca844e5','Seitliches hohes Rudern im Knien am Kabelzug','Kneeling high side cable row','',''),
  ('single smith shoulder press','4014d38ae90ef17c033b9ebdb33d667a5296439140d716cc501e6ba8274576b1','Schulterdrücken an der Multipresse – Griffvariante','Smith machine shoulder press – grip variation','',''),
  ('sled 45 degrees one leg press','419ef20b67bf3d69526f64b8f929f120583abf2ad180f3ee993bf4b8cc9d91f4','Einbeinige Beinpresse am 45°-Schlitten','Single-leg 45° sled press','quadriceps,glutes,hamstrings,calves','squat,push'),
  ('sled 45° leg press (side pov)','af7bddd5e247ebed6ec4fd83eba66d1690f2315f459f1ebac4f5235209a0fe57','Beinpresse am 45°-Schlitten in Seitenansicht','45° sled leg press – side view','quadriceps,glutes,hamstrings,calves','squat,push'),
  ('sled 45в° calf press','135f113d6712a74a96feadd06c0ffd6ba8987266c7db2a6e303cedafa0efca9e','Wadenpresse am 45°-Schlitten','45° sled calf press','calves,ankles-feet','push'),
  ('sled 45в° leg press (back pov)','1df87701ab5595d32c9a7ad303bab4fe413fff8dcef950a1bd1df832b4cb5560','Beinpresse am 45°-Schlitten in Rückansicht','45° sled leg press – rear view','quadriceps,glutes,hamstrings,calves','squat,push'),
  ('sled 45в° leg wide press','f169056fd31d199c0c3c82d7286a5a272f832d98364b33670f71a249c09ece08','Breite Beinpresse am 45°-Schlitten','Wide-stance 45° sled leg press','quadriceps,glutes,adductors,hamstrings,calves','squat,push'),
  ('sled calf press on leg press','310d211a5999a80d31a11b43caa77e4a5e63b97d0fe31c5206a2b0411c672fc3','Wadenpresse am Beinpressenschlitten','Calf press on leg press sled','calves,ankles-feet','push'),
  ('sled forward angled calf raise','910e4f01fc114093816b49510f45701bb590d7485e9ef91da4bb7afbdea0313c','Wadenheben in Vorneigung am Schlitten','Forward-leaning sled calf raise','calves,ankles-feet','push'),
  ('sled hack squat','73aed5e4a7bfbc063d08d7627d33cd4e120f6256f51603a6e0c52fa8c5ca9949','Hackenschmidt-Kniebeuge am Schlitten','Sled hack squat','quadriceps,glutes,hamstrings,calves','squat,push'),
  ('sled lying calf press','ce35e5e67b8b7a6d10f26d4c78f195d3234ac7069f2c95fef2b864f9aabe9775','Wadenpresse im Liegen am Schlitten','Lying sled calf press','calves,ankles-feet','push'),
  ('sled lying squat','36d15534822e56058bad24a8815bc7c38ffeac01373c97eeb16249ee578e6e22','Beinpresse im Liegen am Schlitten','Supine sled leg press','quadriceps,glutes,hamstrings,calves','squat,push'),
  ('sled one leg calf press on leg press','164cca7e2a896350a0ce65d62ba39ad240aeb4e3560b4b194d7a10ba12c5a2db','Einbeinige Wadenpresse am Schlitten','Single-leg calf press on leg press sled','calves,ankles-feet','push'),
  ('smith back shrug','4a4dae3604f201e1825b754ba9d17ad154efecb2490f5c1f2af13e580f55e770','Schulterheben mit Stange vor dem Körper an der Multipresse','Smith machine shrug with bar in front','upper-back,shoulders','pull'),
  ('smith behind neck press','79649ad5e87cba4e53c3d30c68059c5b4bd47102aa7dee60f07f8300e1bb4e09','Nackendrücken an der Multipresse','Smith machine behind neck press','',''),
  ('smith bent knee good morning','568bb2cbfeb21d8d0932566358749bbb7ca0b783c05cb29e7d8cadce12567e40','Hüftknick mit gebeugten Knien an der Multipresse','Smith machine bent knee good morning','hamstrings,glutes,lower-back,core','hinge'),
  ('smith bent over row','76c5bb025a8a9da87d60d501b7e039f9fa8e198194e76624d45e242a2e296056','Vorgebeugtes Rudern an der Multipresse','Smith machine bent over row','',''),
  ('smith bent over row with declined','0a339ff1f99fe292a37ddfeb07e689e95e913b00ab8717d7a24792a672b38f11','Vorgebeugtes Rudern – Neigungsvariante an der Multipresse','Smith machine bent-over row – angle variation','',''),
  ('smith chair squat','a0eafe09293df6f68d0391fbc68522751ee0f78e3851634fad35d35413506c88','Kniebeuge zum Stuhl an der Multipresse','Smith machine chair squat','',''),
  ('smith close-grip bench press','7ec246dfe42f2913078a1b503f1a83626290c3ac89a66c2fdc21b9298294dd67','Bankdrücken im engen Griff an der Multipresse','Smith machine close-grip bench press','',''),
  ('smith deadlift','632ba4982e86149e304a7e8981e5ed06da55c8f2335b841b8831ce2520d64426','Kreuzheben an der Multipresse','Smith machine deadlift','',''),
  ('smith decline bench press','ab197fecaeb5c634ca4a0244c6b1f4a063d8f1f69c75c535e5752e8072215d94','Negativbankdrücken an der Multipresse','Smith machine decline bench press','',''),
  ('smith front squat (clean grip)','4ff8acdaf9ad1ff546a83e7e8449e9f343dbef90adfc51ae174c46e964acc66d','Frontkniebeuge im Umsetzgriff an der Multipresse','Smith machine front squat (clean grip)','',''),
  ('smith full squat','bdf4ffb554317ca83d81d7e7824ef9a9ecb9904af42edb620dda041a427148c8','Tiefe Kniebeuge an der Multipresse','Smith machine full squat','',''),
  ('smith hack squat','53416807f9c881ef15130b4abc85482c9d66c8fd601c1f1f5726276448970cc3','Hackenschmidt-Kniebeuge an der Multipresse','Smith machine hack squat','',''),
  ('smith hip raise','cd5beb8301624615d7e612ccbfe3ed9e6683a466ca2706986eb84b9c34e9642c','Beckenheben an der Multipresse','Smith machine hip raise','',''),
  ('smith incline reverse-grip press','2954afac0298cc7b36cc8bb97b055ee4452c50db1cfcfbd5e4fc180e29f67344','Schrägbankdrücken im Untergriff an der Multipresse','Smith machine incline reverse-grip press','',''),
  ('smith incline shoulder raises','b01272c02e945b286f1bb2900a9729f44406f8fbf830598073b0582f62d0a149','Schulterheben auf der Schrägbank an der Multipresse','Smith machine incline shoulder raises','',''),
  ('smith leg press','c9c2c7797ef10c8267b426d9e10c459b46dec5e894b2f35177140fb6bb3f4b4a','Beinpresse an der geführten Fußplatte','Guided footplate leg press','quadriceps,glutes,hamstrings,calves','squat,push'),
  ('smith low bar squat','e60e3fd6ec4a62be188c26b3355110f3d999895aec4fb5e4de31aa143e0f3fd1','Kniebeuge mit tiefer Stangenablage an der Multipresse','Smith machine low bar squat','',''),
  ('smith machine bicep curl','aaaa2c4b41134651db94939266faaad0143090bbf75ba312dc783df3b239f776','Bizepscurl an der Multipresse','Smith machine bicep curl','',''),
  ('smith machine decline close grip bench press','d0b12e61c2b511bb8db9093b789ffd1d8d731f4c970121ec73cca0b55c8055de','Enges Negativbankdrücken an der Multipresse','Smith machine decline close grip bench press','',''),
  ('smith machine incline tricep extension','399f2ade5aef4cc05ec8cfa14e35959ab53736648f4a4f86c9ac86fc4d49d2e5','Trizepsstrecken auf der Schrägbank an der Multipresse','Smith machine incline triceps extension','',''),
  ('smith machine incline tricep extension - straight variation','041590b6c785155b8d0486b6131ab692251d27300b7dc7875e5b91012bd07cf0','Trizepsstrecken auf der Schrägbank – gestreckte Variante an der Multipresse','Smith machine incline triceps extension - straight variation','',''),
  ('smith narrow row','86f996a2fe4010db76556502f58d4648c88072ad61fe3a343d697160ba0f60bc','Rudern im engen Griff an der Multipresse','Smith machine narrow row','',''),
  ('smith one arm row','adbbdc8c2d943060312c37c6b8d942282864276996f4f0982392f752717a552b','Einarmiges Rudern an der Multipresse','Smith machine one arm row','',''),
  ('smith one leg floor calf raise','53f946b3b5153b8035c3d0cd53adc1497df262c340f19926aea3673360bacd59','Einbeiniges Wadenheben am Boden an der Multipresse','Smith machine one leg floor calf raise','calves,ankles-feet','push'),
  ('smith rear delt row','c8de13d23a3b4664d937998d07f8426bd36c3156933733dfa54b6f158a14be14','Rudern für die hintere Schulter an der Multipresse','Smith machine rear delt row','',''),
  ('smith reverse calf raises','7ac48b071e25aaa6b0acea9594e7239d11075c411016116e484700839cde3fba','Wadenheben mit Stützgriff an der Multipresse','Smith machine reverse calf raises','calves,ankles-feet','push'),
  ('smith reverse grip bent over row','568a259aff860de6e680d7cc371c1910ed93bf4074b82138b0af61f2426e29a5','Vorgebeugtes Rudern im Untergriff an der Multipresse','Smith machine reverse grip bent over row','',''),
  ('smith seated one leg calf raise','8b3598dc22bb17652647f91017ee1d48379b1bf873edaad32b5dc98f6189533f','Einbeiniges Wadenheben im Sitzen an der Multipresse','Smith machine seated one leg calf raise','calves,ankles-feet','push'),
  ('smith seated shoulder press','dde60142aed577f61149415abb1174044f4279d2d401fdffe718ff3692e4bcd1','Schulterdrücken im Sitzen an der Multipresse','Smith machine seated shoulder press','',''),
  ('smith seated wrist curl','34a038912b5ec2b24d955f670316afcb76a0a8a55251216ba2d7356342b25a78','Handgelenkbeugen im Sitzen an der Multipresse','Smith machine seated wrist curl','',''),
  ('smith shrug','6ecb7e9c999b34a6b351a8fa16bc0704520abc6e11b4a49fd7625c6551291c17','Schulterheben an der Multipresse','Smith machine shrug','upper-back,shoulders','pull'),
  ('smith single leg split squat','beb22999f5f7f6a24d328e295b1a0b0febe5bbb5893f7eefb303124ca92a4935','Kniebeuge im Schrittstand an der Multipresse','Smith machine single leg split squat','',''),
  ('smith sprint lunge','69a454cbad40535fee6f99149f7ba0cf1d318f0a7939d75d147a38dcb20b87da','Ausfallschritt mit Sprintansatz an der Multipresse','Smith machine sprint lunge','',''),
  ('smith squat','eb74696ca09ef801104aea96e6b90fb0bcc2c302ef99d9e77d8f135d32615dba','Kniebeuge an der Multipresse','Smith machine squat','',''),
  ('smith standing back wrist curl','402cc94fdce130b7c74800649b6375857475b200524271076559a10619311cf3','Handgelenkbeugen hinter dem Rücken an der Multipresse','Smith machine standing back wrist curl','',''),
  ('smith standing behind head military press','49e63bf0fd3c91c582c4e3fd51f4b500ffbdc23f6b6e7fd32c4ec4479b2edcd3','Nackendrücken im Stand an der Multipresse','Smith machine standing behind head military press','',''),
  ('smith standing leg calf raise','41e79bf1f3551f2b01a43843255256892889592cca8ab05cc3639179dad2bb5b','Wadenheben im Stand an der Multipresse','Smith machine standing leg calf raise','calves,ankles-feet','push'),
  ('smith standing military press','32b267206c08feb9c3c25d0d338bd5d35e244479d2552df17b3e668d46468506','Schulterdrücken im Stand an der Multipresse','Smith machine standing military press','',''),
  ('smith sumo squat','f16e3ba8527d3622d426073a2c46976d10ca03ec165af557a293d6d8e705a7d5','Sumo-Kniebeuge an der Multipresse','Smith machine sumo squat','',''),
  ('smith toe raise','971af17e7ea26129f036828003c468411deb5c45681d4570d1e73d52aec420df','Wadenheben auf einer Erhöhung an der Multipresse','Smith machine calf raise on a step','calves,ankles-feet','push'),
  ('smith upright row','2e9916143e5c134e41250de3e3e9fea311412a7c21103631212cde7b7f9fdd3a','Aufrechtes Rudern an der Multipresse','Smith machine upright row','',''),
  ('smith wide grip bench press','190fcab54e8fc2702e30e91ff131b8d8c69d655a990486a51339aba2dbffd070','Breites Bankdrücken an der Multipresse','Smith machine wide grip bench press','',''),
  ('squared reverse grip machine lat pulldown','d959fbb980e50f7473cf00dd2c44958cab7bfb1a46c0c0e5c55deeb5489fb706','Latzug im Untergriff am Gerät – Zusatzvariante','Machine underhand pulldown – alternate version','',''),
  ('stationary bike walk','b050c7a5caf87d57134e009411ca25b0d13bc1657687c9a6a83e76d1469ecc9f','Radfahren auf dem Fahrradergometer','Stationary cycling','full-body,quadriceps,glutes,hamstrings,calves','mixed'),
  ('targeted style smith close-grip bench press','6441d82291fd34fde9f76a931fcd90b792def19122351be749003da11bdc45fa','Enges Bankdrücken an der Multipresse – Zusatzvariante','Close-grip Smith machine press – alternate version','',''),
  ('tough cable one arm lateral raise','abd83a3ccf40b7bfce417b16b4ba48f2b2145aeeb6090b674b789aa5da3da995','Einarmiges Seitheben am Kabelzug','Single-arm cable lateral raise','',''),
  ('triple style sled one leg calf press on leg press','fc4e989836507f59291323655cd737e0d4375dac5e0f8f4c17465718e64ece7c','Einbeinige Wadenpresse am Schlitten – Zusatzvariante','Single-leg sled calf press – alternate version','calves,ankles-feet','push'),
  ('twin handle parallel grip lat pulldown','087717aa46dfce4c04883dfdd67e80a191ecba87cc442a5667eb988c835f972a','Latzug mit zwei Griffen am Kabelzug','Twin-handle cable lat pulldown','',''),
  ('upright smith incline bench press','8e54adbde32c416df47c45ad86accacf0fd82abd0ae2f22cba6b56203ca4eecd','Schrägbankdrücken an der Multipresse','Smith machine incline bench press','',''),
  ('walking on incline treadmill','746703840d24a67f053cdb7ba12e6e146de420601f1d852873060e68f82748e4','Gehen am Laufband mit Steigung','Incline treadmill walk','full-body,calves,glutes,quadriceps,hamstrings','walk'),
  ('barbell decline bench press','3c93d237a4311dc8616ee063320119091d845e55872bdf0f3ad2b01591030260','Negativbankdrücken mit Langhantel','Barbell decline bench press','',''),
  ('barbell decline bent arm pullover','db22143cc488b28f486c477400bd6e2a74e809ff6636e913b6e603feb826a506','Langhantelüberzug mit gebeugten Armen auf der Negativbank','Barbell decline bent arm pullover','',''),
  ('barbell decline close grip to skull press','fef03ba2f89de345ae300dc149f16d0a84891e4add53d83e4b2d170da7f41614','Enges Langhanteldrücken mit Trizepsstrecken auf der Negativbank','Barbell decline close grip to skull press','',''),
  ('barbell decline pullover','5e1c5b6fa10c2959d63abd0d3830a46be99e6a93849409022f198d61a1f5e0d6','Langhantelüberzug auf der Negativbank','Barbell decline pullover','',''),
  ('barbell decline wide-grip pullover','caf6ecc0647dcf3612e78baba1c6908f486dea07bf59c6e6816a13c3ddd885a8','Langhantelüberzug im breiten Griff auf der Negativbank','Barbell decline wide-grip pullover','',''),
  ('barbell incline bench press seated','990e62c15ba28417740bcabb74149fabbb1779e6ce462020e03d8fbe0155dfeb','Langhanteldrücken auf der Schrägbank','Incline barbell press','chest,triceps,shoulders','push'),
  ('barbell incline close grip bench press','440bd0939368de252e5e7955997efd734f44d38f6fab510242b27893fa472a16','Enges Schrägbankdrücken mit Langhantel','Barbell incline close grip bench press','chest,triceps,shoulders','push'),
  ('barbell incline reverse-grip press','3cf1a3b8a86800fd47ec6d40f4cfa9145467665dd41cdb48fde700dbba733b75','Schrägbankdrücken im Untergriff mit Langhantel','Barbell incline reverse-grip press','',''),
  ('barbell incline row','a494e805ef2a920eae24ca831f4fdbfc469e5be2e73e9772163f96544717620a','Langhantelrudern auf der Schrägbank','Barbell incline row','',''),
  ('barbell incline shoulder raise','aa18543bf4f6d589066d521df55112b129ea33dfaa9001daef31e2c7c2ac5d68','Schulterheben mit Langhantel auf der Schrägbank','Barbell incline shoulder raise','',''),
  ('barbell prone incline curl','ee7799b69ee25b68b5dcd27a2900575c3c05224d170f9a04e46105e7649a4e75','Langhantelcurl in Bauchlage auf der Schrägbank','Barbell prone incline curl','',''),
  ('barbell prone incline curl with intensive','a6010d08123e26a37163a31d4e8a9a329619fa6a5e3b47be1288a9ad5393a26a','Langhantelcurl in Bauchlage auf der Schrägbank – Zusatzvariante','Prone incline barbell curl – alternate version','',''),
  ('barbell reverse grip decline bench press','687915316e15944036e3ef404c62276174cac65228e5f186a464af1edc6ade16','Negativbankdrücken mit Langhantel im Untergriff','Barbell reverse grip decline bench press','',''),
  ('barbell reverse grip incline bench press','1d52009a312307048b81e0a08d50d3450c1ee4de5ba8e282bfea3450c8660325','Schrägbankdrücken mit Langhantel im Untergriff – Zusatzvariante','Barbell reverse grip incline bench press','chest,triceps,shoulders','push'),
  ('barbell reverse grip incline bench row','7d526cdda22d535123c93b1cb1006ffdeb99964cfcc5a366ad08926e574e7d76','Langhantelrudern im Untergriff an der Schrägbank','Barbell reverse grip incline bench row','',''),
  ('barbell reverse preacher curl inclined','5ebb31c5c7d3e7b8eb80947184f76918d9e6b475ab38d4a6aa40e37fdeaa7d8a','Langhantelcurl im Obergriff am Curlpult','Barbell reverse preacher curl inclined','',''),
  ('decline crunch','428e38bc69499246a78f855dd056880f7398af1af8fd837d6e547a6f4274e151','Crunch auf der Negativbank','Decline bench crunch','',''),
  ('decline sit-up','d2bf486f913dd1cbcdc1481123fc87577d4806b6d8cb33e824e20347343b085a','Sit-up auf der Negativbank','Decline bench sit-up','',''),
  ('dumbbell alternate hammer preacher curl','d67a661f680bf2bc4154021e0f17140321338d528033612a322edb212f6b6316','Hammercurls im Wechsel mit Kurzhanteln am Curlpult','Dumbbell alternate hammer preacher curl','',''),
  ('dumbbell decline fly','82bea5f9b3d2b62d7c68bfaa3e23ff37126fbb64d9be6396b3d577e2034b4c2c','Fliegende mit Kurzhanteln auf der Negativbank','Dumbbell decline fly','',''),
  ('dumbbell decline hammer press','f7a8ecd36166f1a6f183b7dfe0d972f67a1278e3bd0c2700f337237986ddf9f4','Kurzhanteldrücken im Hammergriff auf der Negativbank','Dumbbell decline hammer press','',''),
  ('dumbbell decline one arm fly','fb3c38ed6b86205d7887620a4b8c37117247e8e498f910af0240fff0ea6cbd62','Einarmige Fliegende mit Kurzhantel auf der Negativbank','Dumbbell decline one arm fly','',''),
  ('dumbbell decline one arm hammer press','9614c78033093277c4d91ab29b7e41547e8d0133dc0b2902f16559e8c6250a9f','Einarmiges Kurzhanteldrücken im Hammergriff auf der Negativbank','Dumbbell decline one arm hammer press','',''),
  ('dumbbell decline shrug','dd5d05a4a7dc29c27e409ba8986b5f08b948c081048923a1e2697af2cc410d5d','Schulterheben mit Kurzhanteln auf der Negativbank','Dumbbell decline shrug','',''),
  ('dumbbell decline shrug - rigid variation','10f5557dad90265d00b13db7ef9071fa292177d097ce710f568734e1dbae57ab','Schulterheben mit Kurzhanteln auf der Negativbank – Zusatzvariante','Decline dumbbell shrug – alternate version','',''),
  ('dumbbell decline triceps extension','df7acd8fb286efd4c1b347383fc93120add73b3007afa20299f44d28b0d37a58','Trizepsstrecken mit Kurzhanteln auf der Negativbank','Dumbbell decline triceps extension','',''),
  ('dumbbell decline twist fly','b5cef16152f8df7842166ddc58769f97dca783eef95ae738b835ac1c22c74c15','Fliegende mit Kurzhanteln und Griffdrehung auf der Negativbank','Dumbbell decline twist fly','',''),
  ('dumbbell incline alternate press','eff1bf7d8876b8932c0efb2a4811bf82af347a3709b248ddfe987ab4b7a39e90','Kurzhanteldrücken im Wechsel auf der Schrägbank','Dumbbell incline alternate press','',''),
  ('dumbbell incline biceps curl','09bfab0877b356df6087524339381abbc26c236484c3795a8e6b5431a1e1a8e7','Bizepscurl mit Kurzhanteln auf der Schrägbank','Dumbbell incline biceps curl','',''),
  ('dumbbell incline breeding','d9217376a090cce389d32ff6c93c4967a75f513000fdf428489cbf76522fb2ef','Kurzhanteldrücken auf der Schrägbank','Incline dumbbell chest press','chest,triceps,shoulders','push'),
  ('dumbbell incline fly','bd75cac1a82fba528869927549bb6c2f253dcfd49e6a531e8832c0dff403734c','Fliegende mit Kurzhanteln auf der Schrägbank','Dumbbell incline fly','',''),
  ('dumbbell incline fly on exercise ball','823a705f2a202d5bcaad34d15453a97146794a1b86f670e6938a35efbd69edc8','Fliegende mit Kurzhanteln auf Gymnastikball und Schrägbank','Dumbbell incline fly on exercise ball','',''),
  ('dumbbell incline hammer curl','037aa6e7619650472886ef961465d729f30814ecd25085949875e981e57d48a0','Hammercurl mit Kurzhanteln auf der Schrägbank','Dumbbell incline hammer curl','',''),
  ('dumbbell incline hammer press','e6c719dea36dcd75924071ea16ca27fcba1e5911dc0da7cb8dc1930e21dccfa1','Kurzhanteldrücken im Hammergriff auf der Schrägbank','Dumbbell incline hammer press','',''),
  ('dumbbell incline one arm fly','bfcd8b199b29c96c99d56ba58fc4c85b7820a1661491c12833e95831b62dc9cd','Einarmige Fliegende mit Kurzhantel auf der Schrägbank','Dumbbell incline one arm fly','',''),
  ('dumbbell incline one arm hammer press','41b7f7c1bff742c5af7436c1fd0d4f35a9ca14153fb06bd170289a673b74e96f','Einarmiges Kurzhanteldrücken im Hammergriff auf der Schrägbank','Dumbbell incline one arm hammer press','',''),
  ('dumbbell incline palm-in press','327a60296fc9a90b7c38d90267dfee72b9935257dab353186e137ffcf83bd8a4','Kurzhanteldrücken im neutralen Griff auf der Schrägbank','Dumbbell incline palm-in press','',''),
  ('dumbbell incline raise','d6a4444ba47a2ab5f797a9961f83b0543446b53393f901e8c50ea82f4b7dafec','Schulterdrücken mit Kurzhanteln im Schrägsitz','Incline seated dumbbell overhead press','',''),
  ('dumbbell incline rear lateral raise','f2acc3c00b06ce783813a0db661781bbaff3a75187ecd7bae83bf7135d409c13','Seitheben in Bauchlage mit Kurzhanteln auf der Schrägbank','Dumbbell incline rear lateral raise','',''),
  ('dumbbell incline row','72892bcc78583c64d4b5b1317bd66feb02151742a1f83b0e59bc522f60830d4e','Kurzhantelrudern auf der Schrägbank','Dumbbell incline row','',''),
  ('dumbbell incline shoulder raise','0ea5bf5e9c15afc6c36c279f8f433831003fb023a7e67eea088abf755e98773f','Schultern mit Kurzhanteln auf der Schrägbank anheben','Dumbbell incline shoulder raise','',''),
  ('dumbbell incline shrug','aff8012a8bebc98e2176b2bc4f6e200f181e782a68ba0cfbc442c75f1743486c','Schulterzucken mit Kurzhanteln auf der Schrägbank','Dumbbell incline shrug','',''),
  ('dumbbell incline triceps extension','2e18ccfca2135710245bd51c08906017864e3313a43d8315b639f3dba3846b9c','Trizepsstrecken mit Kurzhanteln auf der Schrägbank','Dumbbell incline triceps extension','',''),
  ('dumbbell incline twisted flyes','e5f314f30b5976b8e870ce1d6d2ffd0fdaf0d323453a004499ff99618a7a3e6d','Fliegende mit Kurzhanteln und Drehung auf der Schrägbank','Dumbbell incline twisted flyes','',''),
  ('dumbbell incline two arm extension','ff5ad27fe3568cc22aec1288a353fb0e767a761e56b37d1d5ca08c72af2e5655','Beidarmiges Trizepsstrecken mit Kurzhantel auf der Schrägbank','Dumbbell incline two arm extension','',''),
  ('dumbbell one arm decline chest press','ee734da2c076e40315a3e381a0736004438f79588db3401280a9912337a82ff9','Einarmiges Kurzhanteldrücken auf der Negativbank','Dumbbell one arm decline chest press','',''),
  ('dumbbell one arm hammer preacher curl','213570a85952f0c13c567d22b78ccb2ad3d5a25bc016ea9df0815eed65bb4ff9','Einarmiger Hammercurl mit Kurzhantel am Curlpult','Dumbbell one arm hammer preacher curl','',''),
  ('dumbbell one arm incline chest press','1f461d24c393120c92b669351ef95647cdf559c63817b95d397dc5b86575f453','Einarmiges Kurzhanteldrücken auf der Schrägbank','Dumbbell one arm incline chest press','',''),
  ('dumbbell one arm reverse preacher curl','bb5ba45f82b949e73dac4c879dfbcbcd85057ff9e031c18d5a14ba931f2c4b7b','Einarmiger Kurzhantelcurl im Obergriff am Curlpult','Dumbbell one arm reverse preacher curl','',''),
  ('dumbbell one arm zottman preacher curl','3b336bef46aca8f69ff41ba43ade91bde030855cd9e22fe048b12ee76b77eb20','Einarmiger Zottman-Curl am Curlpult','Dumbbell one arm zottman preacher curl','',''),
  ('dumbbell palms in incline bench press','cd30b7f52b4aef558e9e053bf1db0a76473d859d33d35e19217e8dbde6405388','Schrägbankdrücken mit parallelen Kurzhanteln','Dumbbell palms in incline bench press','',''),
  ('dumbbell reverse grip incline bench one arm row','6d7f39348c5997f9e0d2abd837e69bbe43e2c449598ea416cda9a5e9f6b883e8','Einarmiges Kurzhantelrudern im Untergriff an der Schrägbank','Dumbbell reverse grip incline bench one arm row','',''),
  ('dumbbell reverse grip incline bench two arm row','a0964d050282e9517b51f31989463cea93a4765b76765fafd0d8d9aaa83535da','Beidarmiges Kurzhantelrudern im Untergriff an der Schrägbank','Dumbbell reverse grip incline bench two arm row','',''),
  ('dumbbell reverse preacher curl','951481f130a1df3740dc3cce32ab48dcb2ec25e6940140ec39b11c5f7e489161','Kurzhantelcurl im Obergriff am Curlpult','Dumbbell reverse preacher curl','',''),
  ('dumbbell seated preacher curl','26cec3e7bf7f5aa7dc81ca0b6ac6a990e44552de4766908b40caeaed2e1f2ead','Kurzhantelcurl im Sitzen am Curlpult','Dumbbell seated preacher curl','',''),
  ('dumbbell standing one arm curl (over incline bench)','7457dc8ca686afec432a36ce18ef866d5ad5f47c82ff4eaa417b857d25127253','Einarmiger Kurzhantelcurl im Stand an der Schrägbank','Dumbbell standing one arm curl (over incline bench)','',''),
  ('dumbbell standing zottman preacher curl','0a0cd1ddbe4f618c96db648ed4d3226c41344d127258be5fc1167710a7d6c274','Zottman-Curl im Stand am Curlpult','Dumbbell standing zottman preacher curl','',''),
  ('ez barbell close grip preacher curl','4bcce5b78a1a146ad152ac0f1637aabcbfa6f64db4e0a396f71a4766ee728979','Enger SZ-Curl am Curlpult','EZ-bar close grip preacher curl','',''),
  ('ez barbell decline close grip face press','09cfcc0fd0231c043ca0a21cf04f2a87495455f2f3b233fc857f62d737a26e30','Enges Trizepsdrücken mit SZ-Stange auf der Negativbank','EZ-bar decline close grip face press','',''),
  ('ez barbell decline triceps extension','771f647d487e5f32c3743a975ba3f71ea6b264ea172ef063b35874f6626ca5fa','Trizepsstrecken mit SZ-Stange auf der Negativbank','EZ-bar decline triceps extension','',''),
  ('ez barbell incline triceps extension','bd90c27675bb5c634e659d21c80bb487f288ee013783e0313508419cbd1c1970','Trizepsstrecken mit SZ-Stange auf der Schrägbank','EZ-bar incline triceps extension','',''),
  ('hyperextension','e6620d73344e673587ffd32434449459c992cc4730a57a2a21a8c3d961a71f21','Rückenstrecken am Gerät','Back extension on hyperextension bench','lower-back,glutes,hamstrings','hinge'),
  ('hyperextension (on bench)','fb5b50ab0f99dd6e20e6f7cb72397013f9afcda09c889bf768ff525cbec638fb','Rückenstrecken auf der Hyperextensionsbank','Back extension with hips on pad','lower-back,glutes,hamstrings','hinge'),
  ('incline leg hip raise (leg straight)','b290e7199b32cff0db080efa7cce5f52f1bebdd5806df02be1b1fc19d827b172','Gestreckte Beine auf der Schrägbank anheben','Straight-leg raise on an incline bench','',''),
  ('incline twisting sit-up','277d727d92705b9c36cff57e97ed7c4ec821e11c5ab10328df3f7c46282eb63f','Sit-up mit Drehung auf der Schrägbank','Incline bench sit-up with rotation','',''),
  ('weighted decline sit-up','d53821acfa01b56800408be31e9887cfc99b81246327b1746e22ddb10b2215a9','Sit-up mit Zusatzlast auf der Negativbank','Weighted decline sit-up','','')
) v(original,fingerprint,de_name,en_name,regions,patterns)
JOIN exercises e ON e.canonical_name=v.original
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||instructions,'' ORDER BY locale)) AS digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=e.id AND t.digest=v.fingerprint
WHERE NOT e.archived AND e.seed_key IS NULL AND e.min_age IS NULL AND e.outdoor_suitable IS FALSE
 AND EXISTS (SELECT 1 FROM exercise_tags x WHERE x.exercise_id=e.id AND x.tag_id='fitnessstudio')
 AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id AND r.source_type='dataset')
 AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_id=e.id::varchar AND a.entity_type='exercise')
 AND NOT EXISTS (SELECT 1 FROM exercise_media_assets m WHERE m.exercise_id=e.id AND m.media_type IN ('image','illustration') AND m.review_status<>'rejected');

CREATE TEMP TABLE revised_titles AS
SELECT t.exercise_id,t.locale,t.name,IF(t.locale='de',c.de_name,c.en_name) AS new_name
FROM term_review c JOIN exercise_translations t ON t.exercise_id=c.id
WHERE c.de_name<>'' AND t.locale IN ('de','en')
 AND NOT EXISTS (SELECT 1 FROM exercise_translations alt JOIN exercises e ON alt.exercise_id=e.id
 WHERE alt.locale=t.locale AND alt.exercise_id<>t.exercise_id AND NOT e.archived
 AND lower(alt.name)=lower(IF(t.locale='de',c.de_name,c.en_name)));
INSERT OR IGNORE INTO exercise_aliases SELECT exercise_id,locale,name FROM revised_titles WHERE name<>new_name;
UPDATE exercise_translations t SET name=b.new_name FROM revised_titles b WHERE t.exercise_id=b.exercise_id AND t.locale=b.locale;

DELETE FROM exercise_body_regions WHERE exercise_id IN (SELECT id FROM term_review WHERE regions<>'');
INSERT INTO exercise_body_regions SELECT id,region,IF(region=split_part(regions,',',1),'primary','secondary')
 FROM term_review,unnest(string_split(regions,',')) v(region) WHERE regions<>'';
DELETE FROM exercise_movement_patterns WHERE exercise_id IN (SELECT id FROM term_review WHERE patterns<>'');
INSERT INTO exercise_movement_patterns SELECT id,unnest(string_split(patterns,',')) FROM term_review WHERE patterns<>'';

DROP TABLE revised_titles;
-- Match explicit secondary equipment to the written setup. The original source
-- equipment alone is insufficient for exercises using an adjustable bench.
INSERT OR IGNORE INTO exercise_equipment (exercise_id,equipment_id,quantity_required)
SELECT c.id,q.id,1 FROM term_review c
JOIN exercise_translations t ON t.exercise_id=c.id AND t.locale='en'
JOIN equipment q ON NOT q.archived AND (
 (q.seed_key='external-incline-bench' AND contains(lower(t.instructions),'incline bench')) OR
 (q.seed_key='external-decline-bench' AND contains(lower(t.instructions),'decline bench')) OR
 (q.seed_key='external-preacher-bench' AND contains(lower(t.instructions),'preacher bench')) OR
 (q.seed_key='external-stability-ball' AND regexp_matches(lower(t.instructions),'exercise ball|stability ball'))
);

DROP TABLE term_review;
UPDATE search_index_state SET status='dirty',last_error=NULL;
INSERT INTO schema_migrations(version,name) VALUES (112,'review_gym_and_variants');
COMMIT;
