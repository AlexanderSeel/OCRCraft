-- Source instruction review. A "wheel run" is a rollout, "quads" a squat,
-- and apparatus names such as pull-up cage do not describe the movement.
DROP INDEX IF EXISTS exercises_category_idx;
DROP INDEX IF EXISTS exercises_default_phase_idx;
BEGIN TRANSACTION;
CREATE TEMP TABLE corrected_imports AS
SELECT e.id,v.* FROM (VALUES
  ('all fours squad stretch','62b2f07ff7c5bd71fa237a1efd7b90979f8203ee1e5a4eeb4da43f150250cbe7','mobility','cooldown','cooldown','mobility,recovery','stretch','quadriceps','hamstrings,glutes','Vordere Oberschenkel im Vierfüßlerstand dehnen','Quadriceps stretch on all fours'),
  ('arms apart circular toe touch (male)','26e0bf052d229e81563a1517d9286b5c7bb0a29a959f681a36f5fe3523873b28','strength','strength','main','strength','mixed','glutes','hamstrings,quadriceps,calves','Kreisende Rumpfbeuge mit seitlich gestreckten Armen','Circular toe touch with arms apart'),
  ('arms overhead full sit-up (male)','ed9aaca28f66db41640d797f899f6bd2ecdcdf48fecd04c5ed52aa339a67698b','strength','core','main','strength','mixed','abs','hip-flexors,lower-back','Sit-up mit Armen über dem Kopf','Full sit-up with arms overhead'),
  ('assisted hanging knee raise with throw down','ac1548aee6ed54aaa20e271b16fdc1fe4ac0a9b30a3e4dfa731c52146176c013','strength','core','main','strength','hang,brace','abs','hip-flexors,lower-back','',''),
  ('assisted lying leg raise with lateral throw down','f880e7c92e09d37082d01f73a078e5b37c9d9d5a4372b4b7c90e4b1b16e086dd','strength','core','main','strength','brace','abs','hip-flexors,obliques','',''),
  ('astride jumps (male)','ac28eb5482046b6125e33231936ba546c077083b37ab6dc0aa1cb33c43839ba2','drill','balance-agility','main','coordination,strength_endurance','jump,land','full-body','quadriceps,hamstrings,calves,glutes','Grätschsprünge aus der Kniebeuge','Squat to straddle jump'),
  ('band assisted wheel rollerout','817f0c454ffd362466b7504ed03ec69a312f04a22450f453e6ae3b2f18296812','strength','core','main','strength','brace','abs','lower-back','',''),
  ('barbell glute bridge two legs on bench (male)','b3211bf211d4ea543d03010e7f03812082bc846d268567b5a6519bd70f19dd31','strength','strength','main','strength','hinge','glutes','hamstrings,core','Beckenbrücke mit Langhantel und beiden Füßen auf der Bank','Barbell bridge with both feet on a bench'),
  ('barbell rollerout','fb249393bfaf097a555e73f40091ffbe262d12c818abb881428ac11c56550289','strength','core','main','strength','brace','abs','lower-back','',''),
  ('barbell rollerout from bench','50c80ebe549e140b27a029b8e5784a87529d4b544368febee3ee91d6ee03c382','strength','core','main','strength','brace','abs','shoulders,triceps','',''),
  ('barbell sitted alternate leg raise (female) with intermediate','a506d53ec2ff6a3c400b82d9a740226cc74ff9f747c9b4f6fc90a455185cea4d','strength','core','main','strength','mixed','abs','hip-flexors,quadriceps','Wechselseitiges Beinheben im Sitz mit Langhantel','Alternating seated leg raise with barbell'),
  ('barbell standing ab rollerout','0bd89b6b157a807134a685c24f412b236d35e6e347a7400eb1d15460b5fef82e','strength','core','main','strength','brace','abs','shoulders,lower-back','',''),
  ('barbell thruster','d565975df81f1156e3415aa2d9477d784867c95adb4f3de3fe542a55b4ea3a0c','strength','strength','main','strength','squat,push','shoulders','quadriceps,glutes,hamstrings,core','',''),
  ('bent knee lying twist (male)','a1efc0b18a771211442390ebaab5b5c9784754c851d36618e8857fe365c74943','strength','strength','main','strength','rotate','glutes','obliques,hip-flexors','Kniependel in Rückenlage','Bent-knee twist lying on the back'),
  ('cable kneeling rear delt row (with rope) (male) expanded','1b8c2d262651ff21cdd44d30bac6a55ae17d69ed6b1a9e114cc1d7032636b0c1','strength','strength','main','strength','pull','shoulders','upper-back,biceps','Kniendes Rudern am Seilzug für die hintere Schulter','Kneeling rear deltoid row with cable rope'),
  ('chest dip (on dip-pull-up cage)','0f745b7bf2006dc577fec32e413efe862e10172aac7b3780cd7b1de3226c49b8','strength','strength','main','strength','push','chest','triceps,shoulders','Brustbetonte Dips am Barren','Chest dips on parallel bars'),
  ('chest tap push-up (male)','991e87f780463e44a6bbb5037c08856200676702e24ffec60f42f92fb146e0a9','strength','strength','main','strength','push','chest','triceps,shoulders','Liegestütz mit Brusttippen','Chest-tap push-up'),
  ('dumbbell reverse grip row (female) hold','254a1e3da914a731d1d47c571a3dd5d5057b60ed982b1d45b78a5f93746c92c4','strength','strength','main','strength','pull','upper-back','biceps,forearms-grip','Kurzhantelrudern im Untergriff mit Haltephase','Underhand dumbbell row with pause'),
  ('dumbbell single arm overhead carry','d6878c73a781f834981031110ae818b5e708114858abbb5026e28eee8205331a','strength','carry-lift','main','strength_endurance,grip','carry','shoulders','upper-back,core','Einarmiges Überkopftragen mit Kurzhantel','Single-arm overhead dumbbell carry'),
  ('elbow dips','d646f35f8d5f9057c5365c86b022477131a75f0228376567149e52e2b9a75602','strength','strength','main','strength','push','triceps','chest,shoulders','',''),
  ('fierce style forward lunge (male)','d509a42087611bb6c19cdbfbac86c1b32ab15995ceecc1544ddf50b2fe2850c7','strength','strength','main','strength','lunge','glutes','quadriceps,hamstrings,calves','Ausfallschritt vorwärts – Importvariante','Forward lunge – imported variation'),
  ('forward lunge (male) with bench','12e878947e12eb4d8d978555e93fa15f3366388a74c4519b5b4236be4bb13890','strength','strength','main','strength','lunge','glutes','quadriceps,hamstrings,calves','Ausfallschritt vorwärts mit Bank','Forward lunge with a bench'),
  ('glute bridge two legs on bench (male)','ec63cac44042652c3d6823451caa4ca26e3b89b7a7e3ef7c8469e4b43303ed82','strength','strength','main','strength','hinge','glutes','hamstrings,core','Beckenbrücke mit beiden Füßen auf der Bank','Bridge with both feet on a bench'),
  ('hands reversed clasped circular toe touch (male)','541892e78a374b406d89baab892096ccc9b9d256f71bd4d1ea50e64d52ef9b5a','strength','strength','main','strength','mixed','glutes','hamstrings,quadriceps,calves','Kreisende Rumpfbeuge mit verschränkten Händen','Circular toe touch with clasped hands'),
  ('impossible dips','d050ea4388a24efb12c2224d7948a0e87aaaf2cbc962215528ee22677c724f77','strength','strength','main','strength','push','triceps','chest,shoulders','',''),
  ('improved sphinx','095376440f8cd9e57c8b284d8ecd3ac572528b68e27e4af7021fb502ca7a2756','strength','strength','main','strength','mixed','lower-back','glutes,hamstrings','',''),
  ('inclined style pelvic tilt into bridge','0e724b10a3753ed1d7d59b18c1710a29e46f7ca2ea5648b1a127e8ccb44295e0','strength','strength','main','strength','hinge','glutes','hamstrings,core','Beckenkippen mit Übergang zur Brücke','Pelvic tilt into a bridge'),
  ('intermediate style kneeling plank tap shoulder (male)','02d50d8195606a1674f109740770db0b820e449661cbe55d7a437f2783b641b4','strength','core','main','strength_endurance','brace','abs','shoulders,triceps','Schultertippen im Kniestütz – Importvariante','Kneeling shoulder tap – imported variation'),
  ('inverse leg curl (on pull-up cable machine)','a667f3de189eabc8da5ccd731f40b2a29bca36f5ccd0917d116756fdfb13e0a2','strength','strength','main','strength','pull','hamstrings','glutes,calves','',''),
  ('jack jump (male)','1ad8f323d642d0efe2fa397f45273260c9ca0c071a8beb913c305df6fe8b85ff','drill','balance-agility','main','coordination,endurance','jump,land','full-body','quadriceps,calves,glutes','Hampelmann mit Armheben','Jumping jack with arm raise'),
  ('kettlebell thruster','fd40c7ef8aa6e64965646a41be0e0ab31a5cb4867072596edc7bb8d26c080a0d','strength','strength','main','strength','squat,push','shoulders','quadriceps,glutes,core','',''),
  ('kneeling push-up (male)','e904441239fa5337d8f8394a6886b0d51156d5ff40bbe3fd73d6505fa817f2a5','strength','strength','main','strength','push','chest','triceps,shoulders','Liegestütz im Kniestand','Kneeling push-up'),
  ('korean dips','7731f2fee7b62c7edfd611bcc1f8d6739ee60cd6fef48e9f176e64e3d9b60631','strength','strength','main','strength','push','chest','triceps,shoulders','',''),
  ('modified hindu push-up (male)','624107685712ee02b87e96d22ed9ca4a759525c1db010bb32e21fbceed5f458b','strength','strength','main','strength','push','chest','triceps,shoulders,core','Abgewandelter Hindu-Liegestütz','Modified Hindu push-up'),
  ('prisoner half sit-up (male)','7ad98f831679c154d030295ea580acf0f5d5d31af15edae39aa150f37e021ca5','strength','core','main','strength','mixed','abs','hip-flexors','Halber Sit-up mit Händen am Hinterkopf','Half sit-up with hands behind head'),
  ('quads','c56bd366dfc1b2cd9fdcc014079dc5f0540de84d245af9067c549987cadec327','strength','strength','main','strength','squat','quadriceps','hamstrings,glutes','Kniebeuge bis zur Waagerechten','Squat to parallel'),
  ('quads complex','b6906c56a039633fc683341d8a43b20317ac0f165fb226fffae424e7d65565a6','strength','strength','main','strength','mixed','quadriceps','hamstrings,glutes','',''),
  ('quick feet v. 2 with bent','baf07687ce347a631ab50f974cb11d6fbd8428bd75ec3aadc2d99971f0c3bb22','drill','balance-agility','main','coordination,speed','agility','quadriceps','calves,hamstrings','Schnelle Schritte mit gebeugten Knien','Quick steps with bent knees'),
  ('resistance band hip thrusts on knees (female)','4ce9190b4aa36275dc91b4e1ab1b13452ed5062eb591d03b1efc335be4a330f4','strength','strength','main','strength','hinge','glutes','hamstrings,quadriceps','Hüftstreckung im Kniestand mit Widerstandsband','Kneeling hip extension against a band'),
  ('ring dips','7e458c406ae93b050dce212f52f147deea50989a3cc3b6586a5153cf127cdfd9','strength','strength','main','strength','push','triceps','chest,shoulders','',''),
  ('roller back stretch','113eef052311fd9c4be5f39514febbf6b3af9b231661fad03c640e3f79b63f5f','mobility','cooldown','cooldown','mobility,recovery','stretch','lower-back','hamstrings,glutes','Rückendehnung mit Rolle','Back stretch with a roller'),
  ('roller body saw','b9bbb1d78f6130e5e0de61f3d39fdec9326187fb656bcb9aa08f55c8e0d08712','strength','core','main','strength','brace','abs','shoulders,triceps,core','Unterarmstütz mit Vor- und Zurückrollen','Forearm plank body saw on a roller'),
  ('roller hip lat stretch','16f937d1577e2444db38b4abf942704c6f572a58b5367ad03d080a5eb683c883','mobility','cooldown','cooldown','mobility,recovery','stretch','glutes','hamstrings,quadriceps','Hüft- und Latissimusdehnung mit Rolle','Hip and lat stretch with a roller'),
  ('roller hip stretch','efb2cf5992a99b30e7e8e60c0420a10b12988376d6c3eb957e4d0e37e51f878d','mobility','cooldown','cooldown','mobility,recovery','stretch','glutes','hamstrings,quadriceps','Hüftdehnung mit Rolle','Hip stretch with a roller'),
  ('roller reverse crunch','829c9b1185ad317cdb348e99a7fdac5830c2806393043a5d008fe0269bd1effd','strength','core','main','strength','mixed','abs','hip-flexors','Umgekehrter Crunch mit Rolle zwischen den Füßen','Reverse crunch with roller between feet'),
  ('roller seated single leg shoulder flexor depresor retractor','789c62b0d5c8c90ba97b75e245528b2cfb7fc67b2137fa7875d3d7e19695b1cd','strength','strength','main','strength','mixed','shoulders','upper-back,core','Frontheben mit Rolle im Sitzen','Seated front raise with a roller'),
  ('roller side lat stretch','fbabe579e774e3fe6a952886a74cebd25d18a7f76c25d3e50ec47c24166387db','mobility','cooldown','cooldown','mobility,recovery','stretch','lats','shoulders,triceps','Seitliche Latissimusdehnung mit Rolle','Side lat stretch with a roller'),
  ('run (equipment)','fe178ca9c304bb4a69d9f2b3b735fbee01517148f52c4c3a9a7238ff1aea5e5e','endurance','running','main','endurance','run','full-body','quadriceps,hamstrings,calves,glutes','Laufen auf der Stelle mit Kniehub','Running in place with high knees'),
  ('scapula dips','847ac18004860d67304b8095232d19e9b062f03aa9516ad0a7e25b57d93fe22d','strength','strength','main','strength','push','upper-back','shoulders','',''),
  ('scissor jumps (male)','7501319a2755ab6f0dbfcdcdd734f91e255febc15150c502210011bb245f7c70','drill','balance-agility','main','coordination,strength_endurance','jump,land','full-body','quadriceps,hamstrings,calves,glutes','Scherensprünge','Scissor jumps'),
  ('seated calf stretch (male)','dad54457f5093b975a8d663c37c4ac82d73b8c19b62d060dbf623fdb148d733a','mobility','cooldown','cooldown','mobility,recovery','stretch','calves','hamstrings','Wadendehnung im Sitzen','Seated calf stretch'),
  ('semi squat jump (male)','c02e9213e650a5da90d3fb0c79cd00ca8794dc954731249b4af875eeb6e57df1','drill','balance-agility','main','coordination,strength_endurance','jump,land','full-body','quadriceps,hamstrings,calves,glutes','Sprung aus der halben Kniebeuge','Half-squat jump'),
  ('sphinx','396f02a2dc75d7a78d758df62e4b855279ce6b14f0073e8e749c3aa200551275','strength','strength','main','strength','hinge','lower-back','glutes,hamstrings','Brustheben in Bauchlage mit Unterarmstütz','Prone chest lift on forearms'),
  ('standing wheel rollerout','3e77a528fbb10bd6be78afaf33b6a2abfa31b836385bb69db74b3cbc2e9bbbf4','strength','core','main','strength','brace','abs','lower-back,shoulders','',''),
  ('swimmer kicks v. 2 (male)','1b01f23099d0c071ea9a72d42ca42c05379852854b10f94de69785dabf485d3d','strength','strength','main','strength','mixed','glutes','hamstrings,quadriceps,calves','Wechselschlag der Beine – Variante 2','Swimmer kicks – variation 2'),
  ('triceps dips floor','8100a34b15bdbcc352d3ab5b0ad1dc45d0d2fefe85ebb0d443fe77f9f51982bb','strength','strength','main','strength','push','triceps','chest,shoulders','',''),
  ('two toe touch (male)','22d05592c0cbc1732aad3e35281e54db0d4fdbbc78d7f36a6da8dd6407a15ef7','mobility','cooldown','cooldown','mobility,recovery','stretch','hamstrings','lower-back,calves','Vorbeuge zu den Zehen mit beiden Händen','Standing two-hand toe touch'),
  ('weighted cossack squats (male)','a2ff9891a4ae722806985280c2a29504f6a1c00b1698f0f194329ebaafa06d43','strength','strength','main','strength','squat','glutes','quadriceps,hamstrings,calves','Kosakenkniebeuge mit Zusatzgewicht','Weighted Cossack squat'),
  ('weighted three bench dips','1c744e8ec0af43058197fcf8fe50c6bbf1a8159ecb484be2e1ea88fe0866287e','strength','strength','main','strength','push','triceps','chest,shoulders','',''),
  ('weighted tricep dips','9b0040ee258baca5bb68eb6084b80b5a4f1c9dd17db8688fc6a53f2dc4d7e411','strength','strength','main','strength','push','triceps','chest,shoulders','',''),
  ('wheel rollerout','dbfee4e402041462958e07865084235c82c9c2f77d4fc638bbee0a7c43e9c9f6','strength','core','main','strength','brace','abs','lower-back','',''),
  ('wheel run','f69e5ec32efaf4b172b48b897025ea02a4e8de065e828453f030ed41623a1aa5','strength','core','main','strength','brace','abs','core,shoulders,lats','Ausrollen mit dem Bauchroller aus dem Stütz','Ab wheel rollout from plank')
) v(original,fingerprint,kind,area,phase,goals,patterns,main_region,supporting,de_name,en_name)
JOIN exercises e ON e.canonical_name=v.original
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||instructions,'' ORDER BY locale)) AS digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=e.id AND t.digest=v.fingerprint
WHERE NOT e.archived AND e.seed_key IS NULL AND e.min_age IS NULL
 AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id AND r.source_type='dataset')
 AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_id=e.id::varchar AND a.entity_type='exercise');

-- Preserve aliases and skip names that would collide with a local variant.
CREATE TEMP TABLE better_names AS
SELECT t.exercise_id,t.locale,t.name,IF(t.locale='de',c.de_name,c.en_name) AS new_name
FROM corrected_imports c JOIN exercise_translations t ON t.exercise_id=c.id
WHERE c.de_name<>'' AND t.locale IN ('de','en')
 AND NOT EXISTS (SELECT 1 FROM exercise_translations alt JOIN exercises e ON alt.exercise_id=e.id
 WHERE alt.locale=t.locale AND alt.exercise_id<>t.exercise_id AND NOT e.archived
 AND lower(alt.name)=lower(IF(t.locale='de',c.de_name,c.en_name)));
INSERT OR IGNORE INTO exercise_aliases SELECT exercise_id,locale,name FROM better_names;
UPDATE exercise_translations t SET name=b.new_name FROM better_names b WHERE t.exercise_id=b.exercise_id AND t.locale=b.locale;

UPDATE exercises SET exercise_type=p.kind,category=p.area,default_phase=p.phase FROM corrected_imports p WHERE exercises.id=p.id;
DELETE FROM exercise_training_goals WHERE exercise_id IN (SELECT id FROM corrected_imports);
DELETE FROM exercise_movement_patterns WHERE exercise_id IN (SELECT id FROM corrected_imports);
DELETE FROM exercise_training_phases WHERE exercise_id IN (SELECT id FROM corrected_imports);
INSERT INTO exercise_training_goals SELECT id,unnest(string_split(goals,',')) FROM corrected_imports;
INSERT INTO exercise_movement_patterns SELECT id,unnest(string_split(patterns,',')) FROM corrected_imports;
INSERT INTO exercise_training_phases SELECT id,phase FROM corrected_imports;
DELETE FROM exercise_body_regions WHERE exercise_id IN (SELECT id FROM corrected_imports);
INSERT INTO exercise_body_regions SELECT id,main_region,'primary' FROM corrected_imports
UNION ALL SELECT id,unnest(string_split(supporting,',')),'secondary' FROM corrected_imports WHERE supporting<>'';
DROP TABLE better_names;
DROP TABLE corrected_imports;
UPDATE search_index_state SET status='dirty',last_error=NULL;
COMMIT;
CREATE INDEX IF NOT EXISTS exercises_category_idx ON exercises(category);
CREATE INDEX IF NOT EXISTS exercises_default_phase_idx ON exercises(default_phase);
INSERT INTO schema_migrations(version,name) VALUES (104,'import_names_and_movements');
