-- Compare the written steps to the titles of common bodyweight imports.
-- Preserve age holds and all source names.
BEGIN TRANSACTION;
CREATE TEMP TABLE term_review AS
SELECT e.id,v.* FROM (VALUES
  ('archer push up','45cc089feeb64d1474782ff6ca9b1f5b3fd40af55d8ffce0502ad5d08381d72e','Liegestütz mit seitlich ausgestrecktem Arm','Push-up with one arm extended sideways','chest,triceps,shoulders,core','push,brace'),
  ('back pec stretch','dfeb23b11a118a179f0132a997cb29eef1c5240b878458f59adfaca66fb9598f','Dehnung mit überkreuzten Armen','Crossed-arm upper body stretch','upper-back,shoulders,lats','stretch'),
  ('bodyweight incline side plank','8f1320cdf18ee921683a34107edcce0b98fc56f14473854997aa4d1852ba66f0','Seitstütz auf dem Unterarm am Boden','Floor side plank on the forearm','obliques,shoulders,glutes,core','brace'),
  ('bodyweight kneeling triceps extension','6eda981e11d776d63346210729b1c1a761a901a0a8e634087d7deec8188f32a2','Enger Liegestütz aus dem Kniestand in den hohen Stütz','Close-elbow push-up after kneeling setup','triceps,chest,shoulders,core','push,brace'),
  ('bodyweight side lying biceps curl','98659f1032696d2ca6a1c5734ee8859fbbb185633ace036ff86b9eea5125f9c8','Armbeugen in Seitenlage ohne Zusatzlast','Side-lying elbow curl without load','',''),
  ('bodyweight squatting row','1fd1e242c07546c1af388ad7a8db60471ed8924f4de02125d7a6931259acacde','Rudern aus der Kniebeuge mit festem Halt','Squat row with a fixed support','upper-back,lats,biceps,quadriceps,glutes','squat,pull'),
  ('bodyweight squatting row (with towel)','288f5aa71dd9693c1ba72f151ad76a165944376511cf2571a4562a1781bf4112','Kniebeuge mit Ruderbewegung und Handtuch','Squat with a towel rowing movement','quadriceps,glutes,upper-back,shoulders','squat,pull'),
  ('bodyweight standing calf raise','84ff6948aad6623a3ff78d37a8cc54d53c835e826b9ca800603802fd906b1bb6','Beidbeiniges Wadenheben mit Wandstütz','Double-leg calf raise with wall support','calves,ankles-feet','balance'),
  ('bodyweight standing close-grip one arm row','e7970dac0587991e5badf32de6db0a8897c277d7572aadce1ff90232e0499885','Einarmiges Kurzhantelrudern im neutralen Griff','Single-arm dumbbell row with neutral grip','',''),
  ('bodyweight standing close-grip row','960ef3a5543afec70c17a3e38f8540b0348809d864c957aa1cb2dfd3d9261768','Vorgebeugtes Rudern im engen Griff','Bent-over close-grip row','',''),
  ('bodyweight standing one arm row','f44968d98a2d3df06d773b3a825b5d4ceb1f9146de1d510d511222c0e2b8d6c2','Einarmiges Kurzhantelrudern im Stand','Standing single-arm dumbbell row','',''),
  ('bodyweight standing one arm row (with towel)','2201762a9059f6a57ce429492ae0a69c21a64bc47640f4ad10ef1e1f6be92508','Einarmige Ruderbewegung mit Handtuch im Stand','Standing one-arm towel rowing movement','',''),
  ('bodyweight standing row','6f6a9902e7c3511c58535d12f93bccbfd36fd4a37b587f7bf3251bd254236180','Rudern im Stand im Obergriff','Standing overhand row','',''),
  ('bodyweight standing row (with towel)','987fd4b6c9906fafce4193fd38d36ab7548149221ea721b9070acbed9746b371','Ruderbewegung mit Handtuch im Stand','Standing two-hand towel rowing movement','',''),
  ('calf push stretch with hands against wall','de045a38b34128f1296192d1625263d5df0755d82ec24fe8c9265a1b97c1f168','Wade mit gestrecktem Knie an der Wand dehnen','Straight-knee calf stretch at a wall','',''),
  ('chest and front of shoulder stretch micro','36893d2b2184f68902467e2d51640cf8c809d7f5fd43483af0146e390c62c93c','Arme vor der Brust kreuzen und Schulterblätter zusammenziehen','Arm cross with shoulder blade squeeze','',''),
  ('circles knee stretch','9ab12ac9f8b447f286a0ea2e3a03f25cae87a00c87528ff424f336e32e91ec25','Kniekreisen auf den Fußballen','Knee circles on the balls of the feet','calves,ankles-feet,quadriceps','mobility,balance'),
  ('clock push-up','647bbf4c0aafbfe615de4cb8d1eaf0e98eedf81915e2f30a82b6f7271744c05e','Liegestütz mit seitlicher Drehung und Armstreckung','Rotating push-up with arm reach','chest,triceps,shoulders,obliques','push,rotate'),
  ('cross body crunch','731be3cb2483813faa775e09a4a22c9ba33d7424308ec1584caefca98686f4e2','Diagonaler Crunch in Rückenlage','Supine cross-body crunch','obliques,abs','rotate,brace'),
  ('crunch (hands overhead)','e3f332bb3d041181f02303a7594bbc468db1362e274ad387d4d0ea90d585d319','Crunch mit Armen über dem Kopf','Crunch with arms overhead','',''),
  ('decline crunch','95e1f116dafd553894cb42e637448a13b114f05c0172ba0e94d5268b31f8db5c','Crunch auf der Negativbank','Decline bench crunch','',''),
  ('decline sit-up','5a9557d2b3e8fc35d0100082ca3443c93fc07884f94ea2da4ffb38f11a16044f','Sit-up auf der Negativbank','Decline bench sit-up','',''),
  ('elbow lift - reverse push-up','bbe09e6bac69c487f4fe0292db4e22b560287c930f2056a1b0324356f8e1f031','Oberkörper in Bauchlage mit den Händen hochdrücken','Prone upper body press-up','triceps,chest,shoulders,upper-back','push'),
  ('flexion leg sit up (bent knee)','097c6937e74d1d456926505451689c4e120124922fd83eaac93fba5489f4bdfb','Aufrollen mit beidseitigem Kniezug','Curl-up with double knee tuck','',''),
  ('flexion leg sit up (straight arm)','01eb26da7ecab08c7ba09934fa6875e7809276d4bd43c8e67e3b03d62ab49cb9','Klappmesser mit gestreckten Armen','Straight-arm V-up','',''),
  ('forward lunge (male) with bench','f2b8cedcd94687eac1136f2fe60f8b74abf929be42fdedad6925863305228370','Ausfallschritte vorwärts im Wechsel','Alternating forward lunges','quadriceps,glutes,hamstrings,calves','lunge'),
  ('groin crunch','2650ac8e46f7fa819dc9acce3de997897e01958f7017be6fffc1416b0507d30c','Beide Knie in Rückenlage zur Brust führen','Supine double knee tuck','hip-flexors,abs,core','brace'),
  ('hip raise (bent knee)','9d50619f0329336ada6f36aae4e986f0d3d58d56eeb38a800a47449910b0b03d','Beckenheben mit gebeugten Knien','Bent-knee hip raise','glutes,hamstrings,core','hinge'),
  ('incline leg hip raise (leg straight)','79c1b66b7ca49bd9a072b600696e491f7a8397070ceb92fd3f9e1801d2c634ca','Gestreckte Beine auf der Schrägbank anheben','Straight-leg raise on an incline bench','',''),
  ('incline reverse grip push-up','c51d52c43ed5769b6476867c971cd3facec5a92eb4f9502f2439bcd9ae0edcc5','Erhöhter Liegestütz mit kurzer Pause unten','Incline push-up with a pause at the bottom','',''),
  ('incline twisting sit-up','bc815385fe5e341af317b38892bb436908f8cd600c82ac4ffe775f54d646526b','Sit-up mit Drehung auf der Schrägbank','Incline bench sit-up with rotation','obliques,abs,hip-flexors','rotate,brace'),
  ('jack burpee','45f21c71315c44422e711a479581620ede9c1185d88545e0c0a62132fa4054d2','Burpee mit Liegestütz und Strecksprung','Burpee with push-up and vertical jump','full-body,quadriceps,glutes,chest,triceps,core','squat,push,jump,land'),
  ('kneeling push-up (male)','d44df647f04f128ee01a9eaa0b4de30ae4bebc0ddf031ee348e8e67f74a22e0c','Liegestütz auf den Zehen nach Start im Kniestand','Toe push-up from kneeling setup','',''),
  ('low glute bridge on floor','8797c412cd3b7e724b7528e741c3da97e53059353254bdb1b5e08c367edcc38d','Beckenbrücke mit Gesäßspannung','Glute bridge with top squeeze','glutes,hamstrings,core','hinge'),
  ('lunge with twist','24eeb7f1738895ca7fa900963b95382580bd3c943f22ba518fdebce7ae6f97bf','Ausfallschritt mit Rumpfdrehung','Lunge with torso rotation','quadriceps,glutes,obliques,abs','lunge,rotate'),
  ('lying elbow to knee','9bf7c1f19887b2a77b56fa6cd24c561458ed68a76bfb7fac3e0360c8711cb17f','Diagonaler Crunch mit Gegenbeinstreckung','Cross-body crunch with opposite leg extension','obliques,abs,hip-flexors','rotate,brace'),
  ('lying leg-hip raise','87b8d81d1dab6873c58f7b45bcdb1387366896b99bc09f54a854b9495d2bc06c','Gestreckte Beine in Rückenlage anheben','Supine straight-leg raise','hip-flexors,abs,core','brace'),
  ('modified push up to lower arms','632004d85cd18d73a6d2814beff6ebee1d548e93935bd796bc758b51f4300401','Liegestütz mit Wechsel auf beide Unterarme','Push-up lowering onto both forearms','triceps,chest,shoulders,forearms-grip,core','push,brace'),
  ('oblique crunches floor','3f7448c8f8f2b65e266a44aa6db67d1ac9be48b1e82e7a1ee97853e2fddf7dec','Seitlicher Crunch am Boden','Floor oblique crunch','obliques,abs','brace'),
  ('one leg donkey calf raise','9181c20cb4793564f97063a495c72ca7439b01f3566400bb3ed72c19862ba236','Einbeiniges Wadenheben mit festem Halt','Single-leg calf raise with steady support','',''),
  ('one leg squat','a3fe761ebb1f52ccf356012bcb952610e331a64b0c8013be51b650c65f8fa3bf','Einbeinige Kniebeuge mit vorgestrecktem Bein','Single-leg squat with free leg forward','quadriceps,glutes,hamstrings,calves,core','squat,balance'),
  ('outside leg kick push-up','3cca3ec733a08f2c5947bbd968a15bbbbbc8c456069fe3cfa0a32a1be466cf6a','Liegestütz mit seitlichem Beinschwung','Push-up with lateral leg kick','chest,triceps,shoulders,glutes,core','push,brace'),
  ('pike-to-cobra push-up','cb570b4b57ab6e16b58267b24a8571a75c641528b4e940a47c5d7de3e135612b','Liegestütz vom umgekehrten V zur Kobra','Pike-to-cobra push-up','shoulders,chest,triceps,glutes,core','push,mobility'),
  ('potty squat','a6b02424d2c9de9e5a7f4b09647ee24b9abc4fa5c6cd042c5fca5614e9ef33e1','Freie Kniebeuge mit kurzer Pause','Bodyweight squat with a brief pause','quadriceps,glutes,hamstrings,core','squat'),
  ('push and pull bodyweight','a83c3d0e817d5c5cf3087bcbc167e84a0603c8643f3692114c061158ee6f2b48','Zwei Liegestütze in Folge','Paired push-ups','chest,triceps,shoulders,core','push,brace'),
  ('push-up inside leg kick','0e2099305a050cd380e6d50082368bc0238e8574b23a720df9d275a3bec20188','Liegestütz mit abwechselndem seitlichem Beinheben','Push-up with alternating lateral leg lift','chest,triceps,shoulders,glutes,core','push,brace'),
  ('raise single arm push-up','2f5aca46ffd1748579aac0181d2e7b28c57162ab8c95613ba8179da344929938','Einarmiger Liegestütz mit seitlicher Armhaltung','One-arm push-up with free arm out to the side','chest,shoulders,triceps,obliques','push,brace'),
  ('rear decline bridge','59e79802abbd42e45b1380516410643e28c799bcae24ebafdd044b1dbe4d5c6f','Beckenbrücke am Boden mit Haltephase','Floor glute bridge with a pause','glutes,hamstrings,core','hinge,brace'),
  ('shoulder tap push-up','820fcfb0090c09f99fb0a868486491139d2feff3908195a7ec00dadb0248c8ca','Liegestütz mit Schultertippen','Push-up with shoulder tap','chest,triceps,shoulders,core','push,brace'),
  ('side bridge v. 2','5e21d7710127fd28e86e479e6b6e21a7631d77e4df492a0c1132cf59ed8cd341','Seitstütz mit gestapelten Füßen','Side plank with stacked feet','obliques,glutes,shoulders,core','brace'),
  ('side hip (on parallel bars)','2470f43d515decde941da2c3d35d83e2fea0476d3fdcc42bb060673f9d6533de','Seitliches Beinheben im Barrenstütz','Side leg lift on parallel bars','obliques,abs,shoulders,triceps,hip-flexors','brace'),
  ('side lying floor stretch','cee56aade5a53c093d72a46636124ef89538a9624db8d9a7f2b6a82e0b28ffa9','Seitdehnung am Boden mit Überkopfgriff','Side-lying stretch with overhead support','',''),
  ('side plank hip adduction','9e77b0af9378f6e18286946e52fbf924e9f8481bd8564ee840b4b7bfbcfe96cf','Oberes Bein im Seitstütz abspreizen','Side plank with top leg abduction','glutes,obliques,shoulders,hips','brace,balance'),
  ('side push neck stretch','c715561657bfbe88873a020b3b7a09330a726e3f1b9c34939817e0681b28deaa','Seitliche Nackendehnung mit Handkontakt','Side neck stretch with hand contact','',''),
  ('side push-up','42120f674a067946b1e0a7329c8b95d497b9cae10a761a1c3fdb48651ab33a4c','Seitliches Hochdrücken aus der Seitenlage','Side-lying press-up','',''),
  ('ski step','58622b53428bf1f90d087ddab9dea2dadb42191df93debd97145e2266a451572','Seitliche Skisprünge','Lateral ski jumps','quadriceps,glutes,calves,core','jump,land,balance'),
  ('spider crawl push up','c60e3a5f488ebc9e07ede3cfbc8c266a13330fd9a629be53a5ff84d5f0a20aa4','Liegestütz mit seitlichem Kniezug','Push-up with knee to same-side elbow','chest,triceps,shoulders,obliques,hip-flexors,glutes','push,brace'),
  ('spine stretch','8bffffe2fd29feb8d9c2fd3c1efec8d2da344a7fd0d3d4d6b9191b21ac0d67fa','Zurücklehnen im Langsitz mit Handstütz','Supported lean back in long sitting','',''),
  ('split squats','3b244fe32f23eb2faccfc0c158bf6f1289db600c1c8da5d0b3fd2c08b60c252c','Kniebeuge im Ausfallschritt','Stationary split squat','quadriceps,glutes,hamstrings,calves','lunge,squat'),
  ('standing calf raise (on a staircase)','361af9cb9bc89c4fe628b1191fa7c635cf813ac4b88cf13ad333aadd52a9dc13','Wadenheben an einer Treppenstufe','Calf raise on a step','',''),
  ('twist hip lift','b7fcae74fbf2312e4dd5cd6ef53c40ea2433424c5778276c2f6159cd65791bce','Beckenheben mit Drehung','Hip lift with rotation','glutes,hamstrings,obliques','hinge,rotate')
) v(original,fingerprint,de_name,en_name,regions,patterns)
JOIN exercises e ON e.canonical_name=v.original
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||instructions,'' ORDER BY locale)) AS digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=e.id AND t.digest=v.fingerprint
WHERE NOT e.archived AND e.seed_key IS NULL AND e.min_age IS NULL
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
DROP TABLE term_review;
UPDATE search_index_state SET status='dirty',last_error=NULL;
INSERT INTO schema_migrations(version,name) VALUES (108,'bodyweight_terms');
COMMIT;
