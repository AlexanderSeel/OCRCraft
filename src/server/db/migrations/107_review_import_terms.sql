-- Review the imported description, not just the provider title. The original
-- names remain searchable and the data stays held for content approval.
BEGIN TRANSACTION;
-- These movements need a technical review before any age can be proposed.
-- Do not infer a numeric threshold or mark an audience as eligible.
CREATE TEMP TABLE technique_review AS
SELECT e.id,e.canonical_name FROM (VALUES
  ('archer pull up','d2433565e8826a8e3e6c1afcd9755e5cc6d4db2a076d2f2c79de92b5d1a289e9'),
  ('back lever','34b0d16a6a045d22b4a72638d454ef6137d0ca59e291aa9940165226788eb7f1'),
  ('barbell clean and press','19af019aeb225d704be9fadaf951041653cf3715eddf9ccc8fe11615a2b61ab9'),
  ('box jump down with one leg stabilization','dc1e3bf97f8ac5b25f8b14a6ef0465b0260aeeaa72565b35f82aa406b778580a'),
  ('frog planche','d291c729fa09707195f52046302039cf34c166eb690bb3e5122c211b9a1a5b08'),
  ('front lever','65d9098b4eb3f33e762fe43bbb80a067798b109bb1ee425977554e454167fa4c'),
  ('front lever reps','6527bedf47c746e0ae7030ef9bab8cec855391a0a8e25b860f6303b54570e43e'),
  ('full maltese','cec35faf802cdef91e7b44950c0e4b5475c4f55d9934967911dc22e3beefda34'),
  ('full planche','7784b9db05ea6f1d997617c63df26bd5edeb79c46678e3c777e83d218675ec3f'),
  ('handstand','ef213fa630e19a275c0fc5b2fcec0a7c530bbbb9aca054b58f911962af76927c'),
  ('handstand push-up','9766d6ba27cace911e2333105cba4827f9df7b62d56a4862e4b8c4d2c254074b'),
  ('incline push up depth jump','cafb976806cf11751f835e01eb931c917e13fb80d5892b9691d7d15e7f5ca018'),
  ('kettlebell advanced windmill','d9739257c9472c27e417253b2a3dae1eb44db5b2cd06205b98f827a9c8f64153'),
  ('kettlebell double alternating hang clean','04755c5d7953ebfc81f8adff9a2cb06b486245003e2106e511933bc74dcfe77b'),
  ('kettlebell double jerk','2d5b60491499c0cff85dfc7facea01252aae31a19f3ae2135fe6e5f89cc81e45'),
  ('kettlebell double push press','1e330a51187cf03a07e9b8e28ff62974a1e76aaa20912cfa1fc93a40bbe8703f'),
  ('kettlebell double snatch','890073023d05d7880e04542f0f5b7b80d47a286c5160952a81b7910169bcc779'),
  ('kettlebell double windmill','d1780add9105a16dda491ce81ab4d6cb2e40c62c1f9ad18755b3cb282931996c'),
  ('kettlebell turkish get up (squat style)','2226b263d629c8a4389a925e178afa6d15f195c123ee800858d8b81b0a2df668'),
  ('kipping muscle up','c99e13f91374f353c71195ae47b1705c65c2a9d5eb28da4846d2cac4306fd547'),
  ('lean planche','484928b6d4c115d3d99ae4e144d689df3ed55b329aff31ec0c0515e4f46d69b5'),
  ('muscle up','bfa4afa9e51f58a3eec5361a51e4ed24efc07d0554f195eaee78e5f12b44c022'),
  ('muscle-up (on vertical bar)','bf698350a1c3f41dccbeaa86109d05157b06b10884cdb6380e799374e0212ced'),
  ('one arm chin-up','c63f59b06a00032ba78df50a7abb34b556ae97646384de2270cd19328d978c40'),
  ('one arm dip','854d6b18f417c53f651c2fad33785d9af0a94f7bdd1287af4eac62ec61c2cfc8'),
  ('plyo push up','01d247d1e72e4302e229e6bf563e02ec424fa956bfe015e6e771200f8e292c69'),
  ('power clean','e6035e124febb466ed473cde07ef3c46eb32acd9967b0a8522a376e4dac90c2d'),
  ('smith behind neck press','79649ad5e87cba4e53c3d30c68059c5b4bd47102aa7dee60f07f8300e1bb4e09'),
  ('snatch pull','b9e8eeef281c046d28e8f0de09acc09ce1ba6991d2fb164245e65b7fe9403750'),
  ('stalder press','13f15b26cce8717d2f67e6927df77a9b84e158a96dca03eecd939992053ccb93'),
  ('standing behind neck press','e0e8f3f70c20b3f4f46a11f10e700d046aef3be65cd8de96cfcf8130a528666e'),
  ('straddle maltese','193940d86f1bca00a87ef56d1056ee79a6360755a4d59b9ee0bf1c04d80d5b5d'),
  ('straddle planche','6637de2b35029edf5d9e8ce3416818e3d84833383741f3dc697d369830fe7fed'),
  ('weighted hanging leg-hip raise','f8671a5078983d4a70f8391b671e9821aa81b6b0bdcf33719e9a84e570d5ed4b'),
  ('weighted muscle up','d75a885aee9aca918b89043fc80e27a070b1b8aa3ff8c07408ab0202bfdbd9c8'),
  ('weighted muscle up (on bar)','bdbea1191f977b0d21b6c280a936b73a82b7565feb9d47299b438750bad92677'),
  ('weighted pull-up','e6dc1f3f63a5aa4e60b9100ad84100412a736f04439ff039f9826982f6e0896b'),
  ('weighted one hand pull up fast','340b0314a1c54956f484a44e889985fa258bcad503651b1cb3bdb5fbb5f4c9c1'),
  ('stretched full planche push-up','4ed0520746e110f0ae7b0282b106e342a7dfac549e0db9fe48f8a3da225d221f'),
  ('kipping muscle up with triple','9ba004ea9c98faf4735382a9f6c8ea85d5587b9eaade192866ce53fd30af001f'),
  ('macro style weighted one hand pull up','e6b0429db82f1e8bc9c5d4cb542a90e92e25cbd1b4b2f437a484cc69f7aa2b17'),
  ('kettlebell pistol squat','0087c1488f2de4159c5c25a049d74833545cfe7750c8bde586fe54247c20555e'),
  ('weighted drop push up','b6fcb7f3ce6eb6a9ebbb0152bcd1b3a3540204e9c87733175906be6060364051')
) v(original,fingerprint) JOIN exercises e ON e.canonical_name=v.original
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||instructions,'' ORDER BY locale)) AS digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=e.id AND t.digest=v.fingerprint
WHERE NOT e.archived AND e.seed_key IS NULL AND e.min_age IS NULL
 AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id AND r.source_type='dataset')
 AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_id=e.id::varchar AND a.entity_type='exercise')
 AND NOT EXISTS (SELECT 1 FROM exercise_media_assets m WHERE m.exercise_id=e.id AND m.media_type IN ('image','illustration') AND m.review_status<>'rejected');
UPDATE exercises SET risk_level='high',difficulty='advanced',
 coordination_complexity='complex',progression_required=true,supervision='direct',
 impact_level=IF(regexp_matches(canonical_name,'jump|plyo|drop push'),'high',impact_level)
WHERE id IN (SELECT id FROM technique_review);
UPDATE exercise_details SET difficulty='advanced',supervision='direct',
 child_youth_variant=CASE WHEN locale='de' THEN 'Keine Altersfreigabe. Voraussetzungen, Aufsicht und Aufbau zuerst fachlich prüfen.'
 ELSE 'No age clearance. Review prerequisites, supervision and setup first.' END
WHERE exercise_id IN (SELECT id FROM technique_review)
 AND child_youth_variant IN ('Erst nach Prüfung von Alter, Können und Aufsicht durch die Trainingsleitung einsetzen.',
 'Use only after the coach has checked age, ability and supervision.');
DROP TABLE technique_review;

CREATE TEMP TABLE term_review AS
SELECT e.id,v.* FROM (VALUES
  ('active style cable pushdown','a6016b7d522143004d05e16c51f4c354bedd30e6da5c3b7af3b90b5175e4f9d0','Trizepsdrücken am Kabelzug – dynamische Variante','Cable triceps pushdown – dynamic variation','',''),
  ('assisted standing chin-up with focused','e31b3dfd005e1d51722b690b8b35d3c90ff57cc3e860d962109d802152d58fa3','Unterstützter Klimmzug im Untergriff aus dem Stand','Assisted standing chin-up','',''),
  ('athletic style battling ropes','2ec5c65a85afd47dccea7ea581ae494dc22838624410582e02970b72489a4207','Wechselschläge mit schweren Seilen','Alternating battle rope waves','',''),
  ('band alternating v-up with simple','6bcb6fb02fcf2ef1ca5de913af7bd00ee102b51e061e8b5b30a3a685ce0d9919','Wechselseitiges Klappmesser mit Band – Grundform','Alternating band V-up – basic variation','',''),
  ('band stiff leg deadlift','9aa7263b1860cc5eb0f39aa054a69ed45011010aacfabd91e577416e468d7eb0','Kreuzheben mit Band und fast gestreckten Beinen','Stiff-leg deadlift with a resistance band','hamstrings,glutes,lower-back,core','hinge'),
  ('band straight back stiff leg deadlift','6a00c39da438884ef1d51043ec79366e9827a4404fd8895694ac5348e837e3dc','Kreuzheben mit Band und neutralem Rücken','Straight-back band deadlift with nearly straight legs','hamstrings,glutes,lower-back,core','hinge'),
  ('band underhand pulldown with classic','4d017a3a1f491b447b63ba121742b7e8680efa7464087902cf92d00052160cfd','Latzug mit Band im Untergriff – klassische Variante','Underhand band pulldown – classic variation','',''),
  ('band bent-over hip extension','f43706a51765c028569a324e71ba54f0c936014f11e96e9d51a70d0f7305b104','Hüftstreckung mit Band in Vorneigung','Bent-over hip extension with a band','glutes,hamstrings,core','hinge'),
  ('band one arm standing low row - lateral variation','634e66c2f3940ee40b308327b1462496b20a92d665476ced32232e4cded07852','Einarmiges Rudern am tiefen Bandzug im Stand','Standing single-arm low band row','',''),
  ('band vertical pallof press - seated variation','629ac89a238fa271ec3d08d48ce75e33595c4ae6a97d89579ba876875254a025','Vertikales Pallof-Drücken im Sitz mit Band','Seated vertical Pallof press with band','',''),
  ('barbell bent arm pullover - powerful variation','cd94e5af1416773d0b843f6ba0410f1a44454fc113fc9ff090a633764bebabff','Überzüge mit Langhantel und gebeugten Armen – Kraftvariante','Bent-arm barbell pullover – power variation','',''),
  ('barbell decline close grip to skull press','7b28d351245b027036220eefd7f5a3666c95ae2291f39ec33dc7ad14def1cbdf','Enges Drücken mit Trizepsstreckung auf der Negativbank','Close-grip decline press into triceps extension','',''),
  ('barbell reverse wrist curl - prone variation','808b3a242b5894c9a3213193a68501aec318fddbd21b67675c6c2e7c7b10fe1a','Handgelenkstrecken mit Langhantel im Obergriff','Overhand barbell wrist extension','',''),
  ('barbell standing close grip military press','d70ad03fd03b791dc7e4b79f9b8a899e30c44354231511d50554fd93fb962ce7','Enges Schulterdrücken im Stand mit Langhantel','Close-grip standing barbell press','',''),
  ('barbell standing wide military press','aea08e6f1c1e8e0464b627c016d590795ee34f5e7c0053ca515553d5285051af','Breites Schulterdrücken im Stand mit Langhantel','Wide-grip standing barbell press','',''),
  ('cable cross-over revers fly','eecd83ac7c07d5b596ef36e51ea552a28966a57ec92620f4fb3d8feaa3a20d3b','Überkreuztes Rückwärtsführen der Arme am Kabelzug','Crossed-cable reverse fly','shoulders,upper-back','pull'),
  ('cable incline fly (on stability ball)','d33047c75e93a905802b04e3ef971ac67748d716979bcdb555a7cf454e1d3f2d','Schräger Brustzug am Kabel auf dem Gymnastikball','Incline cable fly on a stability ball','',''),
  ('cable middle fly','6a4e77878cfde8fa9a8362066f00a2146440ea53da1d720061d188c84c7d4c4f','Brustzug am Kabel auf mittlerer Höhe','Mid-height cable fly','',''),
  ('cable one arm decline chest fly','c82dd771345fec83d8963a07b15c03742b4aeb0c4e7088527d32161aa1c6f879','Einarmiger Brustzug von oben nach unten am Kabel','Single-arm downward cable fly','',''),
  ('cable standing fly','a028db10ddcb702fe95f4b65272fb66f051a5742b7c3c1b2bcd195e056907d34','Brustzug im Stand am Kabel','Standing cable chest fly','',''),
  ('cable incline bench row - elite variation','5e5c5ad17d7a63e4c02c7489578fb6d387914f52d4cd4f59ae0dab343554eadb','Rudern am Kabelzug auf der Schrägbank – Zusatzvariante','Incline bench cable row – alternate version','',''),
  ('cable kneeling crunch - gentle variation','39ea3cf50cfe2a1cef2e2e6894b637d780680af0f86252bc5052f9b3bfd5205e','Kniender Crunch am Kabelzug – sanfte Variante','Kneeling cable crunch – gentle variation','',''),
  ('cable kneeling triceps extension','7e2220b2036b7bd9c51d596fb815b3b99609f0d4fdf81288f9e817dbaff1f683','Trizepsstrecken im Kniestand am Kabelzug','Kneeling cable triceps extension','',''),
  ('cable one arm incline press with rigid','73b16700c1a1305b2273a0e0303c075f4cbb0f10d40bf8b33d914e1adedaed15','Einarmiges Schrägdrücken am Kabel mit stabilem Rumpf','Single-arm incline cable press with steady torso','',''),
  ('cable twisting pull with intensified','6867cef9741e9912ac43bf506d340783966d06b4601b33572a2c9d092dd936e7','Zug mit Rumpfdrehung am Kabel – Zusatzvariante','Rotational cable pull – alternate version','lats,biceps,shoulders,obliques','rotate,pull'),
  ('chair leg extended stretch with modified','8e0e2646520a5e65b49c5b8daa710c9c2ee4d3fff52e078c0b96ae9076e1bb95','Beinrückseite im Sitzen auf dem Stuhl dehnen','Seated hamstring stretch on a chair','hamstrings,calves,hips','stretch,hinge'),
  ('complete style ez bar lying close grip triceps extension behind head','bb982f360a56370f7e509fb38de18a06099107efc91df5cb730f89f43aaea39d','Enge Trizepsstreckung mit SZ-Stange hinter dem Kopf im Liegen','Lying close-grip EZ-bar triceps extension behind the head','',''),
  ('dumbbell incline twisted flyes','9dfe5c5a3fd0129819d948b4edf246b79d1b4a0351c4dcdd3dc3ec2d8a3d1445','Brustöffnen mit Kurzhanteln und Griffdrehung auf der Schrägbank','Incline dumbbell fly with grip rotation','chest,shoulders,biceps','push,rotate'),
  ('dumbbell one arm bench fly','80f0a0edf6a5888d1ff3081979e0f1029e8fd38bca6847990c3799c7df7a963c','Einarmiges Brustöffnen mit Kurzhantel auf der Bank','Single-arm dumbbell fly on a bench','',''),
  ('dumbbell rear fly','85b1e1225ba36f0e8bcc1a1b659bdbeab47ddd99141d505704b60a3ae875c503','Vorgebeugtes Seitheben mit Kurzhanteln','Bent-over dumbbell reverse fly','shoulders,upper-back','pull'),
  ('dumbbell decline shrug - rigid variation','f82de058be2d6e26336c48ea67992075cef5ced1a42fa4f73886bb1f49ae5254','Schulterheben mit Kurzhanteln auf der Negativbank','Decline bench dumbbell shrug','',''),
  ('dumbbell iron cross - improved variation','c44e598caf3bbba6d970f01b3b37d9623707f6431479e14c0b242adb099d8df6','Eisernes Kreuz mit Kurzhanteln – Zusatzvariante','Dumbbell iron cross – alternate version','',''),
  ('dumbbell over bench one arm wrist curl - strength variation','8eeaec8fb99d3b4f7e46e66998479ef4f43175a247bca222aba28fde1eb7ff07','Einarmiges Handgelenkbeugen mit Kurzhantel auf der Bank','Single-arm dumbbell wrist curl over a bench','',''),
  ('dumbbell revers grip biceps curl','0e0e044dbe3f26e2dbd54c8902732801b6167ad20d41b121f36a91ecb942fea6','Bizepscurl mit Kurzhanteln im Obergriff','Overhand dumbbell curl','',''),
  ('dumbbell seated revers grip concentration curl','b80e8e032531d09958f57b378b08204a86e7bae59be157b63a2846cd41a6205a','Konzentrationscurl mit Kurzhantel im Obergriff im Sitz','Seated reverse-grip concentration curl','',''),
  ('dynamic style barbell lying back of the head tricep extension','6b175086fbacbeb378c0fde50d39da1cc4ddb661064b106cc2633c47097221d9','Trizepsstrecken im Liegen hinter dem Kopf mit Langhantel','Lying barbell triceps extension behind the head','',''),
  ('exercise ball hip flexor stretch pointed','41d75119c47e0127970c1a6fe6bc32176db731ddeb4e7483c0a6c5d9a56e08aa','Dehnung der Hüftbeuger mit Gymnastikball im Kniestand','Kneeling hip flexor stretch using a stability ball','',''),
  ('extended style inverted row','b9338429dd57525de64845202e190acbd6f98368c998574ad29a26a4ba80dd3b','Rudern im Schräghang – Zusatzvariante','Inverted row – alternate version','',''),
  ('fast style resistance band seated hip abduction','0384cbc51c46203901de06a8e5fdd862937f2a0deaaaec1d4edefb22fc283aa9','Schnelles Öffnen der Knie im Sitz mit Band','Fast seated hip abduction with band','',''),
  ('hanging pike with intense','4b199a2ae66f6ec6610374f8e916900ffb7ac527b585950ae908533c0fcf1106','Gestrecktes Beinheben im Hang – Zusatzvariante','Hanging pike – alternate version','',''),
  ('high style scapula push-up','29b177a4358841c351c5b4dd39a155651861231175ff9a72cebb3ee045b75732','Schulterblatt-Liegestütz im hohen Stütz','High plank scapular push-up','',''),
  ('incline push-up (on box) - active variation','4a1d9bae718fa78b2e625e4dcf37baf350f06ece6ea6345628bf5fd4a8a2aa8b','Liegestütz an der Box – dynamische Variante','Incline box push-up – dynamic variation','',''),
  ('inverted style smith seated shoulder press','0fbcfcc35bc4cda2c029378ea64c4ca17b8a6080f0b5dab0f0040e1088716edb','Schulterdrücken im Sitzen an der Multipresse – Zusatzvariante','Seated Smith machine shoulder press – alternate version','',''),
  ('lever seated reverse fly','e130c4e5667715e459d55899726ba792f912cc868621f2f2163787527b5c438b','Rückwärtiges Armöffnen im Sitzen am Gerät','Seated machine reverse fly','shoulders,upper-back','pull'),
  ('macro style close-grip push-up','849ac94d8ee34211207f411314ecfc7cf6a6264df2be38b398027d65994a50eb','Enger Liegestütz – Zusatzvariante','Close-grip push-up – alternate version','',''),
  ('macro style weighted one hand pull up','e6b0429db82f1e8bc9c5d4cb542a90e92e25cbd1b4b2f437a484cc69f7aa2b17','Einarmiger Klimmzug mit Zusatzgewicht – Zusatzvariante','Weighted one-arm pull-up – alternate version','',''),
  ('micro style barbell speed squat','9a393108479499b252d594b897c1b57356f8296f5a98f63333b45cca76a2093d','Schnelle Kniebeuge mit Langhantel – Zusatzvariante','Barbell speed squat – alternate version','',''),
  ('narrow style band jack knife sit-up','fc834dc1d810847c10aba3482773f95ef6d32bbc615d4272a909924cb040b47b','Enges Klappmesser mit Band','Narrow band jackknife sit-up','',''),
  ('precision style lever bent-over row with v-bar','742c7a494c42cf4b2c1b68b00e6b9e6a55dcf25c682feb62a7f9f12138f7c622','Vorgebeugtes Rudern am Gerät mit V-Griff','Bent-over machine row with V-handle','',''),
  ('push-up (wall) with static','136c6efea23783dede62771747bef415335dec683ecc777aa08213d7a0275c9e','Wandliegestütz mit Haltephase','Wall push-up with pause','',''),
  ('sharp style dumbbell sumo pull through','67b9e7bf76581ba05368ea33b6b4224c76ce83536d2b5305b495d9121e565dd7','Sumo-Hüftstreckung mit Kurzhantel','Dumbbell sumo pull-through','',''),
  ('stability style band kneeling one arm pulldown','5c8810b7f591cc6169980cacbaa491aa3c3d531a9fe0915f6ee6bb0b93a06dad','Einarmiger Bandzug im Kniestand mit stabilem Rumpf','Single-arm kneeling band pulldown with steady torso','',''),
  ('supine style band alternating v-up','22f91b936358c627abbb1af426232e38a3b09b3577701189496091cc170c4e15','Wechselseitiges Klappmesser mit Band in Rückenlage','Supine alternating band V-up','',''),
  ('suspended abdominal fallout','5eddd2de5ad52f83345a3f0d240811530866672783250ec8532f66580a4b62de','Vorlehnen im Schlingentrainer mit Rumpfspannung','Suspension trainer abdominal rollout','',''),
  ('suspended abdominal fallout - inclined variation','1463f0a6d842ac1a9a789a2d3021cca15f8624a346c7c6cd3298edfe2721f81d','Vorlehnen im Schlingentrainer – geneigte Variante','Inclined suspension trainer rollout','',''),
  ('targeted style smith close-grip bench press','f0c3a4fba8024c229cfa6e33c94d75a9445678be04a0e57bd1c8e1640660afbf','Enges Bankdrücken an der Multipresse','Close-grip Smith machine bench press','',''),
  ('triple style sled one leg calf press on leg press','271f1a968a7ed1061e06f038806c1bbf63372a7cba2736fc211b9fbf56101abf','Einbeiniges Wadenheben an der Beinpresse','Single-leg calf raise on the leg press','',''),
  ('wall style dumbbell one arm french press on exercise ball','6b4abe68ea47933e9321539674bf828764a7645706820b41719136f46cff6cc7','Einarmiges Trizepsstrecken mit Kurzhantel auf dem Gymnastikball','Single-arm dumbbell triceps extension on a stability ball','',''),
  ('dumbbell incline raise','5cc8bf84489f613e8ce7d0bed3393301d9d45e8e04ba004b779d3337f016e651','Kurzhanteldrücken über Kopf auf der Schrägbank','Incline seated dumbbell overhead press','shoulders,triceps,upper-back,core','push,brace'),
  ('elevator','def55dc0c4b21d25541917f69f029cc626be6f0d191b838fc0625f55440dd1ce','Kontrollierte Vorneigung aus der Hüfte','Controlled standing hip hinge','hamstrings,glutes,lower-back,core','hinge'),
  ('hug keens to chest','10b602df8fdd5b9209ccfeeee09c467a92383c8d794513a8a6b2c4f69c0c6286','Knie umfassen in der Hocke','Squat with a knee hug','quadriceps,glutes,hips','squat'),
  ('snatch pull','b9e8eeef281c046d28e8f0de09acc09ce1ba6991d2fb164245e65b7fe9403750','Langhantelreißen mit Abfangen in der Hocke','Barbell snatch with squat catch','quadriceps,glutes,hamstrings,upper-back,shoulders,core,forearms-grip','hinge,pull,squat,brace'),
  ('cocoons with mega','160e222b7bf19f04cc7591186afb03703d6ce7cd13763796a6c04d44cb2dc9d7','Aufrollen bis zur halben Sitzposition – Importvariante','Partial sit-up to 45 degrees – imported variation','',''),
  ('cable front shoulder raise','d65daac463662b674b02dfa3476003e93a7e6acdd0d002d1887c18534ff010d2','Frontheben am Kabelzug mit Obergriff','Overhand cable front raise','shoulders,upper-back,core','brace'),
  ('kettlebell turkish get up (squat style)','2226b263d629c8a4389a925e178afa6d15f195c123ee800858d8b81b0a2df668','Turkish Get-up mit Kettlebell über die Hocke','Kettlebell Turkish get-up through a squat','',''),
  ('band standing rear delt row','16cfb3a6d2a088f1ca7a964677ce8dd5a45ba8a2a75844cb5e796e52f41147bf','Rudern im Stand mit Band für die hintere Schulter','Standing rear deltoid row with band','',''),
  ('barbell rear delt row','6a7a0ece10d70748c0d99bdc95378f8f16514a05f3cdf3f46b9d2105c4001472','Langhantelrudern für die hintere Schulter','Barbell rear deltoid row','',''),
  ('barbell upright row v. 3','f24ade1548d4345a0a7f78e1a4195e8ad77c336ea9c8fe9a17ff0548ed85441e','Aufrechtes Rudern mit Langhantel – Variante 3','Upright barbell row – variation 3','',''),
  ('bodyweight squatting row','1c6457fc6c32f718d2b1715b78e93e6a8db1fa74d907564d5700e2e996914721','Rudern in der Hocke mit dem eigenen Körpergewicht','Bodyweight squat row','',''),
  ('cable one arm bent over row','23e655109bc684133fe0012831042d33f09410c809a7de891ee277fecdf996be','Einarmiges Rudern am Kabelzug in Vorneigung','Single-arm bent-over cable row','',''),
  ('cable reverse-grip straight back seated high row','6514bb11ba91550d6a5c05e44813f0016c1659cc014321d2152d702612fbaa53','Hohes Rudern im Sitz am Kabelzug im Untergriff','Seated high cable row with underhand grip','',''),
  ('cable upright row','dab61acea30f0dd99e1d15fe58f1acd611d782a3283bdb245822c14189e9da5c','Aufrechtes Rudern am Kabelzug','Upright cable row','',''),
  ('dumbbell bent over row','c6fe33768646be40c9fd8c9caf7cb461855506d8accfb97c0097a051847c86d7','Vorgebeugtes Rudern mit Kurzhanteln','Bent-over dumbbell row','',''),
  ('dumbbell rear delt row_shoulder','8cd1c8627d19530326f2df2db80560c47250411d7caf2be344eb6d500af8b333','Kurzhantelrudern für die hintere Schulter','Dumbbell rear deltoid row','',''),
  ('inverted row v. 2','f59eb2ffcc40ca1edbb434cf700cdb8de84d61ac160543e6d0ee2cece746305d','Rudern im Schräghang – Variante 2','Inverted row – variation 2','',''),
  ('inverted row with straps','fa29bb83f02e814b4f447d32a67b9910c1678614d9519f3c242db67169b29e14','Rudern im Schräghang an Gurten','Suspension strap row','',''),
  ('kettlebell alternating renegade row','847bf022b861ec43b1f415d6b93385dc63dcc2163160837da4405cc432afe5b9','Wechselndes Rudern im Stütz mit Kettlebells','Alternating kettlebell renegade row','upper-back,lats,obliques,biceps,shoulders','brace,pull'),
  ('lever narrow grip seated row','7252b61d1d7dfe4062c630a9930e270d43739661eacd75c7f947ffac3a99cef5','Sitzendes Rudern am Gerät mit engem Griff','Seated narrow-grip machine row','',''),
  ('smith bent over row','ef3ed6453b8c6d485fbe1d046e0a2fbb759923dc9d4079520dedcd917434ca28','Vorgebeugtes Rudern an der Multipresse','Bent-over Smith machine row','',''),
  ('back lever','34b0d16a6a045d22b4a72638d454ef6137d0ca59e291aa9940165226788eb7f1','Waagerechter Hang rücklings','Back lever','lats,shoulders,core,forearms-grip','hang,brace'),
  ('balance board','ca508f78b5fe34913ff0b4ccf0b19d54c7fcc030c5ae6867189627a249ad128d','Balancieren auf dem Wackelbrett','Balance board drill','',''),
  ('band pull through','df478ef9b1bdba8369481ae1fe1db5d6ceda7f0ffc472bfcf7f57f8177d1bc1a','Hüftstreckung mit Band zwischen den Beinen','Band pull-through','glutes,hamstrings,lower-back,core','hinge'),
  ('band reverse fly','a79832a69f663a71f0ca8967a85d25fd147f3af22b64b65a14301b2ad0bab2ff','Rückwärtiges Armöffnen mit langem Zugband','Band reverse fly','shoulders,upper-back','pull'),
  ('band squat row','748981f2f00bf1a7d97f37502bf9d22d01caa9e1a2fd8b4e669ebd3bd0c6def3','Kniebeuge mit Rudern am Band','Resistance band squat and row','quadriceps,glutes,lats,biceps,upper-back,core','squat,pull'),
  ('band step-up','27972d078237f17fd63aa2d2f7390f6f33c4abd7c227ba563653eb25ba94178f','Aufsteigen mit Widerstandsband','Resistance band step-up','quadriceps,glutes,hamstrings,calves,core','walk,balance'),
  ('band v-up','829e95fe8d82a0591ae1da3a82a02bd9902d71b209880233b25dd69422e70b07','Klappmesser mit Widerstandsband','Band V-up','',''),
  ('bottoms-up','5ab30ee3d7fed1f7e6235be98e14ba7e5d8090b03058dd5057fe73e7b3b435ab','Becken anheben mit angezogenen Knien in Rückenlage','Bent-knee hip lift on the back','',''),
  ('curl-up','82e3e43884b8b2a11225a5e9ca862167cf6ae2724e7979591941f173ebc29679','Aufrollen aus der Rückenlage','Curl-up','',''),
  ('dumbbell clean','650bd65f154082b35f94d6088a0dacadfcc908b0008fb869b21080cc37287ee4','Umsetzen mit Kurzhanteln','Dumbbell clean','glutes,hamstrings,quadriceps,upper-back,forearms-grip','hinge,pull,catch'),
  ('dumbbell decline shrug','ce191d36f0f1308070955ed6cd74d478c57578263165caa855083f13cbac8629','Schulterheben auf der Negativbank mit Kurzhanteln','Dumbbell decline shrug','',''),
  ('dumbbell kickback','507b86dfef0032ea20d4d698d1e7f18c8289996d113ff01bd282fc8b785118b2','Trizepsstrecken nach hinten mit Kurzhantel','Dumbbell triceps kickback','',''),
  ('dumbbell reverse fly','17ce7cfa301931c253358f363cd684e1ff2eab922572583a374da202ed388f46','Rückwärtiges Armöffnen mit Kurzhanteln','Dumbbell reverse fly','shoulders,upper-back','pull'),
  ('dumbbell scott press','86859761b0284f0ff68d8387bb33ee160b3e367e7913f0e669d5d00792e3744a','Scott-Drücken mit Kurzhanteln','Dumbbell Scott press','',''),
  ('dumbbell w-press','b57d0f4224455e2234d8ea5ed15528d148955edd6dc31cd08d793448260418bf','W-Drücken mit Kurzhanteln','Dumbbell W-press','',''),
  ('finger curls','29acd204c8c92fb103dca6ac40a0fed8969546839d8aa5667dce67751d4b7aae','Fingerbeugen mit der Langhantel im Sitz','Seated barbell finger curls','forearms-grip','pull'),
  ('flutter kicks','4a24cf8053e50f4fa7e466de21f61989153bdd9d9b2b1600898e3394c60fb13d','Wechselseitige Beinschläge in Rückenlage','Supine flutter kicks','hip-flexors,abs,core','brace'),
  ('full planche','7784b9db05ea6f1d997617c63df26bd5edeb79c46678e3c777e83d218675ec3f','Freie Stützwaage mit geschlossenen Beinen','Full planche','',''),
  ('gironda sternum chin','729a3903dd3376538fbcc5c0198c606e8a727503920155099285e64a17637292','Klimmzug zum Brustbein nach Gironda','Gironda sternum chin-up','',''),
  ('hyperextension','ba290bbfa90d6b67b7b6f7ee51314ce0264d2e114a3e19fb09f73383d2e3f09e','Rückenstrecken am Gerät','Back extension','',''),
  ('jack burpee','e7857dec0ee0be588c132749136debd42d200a3f158c09e9e70d0ef37bdb7a58','Burpee mit Grätschbewegung','Jack burpee','',''),
  ('jackknife sit-up','a4f6cd6a3ae24bd9a66010365d29375c956a500166e967c8fde0f8e3c7003012','Klappmesser aus der Rückenlage','Jackknife sit-up','',''),
  ('kettlebell double jerk','2d5b60491499c0cff85dfc7facea01252aae31a19f3ae2135fe6e5f89cc81e45','Ausstoßen mit zwei Kettlebells','Double kettlebell jerk','shoulders,triceps,quadriceps,glutes,core','squat,push'),
  ('kettlebell double push press','1e330a51187cf03a07e9b8e28ff62974a1e76aaa20912cfa1fc93a40bbe8703f','Schwungdrücken mit zwei Kettlebells','Double kettlebell push press','shoulders,triceps,quadriceps,glutes,core','squat,push'),
  ('kettlebell hang clean','3acb8b198f5dfe46ae7524c0d4835bdfe275bbbc6a782aa5a5448916967a2b83','Umsetzen aus dem Hang mit Kettlebell','Kettlebell hang clean','glutes,hamstrings,quadriceps,forearms-grip,upper-back','hinge,pull'),
  ('kettlebell pistol squat','0087c1488f2de4159c5c25a049d74833545cfe7750c8bde586fe54247c20555e','Einbeinige Kniebeuge mit Kettlebell','Kettlebell pistol squat','quadriceps,glutes,calves,core','squat,balance'),
  ('kettlebell sumo high pull','d04fc42be837dc433455a1899bd528f87c9c4a9f910a21eac10b9edf257c7a60','Hoher Zug im Sumostand mit Kettlebell','Kettlebell sumo high pull','glutes,quadriceps,hamstrings,upper-back,shoulders','hinge,pull'),
  ('kettlebell windmill','f8e318ff8a7c03f1fce5712fe8f37f3fed97e846c9097941fa3b2802277e1dd9','Windmühle mit Kettlebell','Kettlebell windmill','obliques,shoulders,hamstrings,glutes,core','hinge,rotate,brace'),
  ('kick out sit','2f3548026e866a30758d92de37fd12523e525935446b206ead69fffd8716b1c2','Beinstrecken im Sitz auf der Bank','Seated bench kick-out','',''),
  ('kipping muscle up','c99e13f91374f353c71195ae47b1705c65c2a9d5eb28da4846d2cac4306fd547','Zug in den Stütz mit Schwung','Kipping muscle-up','lats,shoulders,triceps,forearms-grip,core','swing,pull,push'),
  ('landmine 180','48068aa377b4a8c116ab03028b4f857dc1160b8efeab247a71b2c21c4f1390b8','Seitlicher Langhantelschwenk an der Bodenverankerung','Landmine 180','',''),
  ('lever reverse grip preacher curl','1d603e058bc4255d66e873593946d7de697ac421c21490779bef62ec7fb54255','Bizepscurl am Gerät mit Armauflage im Obergriff','Reverse-grip machine preacher curl','',''),
  ('lever t-bar reverse grip row','cc37f1e70a05da156ea8ac9af1a872502c63e9eedbb23f130149e5bb5dddca0e','Rudern an der T-Stange im Untergriff','Underhand T-bar row','',''),
  ('muscle up','bfa4afa9e51f58a3eec5361a51e4ed24efc07d0554f195eaee78e5f12b44c022','Zug in den Stütz an der Stange','Bar muscle-up','lats,shoulders,triceps,forearms-grip,core','pull,push'),
  ('negative crunch','d493c199484ab6b5cbbd39ec6f111c73922d37e9dca65481ad81fa07b70e1493','Crunch mit langsamem Absenken','Negative crunch','',''),
  ('power clean','e6035e124febb466ed473cde07ef3c46eb32acd9967b0a8522a376e4dac90c2d','Standumsetzen mit Langhantel','Power clean','glutes,hamstrings,quadriceps,upper-back,forearms-grip','hinge,pull,catch'),
  ('push-up plus','db2737f0d73591bef790018cc7ffcab81a0f292a50f8cb9dcbe44845270ef342','Liegestütz mit zusätzlichem Schulterblattschub','Push-up plus','',''),
  ('sit-up v. 2','f671406d22810723b6fe4ae559968ad83076fa3aaca5b2a23025c6cb7706892b','Aufsetzen aus der Rückenlage – Variante 2','Sit-up – variation 2','',''),
  ('sled hack squat','6924fbe3b165130e763f3134e5dd4c54b2300210009389362204d134b0645eac','Hackenschmidt-Kniebeuge am Schlitten','Sled hack squat','',''),
  ('smith deadlift','3ca8957f30c35e0e29f8e2aa1a208efe2301a249182aa8950d05c9fcde62f425','Kreuzheben an der Multipresse','Smith machine deadlift','',''),
  ('smith hack squat','acf887551a063cf552ba21a25a336d98c4a71b9c7aae6c9b974239ad9e45b3c5','Hackenschmidt-Kniebeuge an der Multipresse','Smith machine hack squat','',''),
  ('smith hip raise','08cf237c7ee5d58a376bf4525e0681fceceeb2942c80bce089d5f739eede8524','Hüftheben an der Multipresse','Smith machine hip raise','glutes,hamstrings,core','hinge'),
  ('smith low bar squat','72bb5e6928d29cf13d56fc9e9c5bcc6afbe17eb509fb461a2c4598c19ec1a47f','Kniebeuge an der Multipresse mit tiefer Stangenablage','Low-bar Smith machine squat','',''),
  ('smith reverse grip bent over row','07bdc12b670cbf345f7f2f6b92c2379bc8e0605e1d12db93975c38ce215b70cd','Vorgebeugtes Rudern an der Multipresse im Untergriff','Underhand bent-over Smith machine row','',''),
  ('smith shrug','e935bbd3f73b063f0752d599850edad5ff1fb8a2a569e34ac3b551d098a1093c','Schulterheben an der Multipresse','Smith machine shrug','',''),
  ('smith toe raise','0d71579b12af2c24347ca799f3623a5cc9a84c4a0c701f21263a3aa179a6b523','Fersenheben an der Multipresse auf einer Erhöhung','Smith machine heel raise on a platform','calves,ankles-feet','balance'),
  ('stalder press','13f15b26cce8717d2f67e6927df77a9b84e158a96dca03eecd939992053ccb93','Stalder-Drücken in den Handstand','Stalder press to handstand','',''),
  ('straddle maltese','193940d86f1bca00a87ef56d1056ee79a6360755a4d59b9ee0bf1c04d80d5b5d','Breite Stützwaage mit gegrätschten Beinen','Straddle Maltese','',''),
  ('straddle planche','6637de2b35029edf5d9e8ce3416818e3d84833383741f3dc697d369830fe7fed','Stützwaage mit gegrätschten Beinen','Straddle planche','',''),
  ('trap bar deadlift','68a2e9cffd7fe1df8317bdbe9f1adf7d6ca0bf26689e076370a205971459a50c','Kreuzheben mit der Sechskantstange','Trap bar deadlift','quadriceps,glutes,hamstrings,forearms-grip,lower-back','hinge'),
  ('tuck crunch','771aa934a9c38d170aec96ba8bfd895e812ef0e067b46a9d59c3fdb15b453f8f','Crunch mit angezogenen Knien','Tuck crunch','',''),
  ('weighted muscle up','d75a885aee9aca918b89043fc80e27a070b1b8aa3ff8c07408ab0202bfdbd9c8','Zug in den Stütz mit Zusatzgewicht','Weighted muscle-up','lats,shoulders,triceps,forearms-grip,core','pull,push'),
  ('weighted russian twist','026047d0194cb93f21392906094d6a73ff679fd2cc25e4f8d32552b7639e2be4','Rumpfdrehung im Sitz mit Zusatzgewicht','Weighted Russian twist','',''),
  ('body-up','9bb31d6194f32716fd7a3164cfc94dc84685dc8e3461b2e2043fd7d054fc75c1','Bankdip mit Fersen am Boden','Bench dip with heels on the ground','triceps,chest,shoulders','push'),
  ('korean dips','7731f2fee7b62c7edfd611bcc1f8d6739ee60cd6fef48e9f176e64e3d9b60631','Barrenstütz mit Armbeugen – Importvariante','Parallel-bar dips – imported variation','triceps,chest,shoulders','push'),
  ('otis up','6e11cb19d8869125afb5918e0b4ff95226d4f9e13dbc7e442c00a2b9cea29ba3','Halber Sit-up mit gebeugten Knien – Importvariante','Bent-knee partial sit-up – imported variation','abs,hip-flexors,core','brace'),
  ('rocky pull-up pulldown','35dbc9c181bf8175f6556cd69a53a40a001b8160a54e0c3263372f2fb4f1d137','Klimmzug im Obergriff mit Brust zur Stange','Overhand chest-led pull-up','lats,upper-back,forearms-grip,biceps','hang,pull'),
  ('london bridge','3c799fe1b5fa1ac45e5acb2fa182f7f08b661965df4190810015e4014081e1f6','Seilzug mit hoher Verankerung – Aufbau prüfen','High-anchor rope pull – check setup','',''),
  ('scapula dips','847ac18004860d67304b8095232d19e9b062f03aa9516ad0a7e25b57d93fe22d','Schulterblattbewegung – Stützposition prüfen','Scapular movement – check support position','',''),
  ('cable front raise','933f815c076ea1deb1968aaff755756b0508ae437debac1c8a702b08dc996888','','','shoulders,upper-back,core','brace'),
  ('dumbbell side plank with rear fly','fb010fb74d3400da2dd917656a8238ab46f46500a6450ebfbe6a92c6303cb2df','','','obliques,core,shoulders,upper-back','brace,pull'),
  ('dumbbell decline twist fly','b5cef16152f8df7842166ddc58769f97dca783eef95ae738b835ac1c22c74c15','','','chest,shoulders,biceps','push,rotate'),
  ('dumbbell twisting bench press','733465b440d2b8c0262afd64d2348f7cf8002eb749dfb0dc0d73b83f6040a209','','','chest,triceps,shoulders','push,rotate'),
  ('band one arm twisting chest press','69399657921e533acaca2f2bb1237e65790a5db8c6eb6dda99a7227e36202804','','','chest,shoulders,triceps,obliques','rotate,push'),
  ('band one arm twisting seated row','670d33678f760d2777795b24edacd5d08fd25e5c3163c001a34a13af81449152','','','upper-back,lats,biceps,obliques','rotate,pull'),
  ('band twisting overhead press','05658a3e95f6293b5066657d6eb987106a8a5cc5e69d844930fb6a53e7422f9b','','','shoulders,triceps,upper-back,obliques','rotate,push'),
  ('cable standing twist row (v-bar)','4822d643f61b6e6995a5b2cad9bd1bef759fb1c4811d4425753daa04d34efc31','','','upper-back,lats,biceps,obliques','rotate,pull'),
  ('cable twisting pull','7e4ad37dba855310f12d7d5655937ec42ace55451ec3bfe2cd656ce5a0c671d8','','','lats,biceps,shoulders,obliques','rotate,pull'),
  ('hip raise (bent knee)','9d50619f0329336ada6f36aae4e986f0d3d58d56eeb38a800a47449910b0b03d','','','glutes,hamstrings,core','hinge,brace'),
  ('hanging straight twisting leg hip raise','51152f706fa1846c3dd74f2491c478ab5c5f499cf9b8b070c1112ef0ee5feb18','','','abs,hip-flexors,obliques,forearms-grip','hang,brace,rotate'),
  ('lever assisted chin-up with twisted','9611279f27cbd652de28db933d91dfee056258071a9c42c92b52856550233427','','','lats,biceps,forearms-grip,obliques','pull,rotate'),
  ('kettlebell advanced windmill','d9739257c9472c27e417253b2a3dae1eb44db5b2cd06205b98f827a9c8f64153','','','obliques,shoulders,hamstrings,glutes,core','hinge,rotate,brace'),
  ('kettlebell double windmill','d1780add9105a16dda491ce81ab4d6cb2e40c62c1f9ad18755b3cb282931996c','','','obliques,shoulders,hamstrings,glutes,core','hinge,rotate,brace'),
  ('dumbbell straight leg deadlift','e41bd98f9a5317c5c054d629a70671b361678716ae7947fa08915fb3e6fdd6b4','','','hamstrings,glutes,lower-back,forearms-grip','hinge'),
  ('dumbbell romanian deadlift','85e09735f36ed8181bde3f4da91ace1af7a9feafa03de01f65d62d323dd2e163','','','hamstrings,glutes,lower-back,forearms-grip','hinge'),
  ('advanced dumbbell stiff leg deadlift','849412e3117a1c44d6604725583e3ba2109ec5d33c06501975b84a2820d3b4da','','','hamstrings,glutes,lower-back,forearms-grip','hinge'),
  ('dumbbell goblet squat','7905f28d6ed683372250f57f9d3532c3f4bfdfdd37e177b6b376aa6be469ac6b','','','quadriceps,glutes,core,hamstrings','squat'),
  ('weighted squat','dbe35d71b2500d0e21490bbaaeb6826725f8e4a18ec1aacdb91e0b7755082066','','','quadriceps,glutes,hamstrings,core','squat'),
  ('dumbbell single leg squat','97a25b296ef08c06fdf718b2a826b64906c8f35d2da364b5c9647a849bb0de84','','','quadriceps,glutes,hamstrings,calves,core','squat,balance'),
  ('dumbbell step-up','181ab47dc68a8ce09d0dc133a9f73e03dc2a88d68d15c1f3031a195b58c883f7','','','quadriceps,glutes,hamstrings,calves,core','walk,balance'),
  ('assisted hanging knee raise with throw down','ac1548aee6ed54aaa20e271b16fdc1fe4ac0a9b30a3e4dfa731c52146176c013','','','abs,hip-flexors,forearms-grip,shoulders','hang,brace'),
  ('bent knee lying twist (male)','e55e188d90026b471a8942601744dc674f142eccc299068c583ea4414a922e78','','','obliques,hips,glutes,lower-back','rotate'),
  ('standing calves','7109ebb94e2a9023b38f5be2fa745840fd58ed1fcc0622c9ee997ed40a8cadb4','','','calves,ankles-feet','balance'),
  ('bodyweight standing calf raise','84ff6948aad6623a3ff78d37a8cc54d53c835e826b9ca800603802fd906b1bb6','','','calves,ankles-feet','balance'),
  ('side plank hip adduction','9e77b0af9378f6e18286946e52fbf924e9f8481bd8564ee840b4b7bfbcfe96cf','','','adductors,obliques,core,shoulders','brace'),
  ('calf push stretch with hands against wall','de045a38b34128f1296192d1625263d5df0755d82ec24fe8c9265a1b97c1f168','','','calves,ankles-feet','stretch'),
  ('dumbbell single leg deadlift','4712a327bf189cc15c90b8113cd2e90d394fcc5d476036439a0584866f29631b','','','hamstrings,glutes,lower-back,ankles-feet,forearms-grip','hinge,balance')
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
INSERT INTO schema_migrations(version,name) VALUES (107,'review_import_terms');
COMMIT;
