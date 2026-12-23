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
SELECT 'external-captains-chair','Beinhebeständer mit Rücken- und Unterarmpolstern','Padded captain’s chair',0
WHERE NOT EXISTS (SELECT 1 FROM equipment WHERE seed_key='external-captains-chair')
  AND EXISTS (SELECT 1 FROM raw_imports WHERE canonical_name='captains chair straight leg raise');

-- Match only known, unedited imports. A prior machine equipment conversion
-- is not approval of the new movement or its illustrations.
CREATE TEMP TABLE selected_imports AS
SELECT e.id,x.*
FROM raw_imports e JOIN (VALUES
  ('archer pull up','d2433565e8826a8e3e6c1afcd9755e5cc6d4db2a076d2f2c79de92b5d1a289e9','3293','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('arm slingers hanging bent knee legs','60fa8bcd237f2714a63792ace160c8507a8386032a6c948f5831ac919d94d467','2355','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('arm slingers hanging straight legs','0877a320adb114854e6adf3b374689b7397fb80816a2e59d3a7ebfb6ea0efbc8','2333','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('athletic style battling ropes','ec812f0aa9d85004de1e2b6158e8873242219015fd93d0e2906024ec38c93197','hVzPY5j','rope','rope','catalog','rope','low'),
  ('back lever','1c06dd5b83d5694db617b92bdf5f1e9d4b9b81689e922befb599c4fd77cd3e04','3297','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('band assisted pull-up','783b64f3e834381b02370641c198715ed8764a668c8bc94663f1c3b586740cb6','0970','resistance-band','resistance-band','approved','resistance-band','low'),
  ('battling ropes','ef986647c03d49b7f1238e2722699636c8465a483b8bd70aa62c6e0bf43c80d4','0128','rope','rope','catalog','rope','low'),
  ('bench pull-ups','b5f011f7f1263258615ea7de1d98db9db4ec40c8ec820bd560151acb629e9aed','3019','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('biceps leg concentration curl','a2ec4ec93f901d60436542956dcdd8adcf59036391b3bfd29a4279653dd3cc0f','1770','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('biceps narrow pull-ups','aa82e9a0af0f8a6ad32663bfe2c15001956f331cb3bf47ff8faa552d1c566cae','0139','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('biceps pull-up','028fa7ed0578a4d1ca4d1445255e0d4644c0c469b17c241b34fba488798092c1','0140','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('body-up','8c4780b70bd57e80148d16f650d15ac9598d84530f4013f28e4a61faa66dc696','0137','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('bodyweight drop jump squat','f320352bc6a4729603252c4aaefd3b49dccf828571af5efb9fe2ed3035886f6e','3543','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('bottoms-up','97a1930898736be22acca1d90179d8623c3e96202d2f7baf79aa79b1a801d7eb','0138','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('box jump down with one leg stabilization','dc1e3bf97f8ac5b25f8b14a6ef0465b0260aeeaa72565b35f82aa406b778580a','1374','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('butt-ups','dfe3d07dc5fc2dcf365e10b02ecaefab053265a42d2d416b7c4a84d4a7b1ecde','0870','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('captains chair straight leg raise','1c8edd54fb7ec93031acbdf24538a9fcdedf541498d9761efcfbddc162d646ac','2963','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('chin-up diagonal','49b9984c26a67f6f44cc38b4c4b397ee504faa838b5735f100fdaa5a79de2e39','dVeWXf2','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('chin-ups (narrow parallel grip)','e1216f741c357594e9db8de32536f1b77a66c7af3630f1b3122809fadbe1f9c2','0253','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('clap push up','862a6090f0a3ba5b31a5302c8f0a00837a19048bd22ee8bf39c0fe680774fff0','1273','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('close grip chin-up','b4249a5f0ea3033d2a40a9151d0071e384641f643a0cd63dd661f59299584609','1327','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('drop push up','5ec14bb56b752ca6abad6e56a112d8af83b7831ca622d2db822e63e5c67e3f29','1275','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('extended style inverted row','839b377be4892c22500172bd0b45b8d10bcc7e15c38da539c92039c8487d1337','1YUWDNZ','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('flag','4adead73d98f30087349efc8abde73f916cdbf6e4f3243afcbce2bbde2993668','3303','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('frog planche','d291c729fa09707195f52046302039cf34c166eb690bb3e5122c211b9a1a5b08','3301','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('front lever','65d9098b4eb3f33e762fe43bbb80a067798b109bb1ee425977554e454167fa4c','3296','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('front lever reps','6527bedf47c746e0ae7030ef9bab8cec855391a0a8e25b860f6303b54570e43e','3295','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('full maltese','cec35faf802cdef91e7b44950c0e4b5475c4f55d9934967911dc22e3beefda34','3315','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('full planche','eb29361fb384a5d5fa17aae9e0b51801cf5e5890a29c3fb9781eb29278bc1256','3299','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('gironda sternum chin','42f57b0b798065ff46cd80ba15b6e7ebca094a569da8f756bec252f76f441208','0466','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('gorilla chin','9dab16020a635b65df11ce3b29c7561f89aa9a1300cf217a3860b99e1f19c3ea','0467','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('handstand','ef213fa630e19a275c0fc5b2fcec0a7c530bbbb9aca054b58f911962af76927c','3302','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('handstand push-up','9766d6ba27cace911e2333105cba4827f9df7b62d56a4862e4b8c4d2c254074b','0471','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('hanging leg hip raise','b1d33186630ddcec18e20cac156ba9ccaa9bcdc0365ee2fe270a115d356f8e62','1764','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('hanging leg raise','06f3474c29fb99e48da756b3c7726edfd1d5dc812a736032eb2321ab437285f6','0472','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('hanging oblique knee raise · Import','954d48444a0d66b56a5a14654c9edb8496e8a4d27619f1546467a1742cd2e98c','1761','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('hanging pike with intense','8af44fcf008abb1a5b148f3bc00334dad3cb1096ccbd7d54053cd844078f973f','gdPIyyO','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('hanging pike · Import','3c10afeaa31db675d3ebc836ba43eae1db411737833196a331886d3db295f602','0473','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('hanging straight twisting leg hip raise','51152f706fa1846c3dd74f2491c478ab5c5f499cf9b8b070c1112ef0ee5feb18','0474','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('incline push up depth jump','cafb976806cf11751f835e01eb931c917e13fb80d5892b9691d7d15e7f5ca018','0492','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('inverse leg curl (bench support)','17c48c75db40a217f8deef5b2aa1bafb3a7c9207c3d11ac38c08b51087750b68','0496','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('inverted row on bench','506ac1df727670a37f69cce87eddf716b9c33e2cbadb3ebbaaedfa79d0811568','2298','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('inverted row v. 2','4f3abe0b2f89d290eee196fbc889db782b8ff14b8a1a959dd9a0c288a46f9630','0497','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('inverted row with straps','695f756a458f65cd64123551b6674ae555d3ea43b1b1a0282d466fd3dbae887c','0498','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('isometric wipers','90d3055efd958687566bd58d13a01930004ec7fd0a51630145197a44327d1480','0500','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('kick out sit','281cc00171565510ebafc43c2097255d9e07667d8ca4b17fc145b9d3795ee5b8','0555','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('l-pull-up','421894bc57d8951bb42f9dcf413a2597ee40ea3db86cd4bb6882a2608a161d04','3418','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('lean planche','484928b6d4c115d3d99ae4e144d689df3ed55b329aff31ec0c0515e4f46d69b5','3300','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('london bridge','62494c5fa5adf97668d449e11b89fa634275d52c5e4ab068678675c1e9f210aa','0609','rope','rope','catalog','rope','low'),
  ('lower back curl','d0852820b954cc7e6eddf68430a52bb251964848d2d850a5b2173d1ac584b0d8','1352','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('lunge with jump','3a33af1a6841b71fe361de919514faa73ea93db40982c9ced73c414e59610fc0','3582','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('lying leg raise flat bench','b04baf15f0b04881a8ea7fe8d6b51f67befc929a31746d7bf05c09d2741f3d02','0620','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('mixed grip chin-up','238da7ea85541d5d9e6e7b50f03c7554dee9657e82b34de4018cb7f28144c289','0627','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('muscle-up (on vertical bar)','bf698350a1c3f41dccbeaa86109d05157b06b10884cdb6380e799374e0212ced','1401','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('one arm chin-up','c63f59b06a00032ba78df50a7abb34b556ae97646384de2270cd19328d978c40','0638','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('otis up','a7b1b8c4e8ea3e9cfeaebb4a064e23f08905a3b5c871dd215e562534d5e1c952','0641','external-weighted',NULL,'approved','sandbag','low'),
  ('plyo push up','01d247d1e72e4302e229e6bf563e02ec424fa956bfe015e6e771200f8e292c69','1306','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('pure chin-up','035916d5cc22b2b4dbb947457a3ba5429a42bc3d6d7d898c7742fa89d96149ac','IU4QNJ6','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('rear pull-up','d8f3690e4976668b73d0b8d99a5dcc4768b73abf040309a5f146d2c62422934b','0670','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('reclining big toe pose with rope','129f4e823574a2e1aa1510d76f1970890c843adc57ac765f0be7ce5c7b693d19','1582','rope','rope','catalog','rope','low'),
  ('reverse grip pull-up','a2c9246fcd9eaf36976f1307a8c6edadfeeee36f2905e5f5a8d66e91c264680c','0674','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('reverse hyper on flat bench','4dcb0ac1d4cebfc66df0d4dc2964d04412f63f897deb2f97aae8b75ebcad35d9','1423','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('rocky pull-up pulldown','bacf35e9a6ec9a0fd38ccbca455da67c3e772545f2bcdd9d0a0d61d4da08111f','0678','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('rope climb','c898a59281c76c8b8bcff18ca19e872bc206d4a65b2a0f3b6a261d38ecfba020','0680','rope','rope','catalog','rope','low'),
  ('self assisted inverse leg curl','3580cd4a9d9c6cff198c99b6dfc76aa2220e9e69a441da2288cac86bb2fb819e','0697','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('self assisted inverse leg curl (on floor)','2955e08fc85ebe1977dd0f6859ee2cb9bc62e8d5d598f491c033a7f0d2f81901','0696','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('shoulder grip pull-up','c5275364e7c27d69668be3f26918c151479d140cda1fb01bbeb6d2caa1a28d9a','1763','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('side-to-side chin with reverse','dd70eb8c03b174937bc7301869ce28047e6fdd3737aacef0bc9f5f6415fc328e','BeReYBf','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('single leg platform slide','a98530797ab53d3466aeb39fa22f845881078c387de74990447ef13f60e3a7e6','0730','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('single leg squat (pistol) male','d5bbfe60894adfd26552fdd8babc329842e648a56af9c1c10859e28bf6a0f8d9','1759','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('skin the cat','4294e6f7a5d0797503be81f92d90776f30cbe55ce8f5f4d1bcc41343ee5dc576','3304','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('slow leg pull in flat bench','8bf456c9ecf02242ea090c20680f6333a2a705da29ab9b1f0ee37699095a1781','0570','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('stalder press','b3058f6d32ab59b0aee88731fc99474a9b9182f1fdba32eb1a90ca9dc5d70cf5','3291','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('straddle maltese','c459b26b91bbbb4ff5b8c9c90d06e4d7a163c3ae67cb46c5529fd184a9dd7fec','3314','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('straddle planche','c5103b32d0614e0e64cfbdfb829070dd8f47a964c2927e293e7f350457622e93','3298','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('stretched full planche push-up','4ed0520746e110f0ae7b0282b106e342a7dfac549e0db9fe48f8a3da225d221f','3327','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('suspended abdominal fallout','9833d6baa255aa308e47cf0cb84b432e474ec2913baff0a6969481c0dd82848e','0805','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('suspended push-up','bb16648a6483bbfe290687bd617861ec8a2ad343b6e71048a708d43d3a1207f8','0806','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('suspended reverse crunch','0498f84dabb4cedc99e64f5ed2e637870106548ee9055dd983ccc2ee598d8cfb','0807','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('suspended row','86be33df9eca3f94074aca2eab0246b2a3ea3c90e666d7e5d3dd4c9f2cb95c39','0808','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('suspended split squat','24eb9dccd155299f196fd4b9879608f1b7f78ef0a441ca97a960617518ef8ade','0809','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('swing 360','06f0f4bc87456948df4f1c7366a601689a8e902139229a4418d493be2297e59e','3318','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('triceps press','d2193c35e39d29a80e678fb56d5c186fe8868200dd7751d50d2962f1e01c1eb3','0816','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('twisted leg raise','2f604bd09610ce8a28e5a2a6c815ca321ca46b82d33c3844679eb1d9458e7faa','2801','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('twisted side-to-side chin','d3bd5de9c547203385c03f9c582b73f329b172e8664932169463614e3fc12e49','0720','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('upward facing dog','c6a5352bba97596eb1af33fc67dd02bed76016c9439e870c780b46fbe58686d5','01qpYSe','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('v-sit on floor','f45f37d6c9cc93fa4586df132b1b6f582f56f31d075daa3d2c35a89de846445c','3420','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('vertical leg raise (on parallel bars)','74e61b2d82f4b730eae90059ede7ff6d2946b63e311a9206a56a64e7b4744b34','0826','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('weighted pull-up','e6dc1f3f63a5aa4e60b9100ad84100412a736f04439ff039f9826982f6e0896b','0841','external-weighted',NULL,'approved','sandbag','high')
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
  ('Battle Rope Waves','8c70d724da880203e996dcfe42206f586aba9d85a245a9653cf0bfb1d19e6058','battle-rope-waves',12,'rope'),
  ('Hanging Knee Raise','6afac191777279b0dc39d266f056463f7a268609a37b4598e7dba3dea1c6b8ef','hanging-knee-raise',12,'pullup-bar'),
  ('Hanging Oblique Knee Raise','915ad003f8ebd74f9d28aa7bfdbcea13e0bd6af05cd6172384d5f812f191dc34','hanging-oblique-knee-raise',14,'pullup-bar'),
  ('Hanging Pike','df26c7c85d31b0035332e4f3d302b17bb98b1a1b0b8ceb65fdf72ff23daa6cdc','hanging-pike',16,'pullup-bar'),
  ('Hanging Straight-Leg Raise','082a646ef0a196d85c8b3d6a3ccbd812aadb86b45afb862fd69f50f01c505ce1','hanging-straight-leg-raise',14,'pullup-bar'),
  ('Pull-up','57df5d02950c61149b5dcc7515d557cc644898807d74ebb98451099ba61301de','pullup',14,'external-body-weight,pullup-bar'),
  ('Ring Row','82457ece3cbd2dc97cb4aeaca3275face001179ea28d6c3bebe8f95966ae7297','ring-row',12,'rings'),
  ('bench dip (knees bent)','5327310fab5e0406a816e9c2e9d04fdefaa49c4c860be1edb051a88af7f83f15',NULL,18,'box'),
  ('groin crunch','361e97ec98c55b5da97eb5cae6e096c75cb52d661c16e4e8e3522c69e1fe362c',NULL,10,'mat'),
  ('prisoner half sit-up (male)','1b407ccf5b70ededcb3575e02a9b4c8d1f71f1e87915705811034043c4792963',NULL,14,'mat'),
  ('pull up (neutral grip)','ff064e11743f86737fa429457d8de072ae8c31f6151b8c7ae69013eaddfcdf85',NULL,14,'pullup-bar'),
  ('reverse crunch','ea8aa32d6e63c7b73cde039fc83ff082a54d5b6c0e7c1f60b97f14231253e337',NULL,12,''),
  ('seated leg raise','1ed6cf01c614f373efe97af72b846f415e2e68f7deb1f12efed817353ab53a2e',NULL,10,'box'),
  ('wide grip pull-up','90404297907a80bb3d47210dca4eb8b88d785978f8d66096302be94d8d8d03c1',NULL,16,'pullup-bar')
) w(original,digest,seed,age,gear) ON k.canonical_name=w.original AND k.min_age=w.age
   AND k.seed_key IS NOT DISTINCT FROM w.seed
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||coalesce(instructions,''),'' ORDER BY locale)) digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=k.id AND t.digest=w.digest
WHERE NOT k.archived AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=k.id::VARCHAR)
  AND NOT EXISTS (SELECT 1 FROM exercise_environment_reviews v WHERE v.exercise_id=k.id
    AND (v.reviewed_by IS NOT NULL OR v.review_status NOT IN ('catalog','pending')))
  AND coalesce((SELECT string_agg(coalesce(q.seed_key,'unknown'),',' ORDER BY q.seed_key)
     FROM exercise_equipment m JOIN equipment q ON m.equipment_id=q.id WHERE m.exercise_id=k.id),'')=w.gear
QUALIFY count(*) OVER (PARTITION BY k.canonical_name)=1;

CREATE TEMP TABLE consolidation AS
SELECT l.id AS winner,r.id AS loser,v.reason
FROM (VALUES
  ('Hanging Knee Raise','arm slingers hanging bent knee legs','Kniezug im freien Hang. Die Quelle beschreibt keine Armschlaufen und keine weitere Stützfläche.'),
  ('Hanging Straight-Leg Raise','arm slingers hanging straight legs','Gestrecktes Beinheben im Hang ohne weitere Hilfsmittel.'),
  ('Battle Rope Waves','athletic style battling ropes','Gleiche abwechselnde Seilwellen wie auf der Vereinskarte. Keine zweite Technik beschrieben.'),
  ('Battle Rope Waves','battling ropes','Abwechselnde Wellen aus stabilem Stand mit je einem Seilende pro Hand.'),
  ('Pull-up','biceps narrow pull-ups','Die Quelle beschreibt trotz des Namens schulterbreiten Untergriff und einen geraden Zug.'),
  ('bench dip (knees bent)','body-up','Gleicher Stütz an einer Kante mit langen Beinen und Bodenkontakt beider Fersen. Die kleinere Tiefe der Vereinskarte gilt.'),
  ('reverse crunch','bottoms-up','Beide Anleitungen rollen bei gebeugten Knien das Becken in Rückenlage auf.'),
  ('groin crunch','butt-ups','Beide Knie werden aus der Rückenlage zur Brust geführt, ohne das Becken anzuheben.'),
  ('Pull-up','chin-up diagonal','Die Schritte zeigen den schulterbreiten Untergriff und keine diagonale Zugbahn.'),
  ('pull up (neutral grip)','chin-ups (narrow parallel grip)','Parallele Griffe und enger beidarmiger Zug. Maßgeblich sind die zueinander zeigenden Handflächen der Vereinskarte.'),
  ('Pull-up','close grip chin-up','Der Text nennt schulterbreiten Untergriff. Keine engere Griffposition beschrieben.'),
  ('inverted row v. 2','extended style inverted row','Beide im Schräghang an hüfthoher Stange mit alternativem Schlingentrainer. Der Zusatz extended ändert keine Phase.'),
  ('wide grip pull-up','gorilla chin','Leicht breiter Obergriff und gerader Klimmzug. Der Quelltext enthält keinen zusätzlichen Kniezug.'),
  ('Hanging Knee Raise','hanging leg hip raise','Knie im Hang bis auf Hüfthöhe heben. Kein zusätzliches Aufrollen.'),
  ('Hanging Straight-Leg Raise','hanging leg raise','Gleiche Bewegung im Obergriff. Bewegungsumfang nach der bestehenden Progression wählen.'),
  ('Hanging Oblique Knee Raise','hanging oblique knee raise · Import','Seitlicher Zug beider gebeugten Knie im Hang.'),
  ('Hanging Pike','hanging pike with intense','Gleicher Pike im Hang. Der Zusatz intensiv beschreibt keine eigene Bewegung.'),
  ('Hanging Pike','hanging pike · Import','Beidbeiniges gestrecktes Anheben zur Stange im Hang.'),
  ('seated leg raise','kick out sit','Gleiche sitzende Kniestreckung mit Händen an der Sitzkante.'),
  ('wide grip pull-up','l-pull-up','Beide Anleitungen beschreiben den Klimmzug im etwas breiteren Obergriff, kein Halten der Beine in L-Position.'),
  ('prisoner half sit-up (male)','otis up','Gleicher halber Sit-up mit offenen Ellenbogen. Die Anleitung nennt keine Zusatzlast.'),
  ('Pull-up','pure chin-up','Schulterbreiter Untergriff, Brust führt, oben kurz halten. Kein Unterschied außer dem Zusatz pure.'),
  ('wide grip pull-up','rear pull-up','Gerader Zug vor dem Kopf im etwas breiteren Obergriff. Die Quellschritte enthalten keinen Nackenzug.'),
  ('Pull-up','reverse grip pull-up','Identischer Klimmzug im schulterbreiten Untergriff.'),
  ('gironda sternum chin','rocky pull-up pulldown','Zug im etwas breiteren Obergriff mit der Brust zur Stange und kurzem Halt oben.'),
  ('shoulder grip pull-up','biceps pull-up','Beidarmiger Klimmzug im schulterbreiten Obergriff mit Pause.'),
  ('wide grip pull-up','side-to-side chin with reverse','Beide Schritte beschreiben einen geraden Zug im etwas breiteren Obergriff ohne Seitenwechsel.'),
  ('Ring Row','suspended row','Schräghang an zwei Griffen mit zueinander gerichteten Handflächen, beide Füße am Boden.'),
  ('wide grip pull-up','twisted side-to-side chin','Gerader Zug im leicht breiteren Obergriff. Kein Verdrehen im Text beschrieben.')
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
  ('orbit','3318','swing 360','06f0f4bc87456948df4f1c7366a601689a8e902139229a4418d493be2297e59e',6,'warmup','skill','balance-agility','coordination,strength_endurance','rotate,mobility','shoulders,upper-back,core,obliques','alternating','multiplanar',1,'','low','low','low'),
  ('tapback','0730','single leg platform slide','a98530797ab53d3466aeb39fa22f845881078c387de74990447ef13f60e3a7e6',6,'warmup','skill','balance-agility','coordination,strength_endurance','balance,lunge','glutes,quadriceps,hamstrings,ankles-feet,core','alternating','sagittal',1,'wall','low','low','low'),
  ('heelcurl','0496','inverse leg curl (bench support)','17c48c75db40a217f8deef5b2aa1bafb3a7c9207c3d11ac38c08b51087750b68',6,'warmup','skill','balance-agility','coordination,strength_endurance','mobility','hamstrings,calves,glutes','alternating','sagittal',1,'mat','low','low','low'),
  ('stepin','3543','bodyweight drop jump squat','f320352bc6a4729603252c4aaefd3b49dccf828571af5efb9fe2ed3035886f6e',6,'warmup','skill','balance-agility','coordination,strength_endurance','squat,walk,balance','quadriceps,glutes,calves,core','alternating','frontal',1,'','low','low','low'),
  ('splitstep','3582','lunge with jump','3a33af1a6841b71fe361de919514faa73ea93db40982c9ced73c414e59610fc0',8,'warmup','skill','balance-agility','coordination,strength_endurance','lunge,balance','quadriceps,glutes,hamstrings,core','alternating','sagittal',1,'','low','low','low'),
  ('boxstick','1374','box jump down with one leg stabilization','dc1e3bf97f8ac5b25f8b14a6ef0465b0260aeeaa72565b35f82aa406b778580a',12,'main','skill','balance-agility','balance,coordination','balance,walk','quadriceps,glutes,calves,ankles-feet,core','alternating','sagittal',1,'box,wall','low','medium','high'),
  ('sitone','1759','single leg squat (pistol) male','d5bbfe60894adfd26552fdd8babc329842e648a56af9c1c10859e28bf6a0f8d9',14,'main','strength','strength','strength','squat,balance','quadriceps,glutes,hamstrings,core,ankles-feet','alternating','sagittal',1,'box,wall','low','medium','low'),
  ('prone','1352','lower back curl','d0852820b954cc7e6eddf68430a52bb251964848d2d850a5b2173d1ac584b0d8',10,'main','strength','core','strength_endurance,strength','brace','lower-back,upper-back,glutes,core','bilateral','sagittal',1,'mat','low','low','low'),
  ('lowdog','01qpYSe','upward facing dog','c6a5352bba97596eb1af33fc67dd02bed76016c9439e870c780b46fbe58686d5',10,'cooldown','mobility','mobility','mobility,recovery','mobility,stretch','lower-back,abs,chest,shoulders,triceps','bilateral','sagittal',1,'mat','low','low','low'),
  ('hamrope','1582','reclining big toe pose with rope','129f4e823574a2e1aa1510d76f1970890c843adc57ac765f0be7ce5c7b693d19',12,'cooldown','mobility','mobility','mobility,recovery','stretch','hamstrings,calves,hips','alternating','sagittal',1,'mat,rope','low','medium','low'),
  ('hipreach','1423','reverse hyper on flat bench','4dcb0ac1d4cebfc66df0d4dc2964d04412f63f897deb2f97aae8b75ebcad35d9',12,'main','strength','strength','strength','hinge,brace','glutes,hamstrings,lower-back,core','alternating','sagittal',1,'mat','low','medium','low'),
  ('heelwalk','0696','self assisted inverse leg curl (on floor)','2955e08fc85ebe1977dd0f6859ee2cb9bc62e8d5d598f491c033a7f0d2f81901',12,'main','strength','core','strength_endurance,strength','hinge,walk,brace','hamstrings,glutes,core,calves','alternating','sagittal',1,'mat','low','medium','low'),
  ('wiper','0500','isometric wipers','90d3055efd958687566bd58d13a01930004ec7fd0a51630145197a44327d1480',12,'main','strength','core','strength_endurance,strength','rotate,brace','obliques,abs,core,hips','alternating','transverse',1,'mat','low','medium','low'),
  ('legarc','2801','twisted leg raise','2f604bd09610ce8a28e5a2a6c815ca321ca46b82d33c3844679eb1d9458e7faa',14,'main','strength','core','strength_endurance,strength','rotate,brace','obliques,abs,hip-flexors,core','alternating','multiplanar',1,'mat','low','medium','low'),
  ('legpair','0620','lying leg raise flat bench','b04baf15f0b04881a8ea7fe8d6b51f67befc929a31746d7bf05c09d2741f3d02',16,'main','strength','core','strength_endurance,strength','brace','hip-flexors,abs,quadriceps,core','bilateral','sagittal',1,'mat','low','medium','low'),
  ('kneedraw','0697','self assisted inverse leg curl','3580cd4a9d9c6cff198c99b6dfc76aa2220e9e69a441da2288cac86bb2fb819e',12,'main','strength','core','strength_endurance,strength','brace','abs,hip-flexors,core','bilateral','sagittal',1,'mat','low','medium','low'),
  ('seattuck','0570','slow leg pull in flat bench','8bf456c9ecf02242ea090c20680f6333a2a705da29ab9b1f0ee37699095a1781',14,'main','strength','core','strength_endurance,strength','brace','hip-flexors,abs,core,quadriceps','bilateral','sagittal',1,'box','low','medium','low'),
  ('vhold','3420','v-sit on floor','f45f37d6c9cc93fa4586df132b1b6f582f56f31d075daa3d2c35a89de846445c',14,'main','strength','core','strength_endurance,strength','balance,brace','core,abs,hip-flexors,quadriceps','bilateral','sagittal',1,'mat','low','medium','low'),
  ('wallarm','0816','triceps press','d2193c35e39d29a80e678fb56d5c186fe8868200dd7751d50d2962f1e01c1eb3',10,'main','strength','strength','strength','push,brace','triceps,shoulders,chest,core','bilateral','sagittal',1,'wall','low','low','low'),
  ('thighcurl','1770','biceps leg concentration curl','a2ec4ec93f901d60436542956dcdd8adcf59036391b3bfd29a4279653dd3cc0f',14,'main','strength','strength','strength','pull','biceps,forearms-grip,upper-arms','unilateral','sagittal',1,'box,external-dumbbell','low','medium','low'),
  ('kneereset','1275','drop push up','5ec14bb56b752ca6abad6e56a112d8af83b7831ca622d2db822e63e5c67e3f29',14,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'mat','low','medium','low'),
  ('wallclap','1273','clap push up','862a6090f0a3ba5b31a5302c8f0a00837a19048bd22ee8bf39c0fe680774fff0',12,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'wall','low','medium','low'),
  ('boxpress','0492','incline push up depth jump','cafb976806cf11751f835e01eb931c917e13fb80d5892b9691d7d15e7f5ca018',16,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'box','low','high','high'),
  ('fastpress','1306','plyo push up','01d247d1e72e4302e229e6bf563e02ec424fa956bfe015e6e771200f8e292c69',18,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'','low','high','high'),
  ('ropehands','0680','rope climb','c898a59281c76c8b8bcff18ca19e872bc206d4a65b2a0f3b6a261d38ecfba020',10,'main','skill','ocr-skill','ocr_technique,coordination','pull,climb','forearms-grip,lats,upper-back,biceps,core','alternating','sagittal',1,'rope','low','medium','low'),
  ('roperow','0609','london bridge','62494c5fa5adf97668d449e11b89fa634275d52c5e4ab068678675c1e9f210aa',14,'main','strength','grip-rig','grip,strength_endurance','pull,brace','upper-back,lats,biceps,forearms-grip,core','bilateral','sagittal',1,'rope','low','medium','low'),
  ('heelrow','3019','bench pull-ups','b5f011f7f1263258615ea7de1d98db9db4ec40c8ec820bd560151acb629e9aed',14,'main','strength','grip-rig','grip,strength_endurance','pull,brace','upper-back,lats,biceps,forearms-grip,core','bilateral','sagittal',1,'pullup-bar,mat','low','medium','low'),
  ('standrow','0497','inverted row v. 2','4f3abe0b2f89d290eee196fbc889db782b8ff14b8a1a959dd9a0c288a46f9630',12,'main','strength','grip-rig','grip,strength_endurance','pull,brace','upper-back,lats,biceps,core,forearms-grip','bilateral','sagittal',1,'pullup-bar','low','medium','low'),
  ('raisedrow','2298','inverted row on bench','506ac1df727670a37f69cce87eddf716b9c33e2cbadb3ebbaaedfa79d0811568',18,'main','strength','grip-rig','grip,strength_endurance','pull,brace','upper-back,lats,biceps,forearms-grip,core','bilateral','sagittal',1,'pullup-bar,box,mat','low','high','low'),
  ('straprow','0498','inverted row with straps','695f756a458f65cd64123551b6674ae555d3ea43b1b1a0282d466fd3dbae887c',14,'main','strength','grip-rig','grip,strength_endurance','pull,brace','upper-back,lats,biceps,forearms-grip,core','bilateral','sagittal',1,'rings','low','medium','low'),
  ('ringreach','0805','suspended abdominal fallout','9833d6baa255aa308e47cf0cb84b432e474ec2913baff0a6969481c0dd82848e',18,'main','skill','ocr-skill','ocr_technique,coordination','brace,push','core,abs,shoulders,lats,forearms-grip','bilateral','sagittal',1,'rings','low','high','high'),
  ('ringpress','0806','suspended push-up','bb16648a6483bbfe290687bd617861ec8a2ad343b6e71048a708d43d3a1207f8',18,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core,forearms-grip','bilateral','sagittal',1,'rings','low','high','low'),
  ('ringsplit','0809','suspended split squat','24eb9dccd155299f196fd4b9879608f1b7f78ef0a441ca97a960617518ef8ade',14,'main','strength','strength','strength','lunge,balance','quadriceps,glutes,hamstrings,core,forearms-grip','alternating','sagittal',1,'rings','low','medium','low'),
  ('archer','3293','archer pull up','d2433565e8826a8e3e6c1afcd9755e5cc6d4db2a076d2f2c79de92b5d1a289e9',18,'main','strength','grip-rig','grip,strength_endurance','pull,brace','lats,upper-back,biceps,forearms-grip,core','alternating','frontal',1,'pullup-bar,mat','low','high','high'),
  ('bandpull','0970','band assisted pull-up','783b64f3e834381b02370641c198715ed8764a668c8bc94663f1c3b586740cb6',16,'main','skill','grip-rig','ocr_technique,grip','pull,hang','lats,biceps,upper-back,forearms-grip,core','bilateral','sagittal',1,'pullup-bar,resistance-band,mat','low','high','low'),
  ('wristpull','0638','one arm chin-up','c63f59b06a00032ba78df50a7abb34b556ae97646384de2270cd19328d978c40',18,'main','skill','grip-rig','ocr_technique,grip','pull,brace','biceps,lats,forearms-grip,upper-back,core','unilateral','sagittal',1,'pullup-bar,mat','low','high','high'),
  ('overpull','1763','shoulder grip pull-up','c5275364e7c27d69668be3f26918c151479d140cda1fb01bbeb6d2caa1a28d9a',16,'main','strength','grip-rig','grip,strength_endurance','hang,pull','lats,upper-back,biceps,forearms-grip,core','bilateral','sagittal',1,'pullup-bar,mat','low','medium','low'),
  ('supinepull','0627','mixed grip chin-up','238da7ea85541d5d9e6e7b50f03c7554dee9657e82b34de4018cb7f28144c289',18,'main','strength','grip-rig','grip,strength_endurance','hang,pull','lats,biceps,upper-back,forearms-grip,core','bilateral','sagittal',1,'pullup-bar,mat','low','high','low'),
  ('sternum','0466','gironda sternum chin','42f57b0b798065ff46cd80ba15b6e7ebca094a569da8f756bec252f76f441208',18,'main','strength','grip-rig','grip,strength_endurance','hang,pull','upper-back,lats,biceps,forearms-grip,core','bilateral','sagittal',1,'pullup-bar,mat','low','high','low'),
  ('pullpause','0841','weighted pull-up','e6dc1f3f63a5aa4e60b9100ad84100412a736f04439ff039f9826982f6e0896b',18,'main','skill','grip-rig','ocr_technique,grip','hang,pull','lats,biceps,forearms-grip,upper-back,core','bilateral','sagittal',1,'pullup-bar,mat','low','high','high'),
  ('vertical','1401','muscle-up (on vertical bar)','bf698350a1c3f41dccbeaa86109d05157b06b10884cdb6380e799374e0212ced',18,'main','skill','ocr-skill','ocr_technique,coordination','pull,brace','lats,upper-back,forearms-grip,biceps,core','alternating','sagittal',1,'rope,mat','low','high','high'),
  ('tucklever','3296','front lever','65d9098b4eb3f33e762fe43bbb80a067798b109bb1ee425977554e454167fa4c',18,'main','skill','grip-rig','ocr_technique,grip','hang,brace','lats,core,abs,shoulders,forearms-grip','bilateral','sagittal',1,'pullup-bar,mat','low','high','high'),
  ('legstop','3295','front lever reps','6527bedf47c746e0ae7030ef9bab8cec855391a0a8e25b860f6303b54570e43e',18,'main','skill','grip-rig','ocr_technique,grip','hang,brace','hip-flexors,abs,core,forearms-grip,lats','bilateral','sagittal',1,'pullup-bar,mat','low','high','high'),
  ('backprep','3297','back lever','1c06dd5b83d5694db617b92bdf5f1e9d4b9b81689e922befb599c4fd77cd3e04',18,'main','skill','ocr-skill','ocr_technique,coordination','pull,brace','shoulders,lats,upper-back,core,forearms-grip','bilateral','sagittal',1,'rings,mat','low','high','high'),
  ('rollprep','3304','skin the cat','4294e6f7a5d0797503be81f92d90776f30cbe55ce8f5f4d1bcc41343ee5dc576',18,'main','skill','grip-rig','ocr_technique,grip','hang,brace','abs,hip-flexors,lats,forearms-grip,core','bilateral','sagittal',1,'pullup-bar,mat','low','high','low'),
  ('hangarc','0474','hanging straight twisting leg hip raise','51152f706fa1846c3dd74f2491c478ab5c5f499cf9b8b070c1112ef0ee5feb18',18,'main','skill','grip-rig','ocr_technique,grip','hang,rotate,brace','obliques,core,hip-flexors,forearms-grip,lats','alternating','transverse',1,'pullup-bar,mat','low','high','low'),
  ('pelviclift','0807','suspended reverse crunch','0498f84dabb4cedc99e64f5ed2e637870106548ee9055dd983ccc2ee598d8cfb',16,'main','strength','grip-rig','grip,strength_endurance','hang,brace','abs,core,hip-flexors,forearms-grip,lats','bilateral','sagittal',1,'pullup-bar,mat','low','high','low'),
  ('supportleg','0826','vertical leg raise (on parallel bars)','74e61b2d82f4b730eae90059ede7ff6d2946b63e311a9206a56a64e7b4744b34',18,'main','strength','grip-rig','strength','push,brace','hip-flexors,abs,core,shoulders,triceps,forearms-grip','bilateral','sagittal',1,'parallel-bars,mat','low','high','low'),
  ('sidewall','3303','flag','4adead73d98f30087349efc8abde73f916cdbf6e4f3243afcbce2bbde2993668',16,'main','skill','ocr-skill','ocr_technique,coordination','brace,balance','obliques,core,shoulders,glutes','alternating','frontal',1,'wall','low','medium','low'),
  ('frogrock','3301','frog planche','d291c729fa09707195f52046302039cf34c166eb690bb3e5122c211b9a1a5b08',16,'main','skill','ocr-skill','ocr_technique,coordination','push,balance','shoulders,core,triceps,forearms-grip','bilateral','sagittal',1,'mat','low','high','high'),
  ('tlean','3315','full maltese','cec35faf802cdef91e7b44950c0e4b5475c4f55d9934967911dc22e3beefda34',16,'main','skill','ocr-skill','ocr_technique,coordination','hinge,balance','upper-back,shoulders,hamstrings,glutes,core','bilateral','sagittal',1,'','low','medium','high'),
  ('longlean','3299','full planche','eb29361fb384a5d5fa17aae9e0b51801cf5e5890a29c3fb9781eb29278bc1256',18,'main','skill','ocr-skill','ocr_technique,coordination','push,brace','shoulders,core,chest,triceps,forearms-grip','bilateral','sagittal',1,'mat','low','high','high'),
  ('wallpike','3302','handstand','ef213fa630e19a275c0fc5b2fcec0a7c530bbbb9aca054b58f911962af76927c',16,'main','skill','ocr-skill','ocr_technique,coordination','push,hinge','shoulders,core,triceps,upper-back','bilateral','sagittal',1,'wall','low','medium','high'),
  ('pikebend','0471','handstand push-up','9766d6ba27cace911e2333105cba4827f9df7b62d56a4862e4b8c4d2c254074b',18,'main','skill','ocr-skill','ocr_technique,coordination','push,brace','shoulders,triceps,core,chest','bilateral','sagittal',1,'mat','low','high','high'),
  ('kneelean','3300','lean planche','484928b6d4c115d3d99ae4e144d689df3ed55b329aff31ec0c0515e4f46d69b5',16,'main','skill','ocr-skill','ocr_technique,coordination','push,brace','shoulders,core,triceps,forearms-grip','bilateral','sagittal',1,'mat','low','high','high'),
  ('straddlesit','3291','stalder press','b3058f6d32ab59b0aee88731fc99474a9b9182f1fdba32eb1a90ca9dc5d70cf5',16,'main','skill','ocr-skill','ocr_technique,coordination','brace,balance','hip-flexors,core,quadriceps,shoulders','alternating','frontal',1,'mat','low','high','high'),
  ('widepress','3314','straddle maltese','c459b26b91bbbb4ff5b8c9c90d06e4d7a163c3ae67cb46c5529fd184a9dd7fec',18,'main','skill','ocr-skill','ocr_technique,coordination','push,brace','chest,shoulders,core,triceps,forearms-grip','bilateral','frontal',1,'rings,mat','low','high','high'),
  ('widelean','3298','straddle planche','c5103b32d0614e0e64cfbdfb829070dd8f47a964c2927e293e7f350457622e93',18,'main','skill','ocr-skill','ocr_technique,coordination','push,brace','shoulders,core,chest,triceps,hips','bilateral','sagittal',1,'mat','low','high','high'),
  ('leanbend','3327','stretched full planche push-up','4ed0520746e110f0ae7b0282b106e342a7dfac549e0db9fe48f8a3da225d221f',18,'main','skill','ocr-skill','ocr_technique,coordination','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'mat','low','high','high'),
  ('chairraise','2963','captains chair straight leg raise','1c8edd54fb7ec93031acbdf24538a9fcdedf541498d9761efcfbddc162d646ac',18,'main','strength','core','strength_endurance,strength','brace','hip-flexors,abs,quadriceps,core,shoulders','bilateral','sagittal',1,'external-captains-chair','low','high','low')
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
  ('orbit','de','Kleine Armkreise mit Rumpfdrehung','Arme und Oberkörper im Stand koordinieren','Hüftbreit stehen und beide Arme locker nach vorn heben.','Mit den Händen einen kleinen Kreis zeichnen und die Brust leicht nach rechts drehen.','Zur Mitte zurückkehren, Arme senken und danach links beginnen.','Die Knie locker lassen','Genug Platz für die Arme lassen und die Füße stehen lassen','Nur die Hände kreisen lassen','Die Richtung auf ein Zeichen wechseln'),
  ('orbit','en','Small arm circles with a trunk turn','Coordinate the arms and upper body in standing','Stand hip-width apart and raise both arms loosely in front.','Draw a small circle with the hands and turn the chest slightly to the right.','Return to centre, lower the arms and then start to the left.','Keep the knees soft','Allow room for the arms and keep both feet planted','Circle the hands only','Change direction on a signal'),
  ('tapback','de','Mit Wandhilfe nach hinten tippen','Das Gewicht auf ein Bein verlagern','Seitlich an eine feste Wand stellen und mit einer Hand abstützen.','Das Standbein leicht beugen und die freie Fußspitze einen kleinen Schritt hinter dem Körper aufsetzen.','Den Fuß wieder heranstellen und für die andere Seite umdrehen.','Die Hüften gerade halten','Den Fuß anheben und aufsetzen, ohne zu rutschen','Beide Hände an die Wand legen','Vor dem Rückweg kurz innehalten'),
  ('tapback','en','Supported backward toe tap','Shift weight onto one leg','Stand beside a solid wall and rest one hand on it.','Soften the standing knee and tap the free toes a short step behind you.','Bring the foot back and turn around for the other side.','Keep the hips square','Lift and place the foot without sliding','Use both hands against the wall','Pause briefly before returning'),
  ('heelcurl','de','Fersen einzeln in Bauchlage anheben','Die Knie abwechselnd beugen','Auf einer Matte auf den Bauch legen, Stirn auf die Hände und Beine lang ablegen.','Das rechte Knie langsam beugen und die Ferse anheben, bis der Unterschenkel aufrecht steht.','Den Fuß weich ablegen und anschließend das andere Knie beugen.','Die Oberschenkel auf der Matte lassen','Die Ferse nur so weit führen, wie das Becken ruhig bleibt','Das Knie weniger beugen','Oben kurz anhalten'),
  ('heelcurl','en','Alternating prone heel lifts','Practise bending one knee at a time','Lie face down on a mat with forehead on hands and legs long.','Bend the right knee slowly and raise the heel until the shin is upright.','Set the foot down gently and then bend the other knee.','Keep both thighs on the mat','Stop the heel lift before the pelvis moves','Bend the knee less','Pause briefly at the top'),
  ('stepin','de','Kleine Kniebeuge mit Schritt zur Mitte','Beugen und Zusammenführen der Füße trennen','Mit etwas mehr als hüftbreitem Stand beginnen und beide Arme nach vorn halten.','Die Hüfte wenig nach hinten senken und sich wieder aufrichten.','Im Stand den rechten Fuß zur Mitte setzen und danach wieder breit beginnen, diesmal mit links.','Erst aufrichten, dann den Fuß bewegen','Ohne Sprung üben und die Füße nicht kreuzen','Nur einen Schritt zur Mitte machen','Auf ein Zeichen die Seite wechseln'),
  ('stepin','en','Shallow squat with a step in','Separate the squat from bringing the feet together','Stand a little wider than hip width and reach both arms forward.','Sit the hips back a short way and stand tall again.','Once upright step the right foot in and then reset wide to repeat on the left.','Stand up before moving a foot','Keep it jump free and avoid crossing the feet','Just step in','Switch sides on a signal'),
  ('splitstep','de','Ausfallschritt mit Wechsel über den Stand','Das vordere Bein kontrolliert wechseln','Hüftbreit stehen und die Hände an die Hüften legen.','Rechts einen kurzen Schritt vorgehen und beide Knie wenig beugen.','In den Stand zurückdrücken und erst dann den linken Fuß vorsetzen.','Zwei getrennte Fußspuren halten','Den Wechsel ohne Sprung erst im sicheren Stand beginnen','Nur vortippen','Vor dem Wechsel einen Atemzug stehen'),
  ('splitstep','en','Step-through lunge with a standing reset','Change the leading leg with control','Stand hip-width apart with hands on hips.','Take a short step forward on the right and bend both knees slightly.','Push back to standing and only then step forward with the left foot.','Keep feet on two separate tracks','Switch without jumping and only from a steady stance','Tap forward only','Hold the reset for one breath'),
  ('boxstick','de','Aufsteigen mit kurzem Einbeinstand an der Wand','Den Einbeinstand nach dem Aufsteigen sichern','Vor einer niedrigen rutschfesten Box seitlich an der Wand stehen, eine Hand anlegen und den rechten Fuß ganz auf die Box setzen.','Über das rechte Bein aufsteigen und den linken Fuß dicht über der Box kurz halten.','Den linken Fuß nach hinten auf den Boden setzen und rechts absteigen, dann die Seite wechseln.','Das Standknie über dem Fuß führen','Erst sicher beidbeinig aufsteigen können und nie abspringen','Beide Füße auf der Box abstellen','Den Halt oben etwas verlängern'),
  ('boxstick','en','Wall-supported step-up to single-leg balance','Steady a single-leg stance after stepping up','Stand beside a wall facing a low non-slip box, touch the wall and place the right foot fully on the box.','Step up on the right leg and briefly hold the left foot just above the box.','Step back down with the left foot then the right and switch sides.','Track the standing knee over the foot','Master a two-foot finish first and never jump down','Set both feet on the box','Extend the pause at the top'),
  ('sitone','de','Einbeinige Kniebeuge zur hohen Box mit Wandhilfe','Einbeinig bis zum Sitzkontakt bremsen','Vor einer hohen festen Box seitlich zur Wand stehen, eine Hand anlegen und den linken Fuß leicht vorheben.','Das rechte Knie beugen und die Hüfte langsam bis zum Sitzkontakt nach hinten führen.','Beide Füße aufstellen, mit beiden Beinen aufstehen und die Seite wechseln.','Die ganze rechte Sohle belasten','Nur bei sicherem Einbeinstand und mit stabiler Box üben','Beide Füße durchgehend belasten','Langsamer zum Sitz absenken'),
  ('sitone','en','Supported single-leg squat to a high box','Brake a single-leg descent to sitting','Stand in front of a high fixed box beside a wall, touch it with one hand and lift the left foot slightly forward.','Bend the right knee and guide the hips back slowly until seated.','Plant both feet, stand on both legs and change sides.','Load the whole right foot','Require steady single-leg balance and a stable box','Keep both feet loaded throughout','Lower to the seat more slowly'),
  ('prone','de','Kleines Brustheben mit Armen am Körper','Die Rückenstrecker in Bauchlage anspannen','Auf einer Matte in Bauchlage die Arme neben dem Körper ablegen und nach unten schauen.','Den Brustkorb beim Ausatmen nur wenig anheben, die Beine bleiben liegen.','Brust und Schultern ruhig ablegen und entspannen.','Den Nacken in Verlängerung des Rückens halten','Bei Druck im unteren Rücken sofort ablegen','Nur die Schulterblätter leicht zusammenführen','Oben einen ruhigen Atemzug halten'),
  ('prone','en','Small prone chest lift with arms by the sides','Engage the back extensors while lying face down','Lie face down on a mat, arms alongside the body and gaze down.','Exhale and lift the chest just a little with legs resting on the mat.','Ease chest and shoulders down and relax.','Keep the neck in line with the back','Lower immediately if the lower back feels compressed','Just draw shoulder blades slightly together','Hold for one easy breath'),
  ('lowdog','de','Vorbereitung zum aufschauenden Hund in Bauchlage','Die Brust mit sanfter Handhilfe öffnen','Auf einer Matte in Bauchlage die Handflächen neben den unteren Rippen aufsetzen.','Mit gebeugten Ellenbogen den Brustkorb leicht nach vorn und oben führen, Becken und Beine liegen auf.','Die Brust langsam ablegen und die Hände entspannen.','Die Schultern von den Ohren fernhalten','Ohne Rückendruck und ohne Durchstrecken der Arme üben','Nur den Brustkorb nach vorn verlängern','Oben ruhig ausatmen'),
  ('lowdog','en','Prone preparation for upward-facing dog','Open the chest with gentle hand support','Lie face down on a mat and place palms beside the lower ribs.','With bent elbows guide the chest slightly forward and up while pelvis and legs rest on the mat.','Ease the chest down and relax the hands.','Keep shoulders away from the ears','Avoid pressure in the back and keep elbows soft','Only lengthen the chest forward','Breathe out calmly at the top'),
  ('hamrope','de','Beinrückseite in Rückenlage mit Seil dehnen','Die Oberschenkelrückseite sanft dehnen','Auf der Matte in Rückenlage das linke Bein anstellen, ein weiches Seil mittig unter die rechte Sohle legen und beide Enden locker fassen.','Den rechten Oberschenkel anheben und das Knie nur bis zu einer leichten Dehnung strecken.','Das Knie beugen, den Fuß absetzen, das Seil lösen und die Seite wechseln.','Den Kopf ablegen und ruhig atmen','Das Seil weder festbinden noch um Hände wickeln oder daran ziehen','Den Oberschenkel ohne Seil mit den Händen halten','Das Bein etwas länger entspannt halten'),
  ('hamrope','en','Supine hamstring stretch with a soft rope','Gently stretch the back of the thigh','Lie on a mat with the left foot planted, centre a soft rope under the right sole and loosely hold both ends.','Raise the right thigh and extend the knee only to a gentle stretch.','Bend the knee, set the foot down, remove the rope and change sides.','Rest the head and breathe calmly','Never tie the rope, wrap it around the hands or pull on it','Support the thigh with hands without the rope','Hold the relaxed position slightly longer'),
  ('hipreach','de','Ein Bein in Bauchlage nach hinten verlängern','Die Hüfte bei ruhigem Becken strecken','Auf einer Matte in Bauchlage die Stirn auf den Händen ablegen und beide Beine lang ausstrecken.','Die rechte Ferse nach hinten schieben und den rechten Oberschenkel nur wenig von der Matte lösen.','Langsam ablegen und nach einer Pause links wiederholen.','Die Beckenknochen gleichmäßig aufliegen lassen','Sobald sich der Rücken stärker wölbt, wieder ablegen','Nur die Ferse nach hinten schieben','Das Bein kurz über der Matte halten'),
  ('hipreach','en','Single prone leg reach','Extend one hip with a quiet pelvis','Lie face down on a mat with forehead resting on hands and both legs extended.','Reach the right heel back and lift the right thigh just clear of the mat.','Lower slowly and pause before repeating on the left.','Keep both front hip bones evenly grounded','Lower as soon as the back begins to arch further','Only reach back through the heel','Pause just above the mat'),
  ('heelwalk','de','Kleine Fersenschritte in der Beckenbrücke','Die hinteren Oberschenkel beim Heranholen der Fersen belasten','Auf einer griffigen Matte in Rückenlage beide Füße aufstellen und die Hüfte wenig anheben.','Mit den Fersen nacheinander einen winzigen Schritt vom Gesäß weg und wieder zurück machen.','Beide Füße flach aufstellen und das Becken kontrolliert ablegen.','Das Becken waagerecht halten','Erst nach sicherer Brücke und auf rutschfestem Boden üben','In der niedrigen Brücke bleiben','Den Rückweg verlangsamen'),
  ('heelwalk','en','Tiny heel walks in a bridge','Load the hamstrings when bringing the heels back','Lie on a grippy mat with both feet planted and lift the hips a little.','Take one tiny step away from the hips with each heel in turn and step back in.','Plant both feet flat and lower the pelvis with control.','Keep the pelvis level','Practise only after a stable bridge and on a non-slip surface','Hold a low bridge','Slow down the steps back in'),
  ('wiper','de','Kniewischer mit kurzem Halt','Kleine Drehungen mit der seitlichen Bauchmuskulatur bremsen','Auf der Matte in Rückenlage die Arme seitlich ablegen und beide Beine mit gebeugten Knien anheben.','Beide Knie zusammen wenig nach rechts führen und kurz halten.','Zur Mitte zurückkehren, Füße absetzen und anschließend links beginnen.','Die Schultern gleichmäßig aufliegen lassen','Bei Zug im Rücken den Weg verkürzen und die Füße abstellen','Beide Füße am Boden lassen','Vor der Rückkehr ruhig ausatmen'),
  ('wiper','en','Bent-knee wipers with a pause','Brake small rotations with the obliques','Lie on a mat with arms out to the sides and raise both legs with knees bent.','Move both knees together slightly to the right and pause.','Return to centre, set feet down and then start to the left.','Keep both shoulders equally grounded','Shorten the range and plant feet if the back feels strained','Keep both feet down','Exhale calmly before returning'),
  ('legarc','de','Ein Bein im kleinen Bogen zur Gegenseite führen','Die Drehung eines längeren Beinhebels kontrollieren','In Rückenlage auf der Matte den linken Fuß aufstellen, beide Arme seitlich ablegen und das rechte Bein leicht gebeugt anheben.','Den rechten Fuß in einem kleinen Bogen zur linken Seite führen, ohne die Schultern zu lösen.','Das Bein zur Mitte zurückführen und den Fuß vor dem Seitenwechsel abstellen.','Den Bogen klein halten','Erst nach sicheren Kniewischern und ohne Schwung üben','Das angehobene Knie stärker beugen','Die Rückkehr verlangsamen'),
  ('legarc','en','Single raised leg across the midline','Control rotation with a longer leg lever','Lie on a mat, plant the left foot, rest arms out to the sides and raise the right leg with knee soft.','Move the right foot in a small arc to the left without lifting either shoulder.','Bring the leg back to centre and set the foot down before switching.','Keep the arc small','Master bent-knee wipers first and avoid momentum','Bend the lifted knee further','Slow the return'),
  ('legpair','de','Beide Beine in Rückenlage kurz absenken','Das Becken beim Absenken beider Beine stabilisieren','Auf der Matte in Rückenlage die Beine nacheinander anheben und beide Knie locker strecken, Arme neben dem Körper.','Beide Beine zusammen aus der Senkrechten ein kleines Stück absenken.','Zur Senkrechten zurückführen, Knie beugen und die Füße einzeln abstellen.','Den Kopf auf der Matte lassen','Bei zunehmendem Hohlkreuz sofort die Knie beugen und abstellen','Ein Bein am Boden lassen','Langsamer absenken'),
  ('legpair','en','Short double leg lowering on the back','Stabilise the pelvis while lowering both legs','Lie on a mat, raise one leg at a time and straighten both knees gently with arms at the sides.','Lower both legs together just a short way from vertical.','Return to vertical, bend knees and plant one foot at a time.','Rest the head on the mat','Bend the knees and set the feet down if the back starts arching further','Keep one foot down','Lower more slowly'),
  ('kneedraw','de','Knie aus der Langlage heranziehen','Den Wechsel zwischen langen und gebeugten Beinen steuern','Auf der Matte in Rückenlage Beine lang und Arme neben dem Körper ablegen.','Die Fersen zum Gesäß führen und beide Knie bis über die Hüften heben.','Füße nacheinander abstellen und die Beine am Boden wieder lang machen.','Das Becken aufliegen lassen','Nur vom Boden aus beginnen und die Beine nicht frei nach vorn absenken','Ein Knie nach dem anderen anheben','Den Übergang langsamer führen'),
  ('kneedraw','en','Knee draw from long lying','Control the change between long and bent legs','Lie on a mat with legs long and arms by the sides.','Draw the heels in and lift both knees until they are over the hips.','Plant one foot at a time and lengthen the legs again along the floor.','Keep the pelvis grounded','Start on the ground and avoid lowering extended legs through the air','Raise one knee at a time','Slow the transition'),
  ('seattuck','de','Langsamer Kniezug auf der Box','Den Rumpf im Sitz gegen das Zurückkippen stabilisieren','Auf einer festen niedrigen Box sitzen, beide Hände seitlich aufstützen und die Fersen vor dem Körper aufstellen.','Beide Knie langsam zum Oberkörper führen und die Füße nur wenig anheben.','Die Fersen langsam nach vorn führen, absetzen und aufrecht sitzen.','Die Brust angehoben lassen','Beide Hände fest auflegen und bei Kippen der Box abbrechen','Nur ein Knie heranziehen','Oben kurz innehalten'),
  ('seattuck','en','Slow seated knee tuck on a box','Stabilise the torso against tipping back','Sit on a solid low box, hands supporting at the sides and heels on the ground in front.','Draw both knees slowly towards the trunk and lift the feet just slightly.','Reach the heels forward slowly, set them down and sit tall.','Keep the chest lifted','Keep both hands planted and stop if the box tilts','Draw in just one knee','Pause briefly at the top'),
  ('vhold','de','V-Sitz mit gebeugten Knien','Das Gleichgewicht auf den Sitzbeinhöckern halten','Auf der Matte mit gebeugten Knien sitzen, Füße aufstellen und die Hände neben den Hüften abstützen.','Mit langem Rücken leicht zurücklehnen und beide Füße knapp anheben, bis die Schienbeine annähernd waagerecht sind.','Die Füße weich aufstellen und aufrecht sitzen.','Den Brustkorb angehoben lassen','Nur bei ruhigem Rücken und mit Handstütz üben','Eine Ferse aufliegen lassen','Einen ruhigen Atemzug halten'),
  ('vhold','en','Bent-knee V-sit','Balance on the sitting bones','Sit on a mat with knees bent, feet grounded and hands supporting beside the hips.','Lean back slightly with a long spine and lift the feet until the shins are nearly horizontal.','Set the feet down gently and sit upright.','Keep the chest lifted','Maintain hand support and a steady back','Leave one heel down','Hold for one easy breath'),
  ('wallarm','de','Unterarme an der Wand wegdrücken','Die Ellenbogen gegen leichten Widerstand strecken','Nah vor einer festen Wand stehen und beide Handflächen auf Augenhöhe anlegen.','Die Ellenbogen beugen und die Unterarme behutsam an die Wand führen.','Die Hände fest an der Wand lassen und die Ellenbogen zum Stand strecken.','Die Ellenbogen auf Schulterbreite lassen','Das Gesicht bleibt frei von der Wand und die Füße stehen rutschfest','Noch näher zur Wand treten','Den Weg zur Wand verlangsamen'),
  ('wallarm','en','Wall forearm press-away','Straighten the elbows against light resistance','Stand close to a solid wall and place both palms against it at eye height.','Bend the elbows and bring both forearms gently to the wall.','Keep the hands planted and extend the elbows to stand tall.','Keep elbows shoulder-width apart','Keep the face clear of the wall and feet secure','Step closer to the wall','Slow the approach'),
  ('thighcurl','de','Einarmiger Konzentrationscurl auf der Box','Den Ellenbogen bei abgestütztem Oberarm beugen','Auf einer festen Box breit sitzen, eine leichte Kurzhantel rechts halten und den rechten Oberarm innen am Oberschenkel abstützen.','Mit der Handfläche nach oben den Ellenbogen beugen und die Hantel ruhig zur Schulter führen.','Langsam absenken, die Hantel sicher ablegen und die Seite wechseln.','Das Handgelenk gerade halten','Nur mit sicherem Griff und ohne Schwung aus dem Rücken üben','Ohne Hantel beugen','Das Absenken verlangsamen'),
  ('thighcurl','en','Single-arm concentration curl on a box','Bend the elbow with the upper arm supported','Sit wide on a firm box with one light dumbbell in the right hand and the upper arm supported against the inner thigh.','With palm facing up bend the elbow and bring the weight smoothly towards the shoulder.','Lower slowly, put the weight down securely and switch sides.','Keep the wrist straight','Require a secure grip and avoid swinging the trunk','Bend without the weight','Slow the lowering phase'),
  ('kneereset','de','Liegestütz mit ruhigem Kniewechsel unten','Den Abstieg im langen Stütz kontrollieren','Auf einer griffigen Matte im hohen Stütz die Hände unter den Schultern aufsetzen.','Die Ellenbogen wenig beugen und beide Knie sanft auf die Matte setzen.','Mit abgelegten Knien hochdrücken und die Hände entlasten.','Brust und Becken gemeinsam bewegen','Erst mit sicherem Stütz beginnen und die Knie nie fallen lassen','Von Anfang an auf den Knien stützen','Langsamer bis zum Kniekontakt absenken'),
  ('kneereset','en','Push-up with a gentle knee reset','Control the descent in a full plank','Start in high plank on a grippy mat with hands beneath shoulders.','Bend elbows a little and set both knees gently on the mat.','Press up with knees resting and take the weight off the hands.','Move chest and pelvis together','Master plank first and never drop onto the knees','Start on both knees','Slow the descent to knee contact'),
  ('wallclap','de','Wandliegestütz mit Klatschen im Stand','Druck und Handkoordination zeitlich trennen','Nah vor einer Wand die Hände auf Brusthöhe anlegen, beide Füße fest aufstellen.','Einen kleinen Wandliegestütz ausführen und sich mit beiden Händen vollständig in den Stand drücken.','Erst im freien sicheren Stand die Hände lösen und einmal vor der Brust klatschen.','Die Füße ruhig stehen lassen','Nur aufrecht und ohne Gewicht auf den Händen klatschen','Nach dem Aufrichten die Arme senken','Nach dem Aufrichten auf ein Klatschsignal warten'),
  ('wallclap','en','Wall push-up with a standing clap','Separate pressing from hand coordination','Stand close to a wall with hands at chest height and both feet secure.','Perform a small wall push-up and press with both hands all the way back to standing.','Only once balanced upright release both hands and clap once in front of the chest.','Keep the feet still','Clap only when upright with no weight through the hands','Lower the arms after standing','Wait for a clap cue once upright'),
  ('boxpress','de','Zügiger Druck an der hohen Box mit Handkontakt','Zügiges Drücken ohne Flugphase üben','Beide Hände auf einer festen hohen Box aufsetzen und einen stabilen Schrägstütz einnehmen.','Die Ellenbogen kontrolliert wenig beugen und den Körper als Einheit zur Box senken.','Zügig zum langen Stütz drücken und beide Hände auf der Box lassen.','Die Körperlinie halten','Nur nach sicherem Schrägstütz üben und nie von der Box abfedern','Langsam an der Wand drücken','Vor dem Druck kurz anhalten'),
  ('boxpress','en','Brisk incline press with continuous hand contact','Practise a brisk press without a flight phase','Place both hands on a fixed high box and establish a steady incline plank.','Bend the elbows slightly under control and lower the body as a unit towards the box.','Press briskly to long arms with both hands still on the box.','Maintain a straight body line','Master incline support first and never bounce off the box','Press slowly at a wall','Pause briefly before pressing'),
  ('fastpress','de','Bodenliegestütz mit zügigem Hochdrücken','Die Druckgeschwindigkeit bei festem Handkontakt wechseln','Im hohen Stütz auf griffigem Boden Hände etwas weiter als schulterbreit aufsetzen.','Die Brust langsam mit körpernahen Ellenbogen absenken.','Zügig nach oben drücken und die Handflächen fest am Boden lassen.','Die Hüfte mit der Brust anheben','Nur mit sicherem Bodenliegestütz und ohne Abheben der Hände üben','Die Knie ablegen','Vor dem Hochdrücken kurz bremsen'),
  ('fastpress','en','Floor push-up with a brisk press','Change pressing speed with the hands planted','Take a high plank on grippy ground with hands slightly wider than shoulders.','Lower the chest slowly with elbows near the sides.','Press briskly back up and keep both palms on the ground.','Raise hips and chest together','Master floor push-ups first and keep hands grounded','Rest both knees down','Pause before the upward press'),
  ('ropehands','de','Handwechsel am Kletterseil im Stand','Die Griffreihenfolge vor dem Klettern üben','Vor einem geprüften hängenden Seil stehen, beide Füße auf dem Boden und beide Hände auf Brusthöhe am Seil.','Die untere Hand lösen und dicht über der oberen Hand neu greifen.','Mit der anderen Hand nachgreifen, dann mit beiden Händen zur Brusthöhe zurückgehen.','Mit den Händen einzeln arbeiten','Beide Füße tragen das Gewicht und das Seil wird nie um die Hand gewickelt','Nur eine Hand umsetzen','Die untere Hand auf Zuruf wechseln'),
  ('ropehands','en','Standing hand changes on a climbing rope','Practise the grip sequence before climbing','Stand at a checked hanging rope with both feet grounded and both hands gripping at chest height.','Release the lower hand and place it just above the upper hand.','Move the other hand up and then return both hands to chest height.','Move one hand at a time','Keep weight on both feet and never wrap the rope around a hand','Move just one hand','Switch the lower hand on a signal'),
  ('roperow','de','Rudern an zwei Seilenden im Stand','Die Schulterblätter beim Seilzug zusammenführen','Zum geprüften hohen Seilanker schauen, je ein Seilende fassen und mit festen Füßen leicht zurücklehnen.','Die Ellenbogen nach hinten führen und den Brustkorb zwischen die Hände ziehen.','Langsam in die leichte Rücklage zurückkehren, zum Anker treten und lösen.','Schultern und Hüften gemeinsam bewegen','Nur mit belastbarem Anker und rutschfesten Schuhen beginnen','Fast aufrecht bleiben','Die Rückkehr verlangsamen'),
  ('roperow','en','Standing row with two rope ends','Draw the shoulder blades together during a rope pull','Face a checked high anchor, hold a rope end in each hand and lean back slightly with feet planted.','Draw elbows back and pull the chest between the hands.','Return slowly to a small lean, step towards the anchor and release.','Move shoulders and hips together','Require a load-rated anchor and non-slip shoes','Stay nearly upright','Slow the return'),
  ('heelrow','de','Rudern an der niedrigen Stange mit langen Beinen','Im Schräghang die Spannung von den Fersen bis zur Schulter halten','An einer geprüften niedrigen Stange im Obergriff über einer Matte zurücklehnen und beide Fersen mit langen Beinen aufsetzen.','Die Brust zur Stange ziehen und den Körper in einer Linie halten.','Die Arme kontrolliert strecken und mit gebeugten Knien aufstehen.','Die Fersen nicht versetzen','Erst nach sicheren Zügen mit gebeugten Knien üben','Die Füße näher zur Stange setzen','Oben kurz halten'),
  ('heelrow','en','Straight-leg heel-supported low bar row','Maintain tension from the heels to the shoulders in an inclined hang','Grip an inspected low bar over a mat with palms down and lean back on both heels with legs straight.','Pull the chest towards the bar while keeping the body in line.','Straighten the arms with control and bend the knees to stand up.','Keep the heels still','Master bent-knee rows first','Bring feet closer to the bar','Pause briefly at the top'),
  ('standrow','de','Aufrechtes Rudern im leichten Schräghang','Den Zug an einer festen Stange mit wenig Rücklage üben','Eine geprüfte brusthohe Stange schulterbreit im Obergriff fassen und bei flachen Sohlen leicht zurücklehnen.','Den Brustkorb mit gebeugten Ellenbogen zur Stange ziehen.','Die Arme langsam strecken und wieder aufrecht stehen.','Den Körper vom Kopf bis zu den Füßen lang halten','Nur an einer festen Stange mit beiden Füßen am Boden üben','Die Rücklage verkleinern','Den Rückweg verlangsamen'),
  ('standrow','en','Near-upright fixed bar row','Practise a fixed bar pull with a slight backward lean','Grip a checked chest-high bar overhand at shoulder width and lean back a little with feet flat.','Bend the elbows to pull the chest towards the bar.','Extend the arms slowly and stand upright again.','Keep the body long from head to feet','Use a fixed bar and keep both feet on the ground','Reduce the lean','Slow the return'),
  ('raisedrow','de','Rudern unter der Stange mit erhöhten Fersen','Eine waagerechte Körperlinie beim Zug kontrollieren','In Rückenlage über einer Matte eine geprüfte niedrige Stange fassen, beide Fersen auf einer gegen Verrutschen gesicherten niedrigen Box ablegen und das Becken anheben.','Den Brustkorb dicht zur Stange ziehen und die Hüfte in der Körperlinie halten.','Arme langsam strecken, Becken auf die Matte senken und Füße von der Box nehmen.','Die Fersen mittig auf der Box lassen','Erst nach sicherem Rudern mit langen Beinen und mit geprüftem Aufbau beginnen','Beide Fersen am Boden lassen','Vor dem Absenken kurz halten'),
  ('raisedrow','en','Inverted row with heels raised on a box','Control a horizontal body line during a pull','Lie on a mat, grip a checked low bar, rest both heels on a secured low box and lift the hips.','Pull the chest close to the bar with hips in line.','Slowly straighten arms, lower hips to the mat and remove feet from the box.','Keep heels centred on the box','Master straight-leg rows and check the whole setup first','Keep both heels on the ground','Pause before lowering'),
  ('straprow','de','Rudern an Ringen im Obergriff','Den Obergriff an beweglichen Griffen halten','Zu zwei tiefen geprüften Ringen schauen, beide Ringe mit Handflächen zum Boden fassen und bei festen Füßen leicht zurücklehnen.','Die Ringe mit gebeugten Ellenbogen seitlich zur Brust ziehen, die Handrücken zeigen nach oben.','Langsam zurücklehnen und zum Anker treten, bevor die Hände lösen.','Die Ringe auf gleicher Höhe halten','Nur nach sicherem Rudern an fester Stange und ohne Abknicken der Handgelenke beginnen','Aufrechter stehen','Die Ringe an der Brust kurz ruhig halten'),
  ('straprow','en','Overhand ring row','Maintain an overhand grip on moving handles','Face two inspected low rings, hold both with palms down and lean back slightly with feet planted.','Bend elbows to draw rings to the sides of the chest with backs of hands uppermost.','Lean back slowly and step towards the anchor before releasing.','Keep rings level','Master fixed bar rows and keep wrists straight','Stand more upright','Hold rings still briefly at the chest'),
  ('ringreach','de','Kurzes Vorreichen an Ringen im Stand','Die Körpermitte gegen ein Hohlkreuz stabilisieren','Mit dem Rücken zum geprüften Anker stehen und zwei Ringe vor der Brust mit fast gestreckten Armen halten.','Beide Hände wenig nach vorn oben führen und den Körper mit aufgestellten Füßen leicht vorlehnen.','Die Ringe zur Brusthöhe zurückführen und wieder aufrecht stehen.','Die Rippen über dem Becken halten','Erst nach stabilem Schrägstütz üben und vor jedem Durchhängen umkehren','In der aufrechten Position bleiben','Den Rückweg langsam führen'),
  ('ringreach','en','Short standing ring fallout','Brace the trunk against arching','Stand facing away from a checked anchor with two rings in front of the chest and arms almost straight.','Reach both hands slightly forward and up while leaning the body a little with feet planted.','Guide the rings back to chest height and stand upright.','Keep ribs over the pelvis','Master incline support first and reverse before any sagging','Stay in the upright position','Slow down the return'),
  ('ringpress','de','Kurzer Schrägliegestütz an Ringen','Die Griffe beim Drücken stabilisieren','Mit dem Rücken zum geprüften Anker die Ringe auf Brusthöhe halten und bei festem Stand leicht vorlehnen.','Ellenbogen wenig beugen und die Brust zwischen die Ringe führen.','Gleichmäßig zurückdrücken und zum sicheren Stand aufrichten.','Die Unterarme parallel führen','Erst nach sicheren festen Schrägliegestützen beginnen und bei auseinanderweichenden Ringen stoppen','An einer festen Stange drücken','Vor der Umkehr kurz halten'),
  ('ringpress','en','Shallow incline ring push-up','Stabilise the handles during a press','Face away from an inspected anchor, hold the rings at chest height and lean forward slightly with feet planted.','Bend elbows a little to bring the chest between the rings.','Press back evenly and return to steady standing.','Keep forearms parallel','Master fixed incline push-ups first and stop if rings drift apart','Press on a fixed bar','Pause briefly before reversing'),
  ('ringsplit','de','Kniebeuge im Schrittstand mit Ringhilfe','Das Gleichgewicht im Schrittstand mit Handhilfe sichern','Zum geprüften Anker schauen, zwei Ringe mit den Händen fassen und den rechten Fuß einen Schritt nach vorn setzen.','Beide Knie ein wenig beugen, die vordere Sohle und der hintere Vorfuß bleiben am Boden.','Mit den Beinen hochdrücken und erst im Stand die Seite wechseln.','Die Ringe nur leicht belasten','Beide Füße bleiben am Boden und kommen nie in die Ringe','Den Schritt verkürzen','Die Griffhilfe etwas verringern'),
  ('ringsplit','en','Ring-assisted split squat','Balance in a split stance using hand support','Face an inspected anchor, grip two rings with the hands and step the right foot forward.','Bend both knees a little, keeping the front sole and rear forefoot on the ground.','Press up with the legs and switch sides only once standing.','Use light pressure on the rings','Keep both feet on the ground and never put them in the rings','Shorten the stance','Use slightly less hand support'),
  ('archer','de','Seitlicher Zug an der Stange mit Bodenhilfe','Die Zugkraft vorsichtig zwischen beiden Armen verlagern','Vor einer geprüften brusthohen Stange beide Füße auf die Matte stellen, etwas weiter als schulterbreit greifen und leicht zurücklehnen.','Den Brustkorb zur rechten Hand ziehen, der linke Arm bleibt leicht gebeugt und beide Füße tragen mit.','Zur Mitte zurückkehren und nach einer Pause die andere Seite üben.','Das Becken gerade halten','Erst nach sicherem beidarmigem Rudern und immer mit beiden Händen greifen','Gerade zur Mitte ziehen','Die Rückkehr zur Mitte verlangsamen'),
  ('archer','en','Foot-supported side pull at a bar','Shift pulling effort gently between both arms','Stand with both feet on a mat facing a checked chest-high bar, grip slightly wider than shoulders and lean back slightly.','Pull the chest towards the right hand, keeping the left arm soft and weight on both feet.','Return to centre and pause before trying the other side.','Keep hips square','Master two-arm rows first and keep both hands on the bar','Pull straight to centre','Slow the return to centre'),
  ('bandpull','de','Klimmzug mit Bandhilfe am Knie','Mit leichter Unterstützung kontrolliert ziehen','An einer geprüften erreichbaren Stange über einer Matte mit direkter Hilfe ein Knie in die geprüfte geschlossene Klimmzugschlaufe setzen und mit beiden Händen im Obergriff fassen.','Aus dem aktiven Hang mit ruhigem Knie das Kinn zur Stange ziehen.','Kontrolliert absenken, den freien Fuß sicher aufstellen und die Schlaufe mit Hilfe entspannt abnehmen.','Das Knie gebeugt und die Schlaufe ruhig halten','Nur mit passender gesicherter Schlaufe und direkter Trainerhilfe beim Ein- und Ausstieg üben','Mit beiden Füßen am Boden an einer niedrigen Stange ziehen','Den Rückweg verlangsamen'),
  ('bandpull','en','Pull-up with band support at the knee','Control a lightly assisted pull','With hands-on supervision at an inspected reachable bar over a mat, place one knee in a checked closed pull-up band and grip the bar overhand with both hands.','Pull from active hang with the knee still until the chin approaches the bar.','Lower with control, plant the free foot securely and remove the slack loop with help.','Keep the knee bent and the loop still','Require a correctly secured loop and direct coach assistance getting in and out','Pull on a low bar with both feet down','Slow the descent'),
  ('wristpull','de','Einseitiger Zug mit Griff am Handgelenk und Bodenhilfe','Den einseitigen Zug mit der zweiten Hand unterstützen','Vor einer geprüften brusthohen Stange auf einer Matte stehen, rechts im Untergriff fassen und mit links das rechte Handgelenk locker umfassen.','Beide Füße belasten, den rechten Ellenbogen beugen und die Brust ein kleines Stück zur Hand ziehen.','Langsam aufrichten, den Griff lösen und die Seite wechseln.','Die Schultern nebeneinander lassen','Nur nach sicherem beidarmigem Zug und ohne freien Hang üben','Mit beiden Händen an der Stange ziehen','Den Rückweg langsam führen'),
  ('wristpull','en','Foot-supported pull with wrist assistance','Assist a single-sided pull with the other hand','Stand on a mat at a checked chest-high bar, grip underhand with the right hand and lightly hold the right wrist with the left hand.','Keep weight on both feet, bend the right elbow and draw the chest a short way towards the hand.','Stand upright slowly, release the grip and change sides.','Keep shoulders level','Master two-handed pulls first and avoid free hanging','Grip the bar with both hands','Slow the return'),
  ('overpull','de','Schulterbreiter Klimmzug im Obergriff','Aus dem aktiven Hang gerade hochziehen','An einer geprüften erreichbaren Stange über einer Matte schulterbreit im Obergriff fassen und die Füße leicht lösen.','Beide Ellenbogen nach unten ziehen und das Kinn ohne Vorstrecken bis zur Stange führen.','Langsam absenken und die Füße sicher auf die Matte stellen.','Die Beine ruhig unter dem Körper halten','Nur nach sicherem aktivem Hang und ohne Schwung beginnen','Die Füße am Boden mittragen lassen','Den Rückweg verlangsamen'),
  ('overpull','en','Shoulder-width overhand pull-up','Pull vertically from active hang','Grip a checked reachable bar over a mat overhand at shoulder width and lift the feet a little.','Draw both elbows down to bring the chin level with the bar without craning forward.','Lower slowly and plant both feet securely on the mat.','Keep legs quiet beneath the body','Master active hang first and avoid swinging','Let the feet support some weight','Slow the descent'),
  ('supinepull','de','Klimmzug im etwas breiteren Untergriff','Einen symmetrischen Untergriff halten','Eine geprüfte erreichbare Stange über einer Matte mit beiden Handflächen zum Gesicht knapp außerhalb der Schulterbreite fassen und aktiv hängen.','Die Ellenbogen nach unten ziehen und die Brust bis kurz unter die Stange führen.','Kontrolliert absenken und beide Füße auf der Matte abstellen.','Beide Schultern auf gleicher Höhe lassen','Nur bei sicherem Klimmzug und beschwerdefreiem Untergriff üben','Mit den Füßen am Boden ziehen','Den höchsten sicheren Punkt kurz halten'),
  ('supinepull','en','Slightly wider underhand chin-up','Maintain a symmetrical underhand grip','Grip a checked reachable bar over a mat with both palms facing you just outside shoulder width and hang actively.','Draw elbows down to bring the chest just below the bar.','Lower with control and plant both feet on the mat.','Keep shoulders level','Require a steady chin-up and comfortable underhand grip','Pull with feet down','Pause at the highest controlled point'),
  ('sternum','de','Brustzug mit leichter Rücklage im Hang','Den oberen Rücken beim Zug zur Stange einsetzen','Eine geprüfte erreichbare Stange über einer Matte etwas weiter als schulterbreit im Obergriff fassen und aktiv hängen.','Den Körper als Einheit leicht zurücklehnen und das Brustbein zur Stange ziehen, ohne sie zu überqueren.','Langsam in den senkrechten Hang zurückkehren und die Füße absetzen.','Die Rippen über dem Becken halten','Erst nach sicheren Klimmzügen und ohne Hohlkreuz üben','Mit Bodenkontakt zur niedrigen Stange ziehen','Den Rückweg langsam führen'),
  ('sternum','en','Slight lean-back sternum pull','Engage the upper back in a pull towards the bar','Grip a checked reachable bar over a mat overhand just outside shoulder width and hang actively.','Lean back slightly as a unit and draw the sternum towards the bar without passing over it.','Return slowly to a vertical hang and plant the feet.','Keep ribs over the pelvis','Master strict pull-ups first and avoid back arching','Pull at a low bar with feet planted','Slow the return'),
  ('pullpause','de','Klimmzug mit Zwischenhalt ohne Zusatzgewicht','Die Zugbewegung auf halber Höhe bremsen','Eine geprüfte erreichbare Stange über einer Matte etwas breiter als schulterbreit im Obergriff fassen und aktiv hängen.','Bis zu etwa rechtwinkligen Ellenbogen hochziehen und dort kurz ruhig halten.','Langsam absenken und beide Füße sicher auf der Matte abstellen.','Den Kopf in der Körperlinie lassen','Nur nach sicherem Klimmzug und ohne Zusatzlast beginnen','Beide Füße am Boden belasten','Den Halt um einen ruhigen Atemzug verlängern'),
  ('pullpause','en','Midpoint pull-up hold without added load','Brake the pull halfway up','Grip a checked reachable bar over a mat overhand just wider than shoulders and hang actively.','Pull up until the elbows are roughly at right angles and pause there briefly.','Lower slowly and place both feet securely on the mat.','Keep the head in line','Master strict pull-ups and use no additional weight','Keep both feet weighted on the ground','Extend the pause by one easy breath'),
  ('vertical','de','Zug am senkrechten Seil mit gestaffeltem Griff','Den Zug am senkrechten Griff vorbereiten','Auf einer Matte vor einem geprüften hängenden Seil stehen, rechts über links auf Brusthöhe greifen und die Knie beugen.','Das Seil zur Brust ziehen und mit beiden Beinen aufrichten, ohne die Hände zu versetzen.','Die Knie wieder beugen, aufstehen und die Griffreihenfolge wechseln.','Das Seil dicht vor der Brust halten','Beide Füße bleiben belastet, weder hochklettern noch umsetzen','Nur den gestaffelten Griff üben','Mit weniger Beinhilfe aufrichten'),
  ('vertical','en','Grounded vertical rope pull with stacked grip','Prepare a pull on a vertical grip','Stand on a mat at a checked hanging rope, grip right above left at chest height and bend the knees.','Pull the rope towards the chest and stand using both legs without moving the hands along the rope.','Bend knees again, stand up and reverse the grip order.','Keep the rope close in front of the chest','Keep both feet loaded and avoid climbing or turning over','Just practise the stacked grip','Stand with slightly less help from the legs'),
  ('tucklever','de','Vorübung zur Hangwaage mit angezogenen Knien','Die Rücklage im aktiven Hang vorbereiten','An einer geprüften erreichbaren Stange über einer Matte schulterbreit im Obergriff hängen und beide Knie anziehen.','Mit langen Armen die Stange nach unten drücken und den Rumpf nur wenig nach hinten neigen.','In den senkrechten Hang zurückkehren, Beine senken und Füße absetzen.','Die Schulterblätter stabil halten','Nur nach sicheren Kniezügen üben und das Becken unter den Schultern lassen','Die Füße am Boden lassen','Vor der Rückkehr kurz halten'),
  ('tucklever','en','Tucked front lever preparation','Prepare a backward lean in active hang','Hang over a mat from a checked reachable bar with a shoulder-width overhand grip and tuck both knees.','With long arms press the bar down and lean the trunk back only a little.','Return to vertical hang, lower the legs and plant the feet.','Keep the shoulder blades steady','Master hanging knee raises and keep hips below shoulders','Leave the feet grounded','Pause briefly before returning'),
  ('legstop','de','Gestrecktes Beinheben mit Halt in der Waagerechten','Die Beinposition im Hang stabilisieren','Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und mit langen Beinen aktiv hängen.','Beide Beine langsam höchstens bis zur Waagerechten heben und kurz halten.','Ruhig in die Senkrechte absenken, das Pendeln stoppen und abstellen.','Die Arme lang lassen','Erst nach sicherem gestrecktem Beinheben und ohne Schwung üben','Knie beugen und weniger hoch führen','Den Rückweg verlangsamen'),
  ('legstop','en','Hanging straight-leg raise with horizontal pause','Stabilise leg position in a hang','Grip a checked reachable bar over a mat overhand and hang actively with long legs.','Raise both legs slowly no higher than horizontal and pause briefly.','Lower smoothly to vertical, stop any swing and set the feet down.','Keep arms long','Master straight-leg raises first and avoid momentum','Bend knees and raise less','Slow the lowering phase'),
  ('backprep','de','Vorbereitung zur rücklings gehaltenen Hangwaage mit Bodenhilfe','Die Schulterspannung mit den Händen neben den Hüften üben','Zwischen zwei geprüften niedrigen Ringen auf der Matte stehen und die Ringe neben den Hüften fassen.','Die Hände wenige Zentimeter hinter die Hüften führen und die Arme leicht nach unten drücken, beide Füße tragen das Gewicht.','Die Hände wieder neben die Hüften führen und die Ringe lösen.','Den Oberkörper aufrecht halten','Nur nach sicherem Ringstütz und ohne Dehnung vorn in der Schulter üben','Die Hände neben den Hüften lassen','Den Druck kurz halten'),
  ('backprep','en','Grounded back lever preparation','Practise shoulder tension with hands beside the hips','Stand on a mat between two checked low rings and grip them beside the hips.','Move hands just behind the hips and press the arms gently down while both feet carry the weight.','Return hands beside the hips and release the rings.','Stay upright','Master ring support first and avoid any stretch at the front of the shoulder','Keep hands beside the hips','Pause briefly under pressure'),
  ('rollprep','de','Knie zur Brust im Hang ohne Überschlag','Den Beginn einer Hockbewegung im Hang kontrollieren','Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und im aktiven Hang beide Knie beugen.','Beide Knie mit langen Armen zur Brust führen und deutlich unter den Händen stoppen.','Die Knie langsam senken und beide Füße auf der Matte abstellen.','Den Blick nach vorn richten','Nur nach sicheren Kniezügen üben und niemals die Beine durch die Arme führen','Die Knie nur bis zur Hüfte heben','Die Hocke kurz halten'),
  ('rollprep','en','Hanging knee tuck without inversion','Control the start of a hanging tuck','Grip an inspected reachable bar over a mat overhand and bend both knees in active hang.','Keep the arms long and bring both knees towards the chest, stopping well below the hands.','Lower the knees slowly and place both feet on the mat.','Look forward','Master hanging knee raises and never pass the legs between the arms','Lift knees only to hip level','Pause briefly in the tuck'),
  ('hangarc','de','Kleiner seitlicher Beinbogen im Hang','Die Drehung unterhalb der Hüfte dosieren','An einer geprüften erreichbaren Stange über einer Matte im Obergriff aktiv hängen und beide Beine leicht nach vorn anheben.','Beide langen Beine zusammen ein kleines Stück nach rechts führen, ohne die Schultern zu drehen.','Zur Mitte zurückkehren, Füße absetzen und links neu beginnen.','Den Bogen klein halten','Nur nach sicherem Beinheben und ohne Pendeln üben','Die Knie beugen','In der Mitte kurz stoppen'),
  ('hangarc','en','Small side arc with raised legs in hang','Control rotation below the hips','Take an active overhand hang from an inspected reachable bar over a mat and lift both legs slightly forward.','Guide the long legs together a little to the right without turning the shoulders.','Return to centre, set feet down and restart to the left.','Keep the arc small','Master hanging leg raises first and avoid swinging','Bend both knees','Stop briefly in the centre'),
  ('pelviclift','de','Kleines Beckenrollen beim Knieheben im Hang','Den unteren Bauch beim Aufrollen anspannen','An einer geprüften erreichbaren Stange über einer Matte im aktiven Obergriff hängen und beide Knie bis Hüfthöhe heben.','Beim Ausatmen das Becken leicht zur Brust rollen, die Knie bleiben gebeugt.','Das Becken zurückführen, die Füße senken und sicher abstellen.','Die Schultern ruhig halten','Erst nach sicheren Kniezügen beginnen und nicht in die Umkehrlage rollen','Nur ein wenig die Knie anheben','Den Rückweg verlangsamen'),
  ('pelviclift','en','Small pelvic curl in a hanging knee raise','Engage the abdominals during a pelvic curl','Hang actively with an overhand grip on a checked reachable bar over a mat and lift both knees to hip level.','Exhale and curl the pelvis slightly towards the chest with knees bent.','Uncurl the pelvis, lower the feet and set them down securely.','Keep shoulders steady','Master hanging knee raises and never roll into inversion','Just lift the knees a little','Slow the return'),
  ('supportleg','de','Kurzes Beinheben im Barrenstütz','Die Hüfte im aufrechten Armstütz beugen','Auf geprüften niedrigen Holmen über einer Matte aufrecht stützen, die Füße knapp über dem Boden.','Beide Beine mit leicht gebeugten Knien ein kleines Stück nach vorn heben.','Die Beine zur Senkrechten zurückführen und beide Füße sicher aufstellen.','Die Schultern von den Ohren fernhalten','Erst nach stabilem Stütz und ohne Schwung beginnen','Eine Fußspitze am Boden lassen','Den kurzen Hub einen Atemzug halten'),
  ('supportleg','en','Short leg raise in parallel bar support','Flex the hips in upright arm support','Support yourself upright on inspected low parallel bars above a mat with feet just clear.','Raise both legs a small distance forward with soft knees.','Return the legs to vertical and plant both feet securely.','Keep shoulders away from the ears','Master steady support first and avoid swinging','Keep one toe grounded','Hold the short lift for one breath'),
  ('sidewall','de','Seitlicher Wandstütz als Vorbereitung zur Fahne','Den Rumpf gegen seitliches Abknicken stabilisieren','Seitlich vor einer festen Wand stehen und den rechten Unterarm auf Schulterhöhe senkrecht anlegen.','Die Füße zusammen etwas von der Wand wegsetzen und die rechte Schulter leicht zur Wand führen, der Körper bleibt lang.','Mit dem Unterarm zurückdrücken, aufrichten und zur anderen Seite drehen.','Schulter und Hüfte in einer Linie halten','Beide Füße tragen das Gewicht und bleiben am Boden','Näher an der Wand stehen','Den Seitstütz kurz halten'),
  ('sidewall','en','Side wall support for flag preparation','Resist side bending of the trunk','Stand side on to a solid wall and rest the right forearm vertically against it at shoulder height.','Step both feet together a little away from the wall and ease the right shoulder towards it with the body long.','Press away with the forearm, stand tall and turn to the other side.','Keep shoulder and hip aligned','Both feet bear weight and stay on the ground','Stand closer to the wall','Pause in side support'),
  ('frogrock','de','Froschstütz mit Bodenkontakt','Handdruck in der Hocke dosieren','Auf einer griffigen Matte in eine bequeme Hocke gehen und beide Hände zwischen den Knien fest aufsetzen.','Die Ellenbogen leicht beugen und das Gewicht ein wenig zu den Händen verlagern, die Zehen bleiben aufgesetzt.','Das Gewicht zurück auf die Füße verlagern und die Hände entlasten.','Die Finger spreizen','Nur bei belastbaren Handgelenken üben und nie beide Füße lösen','Aus dem Vierfüßlerstand vorlehnen','Den Handdruck kurz gleichmäßig halten'),
  ('frogrock','en','Grounded frog support','Control hand pressure in a squat','Squat comfortably on a grippy mat and plant both hands firmly between the knees.','Bend elbows a little and shift weight slightly towards the hands with toes still grounded.','Shift weight back onto the feet and unload the hands.','Spread the fingers','Require comfortable wrist loading and keep both feet grounded','Lean forward from all fours','Hold even palm pressure briefly'),
  ('tlean','de','Hüftbeuge mit seitlich geöffneten Armen','Die breite Armposition im Stand halten','Hüftbreit stehen, Knie locker lassen und die Arme seitlich bis Schulterhöhe öffnen.','Mit langem Rücken die Hüfte nach hinten führen und den Oberkörper wenig vorbeugen, beide Arme bleiben seitlich geöffnet.','Aus der Hüfte aufrichten und die Arme wieder absenken.','Die Schulterblätter ruhig führen','Freien Armraum prüfen und nur bei sicherem Stand vorbeugen','Die Arme tiefer halten','Die Vorneigung kurz halten'),
  ('tlean','en','Hip hinge with arms in a T','Maintain a wide arm position while standing','Stand hip-width apart with soft knees and open both arms sideways to shoulder height.','Send the hips back with a long spine and lean the torso slightly forward with arms still wide.','Stand tall from the hips and lower the arms.','Keep shoulder blades steady','Check arm clearance and hinge only from steady footing','Hold the arms lower','Pause in the hinge'),
  ('longlean','de','Vorverlagerung im langen Stütz mit geschlossenen Füßen','Die Schulterlast bei festem Fußkontakt kontrollieren','Auf einer griffigen Matte den hohen Stütz mit geschlossenen Füßen einnehmen, Hände unter den Schultern.','Den Körper als Einheit wenige Zentimeter nach vorn schieben und beide Fußspitzen auf der Matte lassen.','Zur Mitte zurückkehren und beide Knie absetzen.','Den Boden gleichmäßig wegdrücken','Nur nach sicherem Stütz mit kniender Vorverlagerung und ohne Handgelenkdruck üben','Die Knie ablegen','Die Rückkehr verlangsamen'),
  ('longlean','en','Feet-together planche lean with toe support','Control shoulder loading while maintaining toe contact','Take a high plank on a grippy mat with feet together and hands beneath shoulders.','Shift the body a few centimetres forward as a unit with both toes on the mat.','Return to centre and rest both knees down.','Press the ground away evenly','Master kneeling leans first and avoid wrist discomfort','Rest the knees down','Slow the return'),
  ('wallpike','de','Handstandvorbereitung mit den Händen an der Wand','Den Schulterwinkel mit festem Stand öffnen','Beide Handflächen auf Brusthöhe an eine feste Wand legen und die Füße einen Schritt zurücksetzen.','Die Hüften nach hinten führen und den Brustkorb zwischen den langen Armen leicht senken.','Die Knie etwas beugen, zur Wand treten und aufrichten.','Den Nacken lang lassen','Beide Füße bleiben auf dem Boden und der Kopf berührt die Wand nicht','Weniger weit zurücktreten','Einen ruhigen Atemzug halten'),
  ('wallpike','en','Handstand preparation with hands on a wall','Open the shoulder angle from stable footing','Set both palms on a solid wall at chest height and step back.','Send hips back and lower the chest gently between the long arms.','Soften the knees, step towards the wall and stand tall.','Keep the neck long','Keep feet grounded and head clear of the wall','Take a shorter step back','Hold for one easy breath'),
  ('pikebend','de','Kurzer Schulterdruck aus dem Kniestand mit hoher Hüfte','Den Druck über die Arme vor dem Handstandliegestütz steuern','Auf einer griffigen Matte aus dem Vierfüßlerstand die Hüfte nach hinten oben schieben und die Hände fest aufsetzen.','Bei aufliegenden Knien die Ellenbogen wenig beugen und den Kopf mit Abstand zur Matte zwischen die Hände führen.','Die Arme strecken und das Gesäß Richtung Fersen führen.','Die Unterarme nahezu senkrecht halten','Nur nach sicherem Schulterstütz und ohne Kopfkontakt üben','Die Ellenbogen gestreckt lassen','Die Beugung verlangsamen'),
  ('pikebend','en','Short kneeling pike press with hips high','Control arm loading before handstand push-ups','Start on all fours on a grippy mat, send hips back and up and plant palms firmly.','Keep knees grounded, bend elbows a little and guide the head between the hands well clear of the mat.','Press to long arms and ease hips towards the heels.','Keep forearms nearly upright','Master shoulder support first and avoid head contact','Keep elbows straight','Slow the bending phase'),
  ('kneelean','de','Vorverlagerung im knienden Stütz','Den Druck auf die Hände langsam erhöhen','Auf einer griffigen Matte im Kniestütz die Hände unter den Schultern aufsetzen und die Hüfte strecken.','Die Schultern nur wenig nach vorn verlagern, beide Knie und Hände bleiben fest auf der Matte.','Über die Hände zurückschieben und im Vierfüßlerstand pausieren.','Die Ellenbogen nicht überstrecken','Bei Druckschmerz in Händen oder Schultern sofort entlasten','Im Vierfüßlerstand bleiben','Vor dem Rückweg kurz halten'),
  ('kneelean','en','Kneeling planche lean','Increase hand pressure gradually','Take a kneeling plank on a grippy mat with hands beneath shoulders and hips extended.','Shift shoulders slightly forward with both knees and hands planted on the mat.','Press back through the hands and rest on all fours.','Avoid locking the elbows back','Unload immediately for pressure pain in hands or shoulders','Stay on all fours','Pause briefly before returning'),
  ('straddlesit','de','Einzelnes Beinheben im Grätschsitz mit Handstütz','Die Hüftbeugung vor dem Stalderstütz üben','Auf einer Matte mit mäßig geöffneten Beinen aufrecht sitzen und beide Handflächen vor der Hüfte aufsetzen.','Die Hände leicht in die Matte drücken und die rechte Ferse mit langem Bein kurz anheben.','Die Ferse ablegen, die Hände entlasten und die Seite wechseln.','Den Rücken lang halten','Das Gesäß bleibt auf der Matte und die Grätsche bequem','Das Knie leicht beugen','Die Ferse kurz in der Luft halten'),
  ('straddlesit','en','Single leg lift in supported straddle sit','Practise hip flexion for Stalder support','Sit upright on a mat with legs moderately apart and both palms planted in front of the hips.','Press hands lightly into the mat and raise the right heel briefly with a long leg.','Rest the heel down, unload hands and switch sides.','Keep the back long','Keep hips seated and use a comfortable straddle','Bend the knee a little','Pause with the heel raised'),
  ('widepress','de','Ringdruck im Grätschstand mit Bodenhilfe','Die Ringe neben dem Körper bei breitem Stand stabilisieren','Auf einer Matte mit breitem stabilem Stand zwei geprüfte niedrige Ringe neben den Hüften fassen.','Die Ringe nur wenig nach außen führen und leicht nach unten drücken, beide Füße tragen weiter das Gewicht.','Die Ringe zurück an die Hüften führen und erst dann lösen.','Die Schultern tief halten','Nur nach sicherem Ringstütz und ohne weites Öffnen der Arme üben','Die Ringe direkt neben den Hüften halten','Den Druck kurz gleichmäßig halten'),
  ('widepress','en','Grounded straddle ring press','Stabilise rings beside the body in a wide stance','Take a steady wide stance on a mat and grip two checked low rings beside the hips.','Guide rings just slightly outward and press gently down while both feet carry the weight.','Return rings beside the hips before letting go.','Keep shoulders low','Master ring support first and avoid a wide arm spread','Keep rings next to hips','Hold pressure evenly for a moment'),
  ('widelean','de','Vorverlagerung im Stütz mit breiten Füßen','Den Stütz mit geöffneter Beinstellung kontrollieren','Auf einer griffigen Matte im hohen Stütz die Füße breiter als die Hüften aufstellen.','Den Körper mit langen Armen wenig vorverlagern, die Fußspitzen bleiben breit aufgesetzt.','Zur Mitte zurückkehren und die Knie sanft ablegen.','Die Hüften auf gleicher Höhe halten','Nur nach sicherem Kniestütz und ohne Abheben der Füße üben','Die Knie ablegen','Die Vorverlagerung kurz halten'),
  ('widelean','en','Wide-foot planche lean with toe support','Control support with the feet spread','Take a high plank on a grippy mat with feet wider than hips.','Shift the body slightly forward with arms long and toes still planted wide.','Return to centre and gently rest the knees down.','Keep hips level','Master kneeling support and keep feet grounded','Rest the knees down','Pause briefly in the lean'),
  ('leanbend','de','Kurze Armbeuge im vorgeneigten Stütz','Den Handdruck beim Beugen der Arme halten','Auf einer griffigen Matte im hohen Stütz mit festen Fußspitzen die Schultern wenig vor die Hände schieben.','Die Ellenbogen nur wenig beugen und die Brust kontrolliert senken.','Gleichmäßig nach oben drücken, die Schultern zurückführen und beide Knie ablegen.','Den Körper in einer Linie führen','Nur nach sicherer Vorverlagerung und ohne Abheben der Füße üben','Die Knie durchgehend ablegen','Die kleine Beugung langsamer ausführen'),
  ('leanbend','en','Shallow forward-lean push-up','Maintain palm pressure while bending the arms','Start in high plank on a grippy mat with toes planted and shift shoulders slightly ahead of hands.','Bend elbows a little and lower the chest under control.','Press up evenly, move shoulders back and set both knees down.','Maintain a straight body line','Master the supported lean first and keep feet grounded','Leave both knees down','Slow the shallow bend'),
  ('chairraise','de','Gestrecktes Beinheben am Gerät mit Unterarmpolstern','Das Becken beim Beinheben am Gerät stabilisieren','Am geprüften Beinhebeständer im Studio auf die Trittflächen steigen, Rücken ans Polster lehnen, Unterarme auflegen und Griffe fassen.','Die Füße von den Tritten lösen und beide langen Beine ohne Schwung nur so weit anheben, wie der Rücken am Polster bleibt.','Die Beine langsam senken und vor dem Loslassen beide Füße wieder sicher auf die Tritte stellen.','Den Nacken lang lassen','Nur nach Einweisung und mit passenden Rücken- und Unterarmpolstern üben','Die Knie beugen und weniger hoch führen','Den Rückweg verlangsamen'),
  ('chairraise','en','Straight-leg raise at a padded captain’s chair','Stabilise the pelvis during a machine-supported leg raise','Step onto the checked gym station footrests, place the back against the pad, support both forearms on the pads and grip the handles.','Clear the steps and raise both long legs only as far as the back stays against the pad without swinging.','Lower slowly and plant both feet on the steps before releasing the handles.','Keep the neck long','Require equipment instruction and correctly fitted back and forearm pads','Bend knees and raise less','Slow the descent')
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
  surface_requirements=IF(p.code='chairraise','Standfestes Studiogerät mit sicherem Zugang.','Ebene trockene Fläche und sichere Abstände prüfen.'),
  weather_terrain=IF(p.code='chairraise','Nur im Studio.','Bei Nässe, schlechter Sicht oder Gegenverkehr aussetzen.'),
  outdoor_suitable=p.code<>'chairraise',updated_at=current_timestamp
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
  outdoor_variant=IF(c.code='chairraise',NULL,c.start_pose||' '||c.safety)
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
  CASE WHEN category='balance-agility' THEN 'balance-precision' WHEN kind='mobility' THEN 'mobility-coordination'
    WHEN list_contains(string_split(patterns,','),'hang') THEN 'grip-hang' WHEN code='ropehands' THEN 'grip-hang' WHEN category='ocr-skill' THEN 'pull-support' WHEN category='grip-rig' THEN 'pull-support'
    WHEN category='carry-lift' THEN 'carry-load' ELSE 'strength-conditioning' END,'primary' FROM import_proposals;
DELETE FROM exercise_equipment WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1
  FROM import_proposals p JOIN equipment q ON NOT q.archived AND list_contains(string_split(p.material,','),q.seed_key);
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1
  FROM import_proposals p JOIN equipment q ON NOT q.archived AND list_contains(string_split(p.material,','),q.seed_key);
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals WHERE code='chairraise');
INSERT OR IGNORE INTO exercise_tags (exercise_id,tag_id) SELECT id,'fitnessstudio' FROM import_proposals WHERE code='chairraise';
UPDATE exercise_environment_reviews v SET review_status='pending',replacement_equipment=p.material,
  reason='Outdoor-Aufbau, Altersgrenze, Material und Kapazität vor Ort prüfen.'
FROM import_proposals p WHERE v.review_status='catalog' AND v.exercise_id=p.id AND p.code<>'chairraise';
INSERT INTO exercise_source_references (exercise_id,provider,title,source_url,source_type,notes)
SELECT id,'OCRCraft',IF(code='chairraise','Studio · ','Outdoor · ')||title,'/exercises/'||id::VARCHAR||IF(code='chairraise','#gym-import','#outdoor-import'),'ai_assisted',
  'Vorschlag für eine Fachprüfung. Altersgrenze, Material, Technik und Aufsicht lokal bestätigen.'
FROM import_coaching WHERE locale='de';


UPDATE exercise_environment_reviews SET disposition='blocked',review_status='pending',replacement_equipment='',
  reason='Nur am Beinhebeständer mit Rücken- und Unterarmpolstern im Studio. Keine Outdoor-Umrüstung.'
WHERE review_status='catalog' AND reviewed_by IS NULL
  AND exercise_id IN (SELECT id FROM import_proposals WHERE code='chairraise');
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
  ('named/cedar/orbit-v1.png','212b7483652ab3f7bf3668cd232f2ded9e69e59b85656aca82907590109ef0a7',2172,724,'swing 360','3318','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ac2817d5-3aae-43e8-951a-7fed9a58570b

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Oberer Rücken / Upper Back

Movement patterns: Mobilisieren / Mobility, Rotieren / Rotate

German exercise reference
Name: Kleine Armkreise mit Rumpfdrehung
Summary: Arme und Oberkörper im Stand koordinieren
Purpose: Arme und Oberkörper im Stand koordinieren
Setup: Hüftbreit stehen und beide Arme locker nach vorn heben.
Starting position: Hüftbreit stehen und beide Arme locker nach vorn heben.
Ordered execution: 1. Hüftbreit stehen und beide Arme locker nach vorn heben.
2. Mit den Händen einen kleinen Kreis zeichnen und die Brust leicht nach rechts drehen.
3. Zur Mitte zurückkehren, Arme senken und danach links beginnen.
Finish and reset: Zur Mitte zurückkehren, Arme senken und danach links beginnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie locker lassen; Genug Platz für die Arme lassen und die Füße stehen lassen
Quality criteria: Die Knie locker lassen. Genug Platz für die Arme lassen und die Füße stehen lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie locker lassen. Nur die Hände kreisen lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Genug Platz für die Arme lassen und die Füße stehen lassen.
Prerequisites: Stoppsignal verstehen. Genug Platz für die Arme lassen und die Füße stehen lassen.
Fallback: Nur die Hände kreisen lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small arm circles with a trunk turn
Summary: Coordinate the arms and upper body in standing
Purpose: Coordinate the arms and upper body in standing
Setup: Stand hip-width apart and raise both arms loosely in front.
Starting position: Stand hip-width apart and raise both arms loosely in front.
Ordered execution: 1. Stand hip-width apart and raise both arms loosely in front.
2. Draw a small circle with the hands and turn the chest slightly to the right.
3. Return to centre, lower the arms and then start to the left.
Finish and reset: Return to centre, lower the arms and then start to the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knees soft; Allow room for the arms and keep both feet planted
Quality criteria: Keep the knees soft. Allow room for the arms and keep both feet planted.
Common mistakes and corrections: Control is lost. → Keep the knees soft. Circle the hands only.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Allow room for the arms and keep both feet planted.
Prerequisites: Understand the stop signal. Allow room for the arms and keep both feet planted.
Fallback: Circle the hands only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view. Tiny circular path of BOTH hands together ahead of chest. Feet planted.'),
  ('named/cedar/tapback-v1.png','3b0bd555185c6fa7d3718b721a5b77449f20af328cede5485b41bb82dbff6be8',2149,732,'single leg platform slide','0730','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 48d1bf13-f8fb-4421-b27b-bed230018531

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Mit Wandhilfe nach hinten tippen
Summary: Das Gewicht auf ein Bein verlagern
Purpose: Das Gewicht auf ein Bein verlagern
Setup: Seitlich an eine feste Wand stellen und mit einer Hand abstützen.
Starting position: Seitlich an eine feste Wand stellen und mit einer Hand abstützen.
Ordered execution: 1. Seitlich an eine feste Wand stellen und mit einer Hand abstützen.
2. Das Standbein leicht beugen und die freie Fußspitze einen kleinen Schritt hinter dem Körper aufsetzen.
3. Den Fuß wieder heranstellen und für die andere Seite umdrehen.
Finish and reset: Den Fuß wieder heranstellen und für die andere Seite umdrehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüften gerade halten; Den Fuß anheben und aufsetzen, ohne zu rutschen
Quality criteria: Die Hüften gerade halten. Den Fuß anheben und aufsetzen, ohne zu rutschen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüften gerade halten. Beide Hände an die Wand legen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Den Fuß anheben und aufsetzen, ohne zu rutschen.
Prerequisites: Stoppsignal verstehen. Den Fuß anheben und aufsetzen, ohne zu rutschen.
Fallback: Beide Hände an die Wand legen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported backward toe tap
Summary: Shift weight onto one leg
Purpose: Shift weight onto one leg
Setup: Stand beside a solid wall and rest one hand on it.
Starting position: Stand beside a solid wall and rest one hand on it.
Ordered execution: 1. Stand beside a solid wall and rest one hand on it.
2. Soften the standing knee and tap the free toes a short step behind you.
3. Bring the foot back and turn around for the other side.
Finish and reset: Bring the foot back and turn around for the other side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the hips square; Lift and place the foot without sliding
Quality criteria: Keep the hips square. Lift and place the foot without sliding.
Common mistakes and corrections: Control is lost. → Keep the hips square. Use both hands against the wall.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Lift and place the foot without sliding.
Prerequisites: Understand the stop signal. Lift and place the foot without sliding.
Fallback: Use both hands against the wall
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hand touching wall at all times. Back foot taps floor behind body.'),
  ('named/cedar/heelcurl-v1.png','36870523a26c97aeed5d4d50f288d098dc39ae4b333fee7c12300fe5eb5c2d99',2172,724,'inverse leg curl (bench support)','0496','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8d3a936b-0139-4460-99d4-aa8ee6b7f4e7

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Waden / Calves, secondary: Gesäß / Glutes

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Fersen einzeln in Bauchlage anheben
Summary: Die Knie abwechselnd beugen
Purpose: Die Knie abwechselnd beugen
Setup: Auf einer Matte auf den Bauch legen, Stirn auf die Hände und Beine lang ablegen.
Starting position: Auf einer Matte auf den Bauch legen, Stirn auf die Hände und Beine lang ablegen.
Ordered execution: 1. Auf einer Matte auf den Bauch legen, Stirn auf die Hände und Beine lang ablegen.
2. Das rechte Knie langsam beugen und die Ferse anheben, bis der Unterschenkel aufrecht steht.
3. Den Fuß weich ablegen und anschließend das andere Knie beugen.
Finish and reset: Den Fuß weich ablegen und anschließend das andere Knie beugen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberschenkel auf der Matte lassen; Die Ferse nur so weit führen, wie das Becken ruhig bleibt
Quality criteria: Die Oberschenkel auf der Matte lassen. Die Ferse nur so weit führen, wie das Becken ruhig bleibt.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberschenkel auf der Matte lassen. Das Knie weniger beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Ferse nur so weit führen, wie das Becken ruhig bleibt.
Prerequisites: Stoppsignal verstehen. Die Ferse nur so weit führen, wie das Becken ruhig bleibt.
Fallback: Das Knie weniger beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating prone heel lifts
Summary: Practise bending one knee at a time
Purpose: Practise bending one knee at a time
Setup: Lie face down on a mat with forehead on hands and legs long.
Starting position: Lie face down on a mat with forehead on hands and legs long.
Ordered execution: 1. Lie face down on a mat with forehead on hands and legs long.
2. Bend the right knee slowly and raise the heel until the shin is upright.
3. Set the foot down gently and then bend the other knee.
Finish and reset: Set the foot down gently and then bend the other knee.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both thighs on the mat; Stop the heel lift before the pelvis moves
Quality criteria: Keep both thighs on the mat. Stop the heel lift before the pelvis moves.
Common mistakes and corrections: Control is lost. → Keep both thighs on the mat. Bend the knee less.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Stop the heel lift before the pelvis moves.
Prerequisites: Understand the stop signal. Stop the heel lift before the pelvis moves.
Fallback: Bend the knee less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Rest forehead on hands throughout. Only one lower leg bends to vertical, other remains fully on mat.'),
  ('named/cedar/stepin-v1.png','1e4137c6646fd688b3da4d6fcc951a8e84732fbd93356ef900ba8d163ce7ea1d',2172,724,'bodyweight drop jump squat','3543','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8c4dbe72-9ebb-420b-8955-14923ecbe929

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Waden / Calves, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Kniebeuge / Squat, Gehen / Walk

German exercise reference
Name: Kleine Kniebeuge mit Schritt zur Mitte
Summary: Beugen und Zusammenführen der Füße trennen
Purpose: Beugen und Zusammenführen der Füße trennen
Setup: Mit etwas mehr als hüftbreitem Stand beginnen und beide Arme nach vorn halten.
Starting position: Mit etwas mehr als hüftbreitem Stand beginnen und beide Arme nach vorn halten.
Ordered execution: 1. Mit etwas mehr als hüftbreitem Stand beginnen und beide Arme nach vorn halten.
2. Die Hüfte wenig nach hinten senken und sich wieder aufrichten.
3. Im Stand den rechten Fuß zur Mitte setzen und danach wieder breit beginnen, diesmal mit links.
Finish and reset: Im Stand den rechten Fuß zur Mitte setzen und danach wieder breit beginnen, diesmal mit links.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Erst aufrichten, dann den Fuß bewegen; Ohne Sprung üben und die Füße nicht kreuzen
Quality criteria: Erst aufrichten, dann den Fuß bewegen. Ohne Sprung üben und die Füße nicht kreuzen.
Common mistakes and corrections: Kontrolle geht verloren. → Erst aufrichten, dann den Fuß bewegen. Nur einen Schritt zur Mitte machen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Sprung üben und die Füße nicht kreuzen.
Prerequisites: Stoppsignal verstehen. Ohne Sprung üben und die Füße nicht kreuzen.
Fallback: Nur einen Schritt zur Mitte machen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow squat with a step in
Summary: Separate the squat from bringing the feet together
Purpose: Separate the squat from bringing the feet together
Setup: Stand a little wider than hip width and reach both arms forward.
Starting position: Stand a little wider than hip width and reach both arms forward.
Ordered execution: 1. Stand a little wider than hip width and reach both arms forward.
2. Sit the hips back a short way and stand tall again.
3. Once upright step the right foot in and then reset wide to repeat on the left.
Finish and reset: Once upright step the right foot in and then reset wide to repeat on the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stand up before moving a foot; Keep it jump free and avoid crossing the feet
Quality criteria: Stand up before moving a foot. Keep it jump free and avoid crossing the feet.
Common mistakes and corrections: Control is lost. → Stand up before moving a foot. Just step in.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep it jump free and avoid crossing the feet.
Prerequisites: Understand the stop signal. Keep it jump free and avoid crossing the feet.
Fallback: Just step in
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Middle shallow squat, final upright narrow stance.'),
  ('named/cedar/splitstep-v1.png','e2d738dc96f612901fd933dca85b94f8102056e14870463bbc756a8630cee2bf',2172,724,'lunge with jump','3582','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4f6fa83c-2db0-4bad-9ec8-ce012ffe95ae

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Ausfallschritt mit Wechsel über den Stand
Summary: Das vordere Bein kontrolliert wechseln
Purpose: Das vordere Bein kontrolliert wechseln
Setup: Hüftbreit stehen und die Hände an die Hüften legen.
Starting position: Hüftbreit stehen und die Hände an die Hüften legen.
Ordered execution: 1. Hüftbreit stehen und die Hände an die Hüften legen.
2. Rechts einen kurzen Schritt vorgehen und beide Knie wenig beugen.
3. In den Stand zurückdrücken und erst dann den linken Fuß vorsetzen.
Finish and reset: In den Stand zurückdrücken und erst dann den linken Fuß vorsetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Zwei getrennte Fußspuren halten; Den Wechsel ohne Sprung erst im sicheren Stand beginnen
Quality criteria: Zwei getrennte Fußspuren halten. Den Wechsel ohne Sprung erst im sicheren Stand beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Zwei getrennte Fußspuren halten. Nur vortippen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Den Wechsel ohne Sprung erst im sicheren Stand beginnen.
Prerequisites: Stoppsignal verstehen. Den Wechsel ohne Sprung erst im sicheren Stand beginnen.
Fallback: Nur vortippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Step-through lunge with a standing reset
Summary: Change the leading leg with control
Purpose: Change the leading leg with control
Setup: Stand hip-width apart with hands on hips.
Starting position: Stand hip-width apart with hands on hips.
Ordered execution: 1. Stand hip-width apart with hands on hips.
2. Take a short step forward on the right and bend both knees slightly.
3. Push back to standing and only then step forward with the left foot.
Finish and reset: Push back to standing and only then step forward with the left foot.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep feet on two separate tracks; Switch without jumping and only from a steady stance
Quality criteria: Keep feet on two separate tracks. Switch without jumping and only from a steady stance.
Common mistakes and corrections: Control is lost. → Keep feet on two separate tracks. Tap forward only.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Switch without jumping and only from a steady stance.
Prerequisites: Understand the stop signal. Switch without jumping and only from a steady stance.
Fallback: Tap forward only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One forward lunge, no jumping.'),
  ('named/cedar/boxstick-v1.png','202a778a43a62f51e5bcd6605e9e93edf89f8320b1f2ef8aa8decb87e679cca8',2172,724,'box jump down with one leg stabilization','1374','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 59c801a0-449f-4df4-b7e5-d79b0743f6a9

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Waden / Calves, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Gehen / Walk

German exercise reference
Name: Aufsteigen mit kurzem Einbeinstand an der Wand
Summary: Den Einbeinstand nach dem Aufsteigen sichern
Purpose: Den Einbeinstand nach dem Aufsteigen sichern
Setup: Vor einer niedrigen rutschfesten Box seitlich an der Wand stehen, eine Hand anlegen und den rechten Fuß ganz auf die Box setzen.
Starting position: Vor einer niedrigen rutschfesten Box seitlich an der Wand stehen, eine Hand anlegen und den rechten Fuß ganz auf die Box setzen.
Ordered execution: 1. Vor einer niedrigen rutschfesten Box seitlich an der Wand stehen, eine Hand anlegen und den rechten Fuß ganz auf die Box setzen.
2. Über das rechte Bein aufsteigen und den linken Fuß dicht über der Box kurz halten.
3. Den linken Fuß nach hinten auf den Boden setzen und rechts absteigen, dann die Seite wechseln.
Finish and reset: Den linken Fuß nach hinten auf den Boden setzen und rechts absteigen, dann die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Standknie über dem Fuß führen; Erst sicher beidbeinig aufsteigen können und nie abspringen
Quality criteria: Das Standknie über dem Fuß führen. Erst sicher beidbeinig aufsteigen können und nie abspringen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Standknie über dem Fuß führen. Beide Füße auf der Box abstellen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst sicher beidbeinig aufsteigen können und nie abspringen.
Prerequisites: Stoppsignal verstehen. Erst sicher beidbeinig aufsteigen können und nie abspringen.
Fallback: Beide Füße auf der Box abstellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall-supported step-up to single-leg balance
Summary: Steady a single-leg stance after stepping up
Purpose: Steady a single-leg stance after stepping up
Setup: Stand beside a wall facing a low non-slip box, touch the wall and place the right foot fully on the box.
Starting position: Stand beside a wall facing a low non-slip box, touch the wall and place the right foot fully on the box.
Ordered execution: 1. Stand beside a wall facing a low non-slip box, touch the wall and place the right foot fully on the box.
2. Step up on the right leg and briefly hold the left foot just above the box.
3. Step back down with the left foot then the right and switch sides.
Finish and reset: Step back down with the left foot then the right and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track the standing knee over the foot; Master a two-foot finish first and never jump down
Quality criteria: Track the standing knee over the foot. Master a two-foot finish first and never jump down.
Common mistakes and corrections: Control is lost. → Track the standing knee over the foot. Set both feet on the box.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master a two-foot finish first and never jump down.
Prerequisites: Understand the stop signal. Master a two-foot finish first and never jump down.
Fallback: Set both feet on the box
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Very low step against wall, one hand always touches wall, middle one foot fully supported on step.'),
  ('named/cedar/sitone-v1.png','9680a2bf86b5c4434eaf1d8d4f5d9eb66a310eb8acd6ffaccaadba63b06b51ca',2172,724,'single leg squat (pistol) male','1759','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5fbeb799-e796-428c-a293-eec0406d3845

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Balancieren / Balance, Kniebeuge / Squat

German exercise reference
Name: Einbeinige Kniebeuge zur hohen Box mit Wandhilfe
Summary: Einbeinig bis zum Sitzkontakt bremsen
Purpose: Einbeinig bis zum Sitzkontakt bremsen
Setup: Vor einer hohen festen Box seitlich zur Wand stehen, eine Hand anlegen und den linken Fuß leicht vorheben.
Starting position: Vor einer hohen festen Box seitlich zur Wand stehen, eine Hand anlegen und den linken Fuß leicht vorheben.
Ordered execution: 1. Vor einer hohen festen Box seitlich zur Wand stehen, eine Hand anlegen und den linken Fuß leicht vorheben.
2. Das rechte Knie beugen und die Hüfte langsam bis zum Sitzkontakt nach hinten führen.
3. Beide Füße aufstellen, mit beiden Beinen aufstehen und die Seite wechseln.
Finish and reset: Beide Füße aufstellen, mit beiden Beinen aufstehen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die ganze rechte Sohle belasten; Nur bei sicherem Einbeinstand und mit stabiler Box üben
Quality criteria: Die ganze rechte Sohle belasten. Nur bei sicherem Einbeinstand und mit stabiler Box üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die ganze rechte Sohle belasten. Beide Füße durchgehend belasten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem Einbeinstand und mit stabiler Box üben.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem Einbeinstand und mit stabiler Box üben.
Fallback: Beide Füße durchgehend belasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported single-leg squat to a high box
Summary: Brake a single-leg descent to sitting
Purpose: Brake a single-leg descent to sitting
Setup: Stand in front of a high fixed box beside a wall, touch it with one hand and lift the left foot slightly forward.
Starting position: Stand in front of a high fixed box beside a wall, touch it with one hand and lift the left foot slightly forward.
Ordered execution: 1. Stand in front of a high fixed box beside a wall, touch it with one hand and lift the left foot slightly forward.
2. Bend the right knee and guide the hips back slowly until seated.
3. Plant both feet, stand on both legs and change sides.
Finish and reset: Plant both feet, stand on both legs and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Load the whole right foot; Require steady single-leg balance and a stable box
Quality criteria: Load the whole right foot. Require steady single-leg balance and a stable box.
Common mistakes and corrections: Control is lost. → Load the whole right foot. Keep both feet loaded throughout.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require steady single-leg balance and a stable box.
Prerequisites: Understand the stop signal. Require steady single-leg balance and a stable box.
Fallback: Keep both feet loaded throughout
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. High box behind hips, one hand on wall. Free foot forward.'),
  ('named/cedar/prone-v1.png','f518ec8eb224e971966001455697e216d495c59116802b255a903620ba836881',2172,724,'lower back curl','1352','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d5d46d67-bcdb-48a2-8b14-855a46ca3127

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Unterer Rücken / Lower Back, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kleines Brustheben mit Armen am Körper
Summary: Die Rückenstrecker in Bauchlage anspannen
Purpose: Die Rückenstrecker in Bauchlage anspannen
Setup: Auf einer Matte in Bauchlage die Arme neben dem Körper ablegen und nach unten schauen.
Starting position: Auf einer Matte in Bauchlage die Arme neben dem Körper ablegen und nach unten schauen.
Ordered execution: 1. Auf einer Matte in Bauchlage die Arme neben dem Körper ablegen und nach unten schauen.
2. Den Brustkorb beim Ausatmen nur wenig anheben, die Beine bleiben liegen.
3. Brust und Schultern ruhig ablegen und entspannen.
Finish and reset: Brust und Schultern ruhig ablegen und entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken in Verlängerung des Rückens halten; Bei Druck im unteren Rücken sofort ablegen
Quality criteria: Den Nacken in Verlängerung des Rückens halten. Bei Druck im unteren Rücken sofort ablegen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken in Verlängerung des Rückens halten. Nur die Schulterblätter leicht zusammenführen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Bei Druck im unteren Rücken sofort ablegen.
Prerequisites: Stoppsignal verstehen. Bei Druck im unteren Rücken sofort ablegen.
Fallback: Nur die Schulterblätter leicht zusammenführen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small prone chest lift with arms by the sides
Summary: Engage the back extensors while lying face down
Purpose: Engage the back extensors while lying face down
Setup: Lie face down on a mat, arms alongside the body and gaze down.
Starting position: Lie face down on a mat, arms alongside the body and gaze down.
Ordered execution: 1. Lie face down on a mat, arms alongside the body and gaze down.
2. Exhale and lift the chest just a little with legs resting on the mat.
3. Ease chest and shoulders down and relax.
Finish and reset: Ease chest and shoulders down and relax.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck in line with the back; Lower immediately if the lower back feels compressed
Quality criteria: Keep the neck in line with the back. Lower immediately if the lower back feels compressed.
Common mistakes and corrections: Control is lost. → Keep the neck in line with the back. Just draw shoulder blades slightly together.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Lower immediately if the lower back feels compressed.
Prerequisites: Understand the stop signal. Lower immediately if the lower back feels compressed.
Fallback: Just draw shoulder blades slightly together
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Profile, legs never lift, arms beside hips throughout.'),
  ('named/cedar/lowdog-v1.png','2de39f288febc65d80faa7a9f608b0388c3a4691fc76436cc83f04439e4c5feb',2172,724,'upward facing dog','01qpYSe','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a30f3b8b-fe81-4794-beb0-caa14e031a9a

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Unterer Rücken / Lower Back, secondary: Bauchmuskulatur / Abdominals, secondary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Mobilisieren / Mobility, Dehnen / Stretch

German exercise reference
Name: Vorbereitung zum aufschauenden Hund in Bauchlage
Summary: Die Brust mit sanfter Handhilfe öffnen
Purpose: Die Brust mit sanfter Handhilfe öffnen
Setup: Auf einer Matte in Bauchlage die Handflächen neben den unteren Rippen aufsetzen.
Starting position: Auf einer Matte in Bauchlage die Handflächen neben den unteren Rippen aufsetzen.
Ordered execution: 1. Auf einer Matte in Bauchlage die Handflächen neben den unteren Rippen aufsetzen.
2. Mit gebeugten Ellenbogen den Brustkorb leicht nach vorn und oben führen, Becken und Beine liegen auf.
3. Die Brust langsam ablegen und die Hände entspannen.
Finish and reset: Die Brust langsam ablegen und die Hände entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern von den Ohren fernhalten; Ohne Rückendruck und ohne Durchstrecken der Arme üben
Quality criteria: Die Schultern von den Ohren fernhalten. Ohne Rückendruck und ohne Durchstrecken der Arme üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern von den Ohren fernhalten. Nur den Brustkorb nach vorn verlängern.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Rückendruck und ohne Durchstrecken der Arme üben.
Prerequisites: Stoppsignal verstehen. Ohne Rückendruck und ohne Durchstrecken der Arme üben.
Fallback: Nur den Brustkorb nach vorn verlängern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Prone preparation for upward-facing dog
Summary: Open the chest with gentle hand support
Purpose: Open the chest with gentle hand support
Setup: Lie face down on a mat and place palms beside the lower ribs.
Starting position: Lie face down on a mat and place palms beside the lower ribs.
Ordered execution: 1. Lie face down on a mat and place palms beside the lower ribs.
2. With bent elbows guide the chest slightly forward and up while pelvis and legs rest on the mat.
3. Ease the chest down and relax the hands.
Finish and reset: Ease the chest down and relax the hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders away from the ears; Avoid pressure in the back and keep elbows soft
Quality criteria: Keep shoulders away from the ears. Avoid pressure in the back and keep elbows soft.
Common mistakes and corrections: Control is lost. → Keep shoulders away from the ears. Only lengthen the chest forward.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid pressure in the back and keep elbows soft.
Prerequisites: Understand the stop signal. Avoid pressure in the back and keep elbows soft.
Fallback: Only lengthen the chest forward
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Very shallow lift, bent elbows, hips on mat.'),
  ('named/cedar/hamrope-v1.png','252111ff4aba76e508b217d9ada090095310fd93d30499039cd8c03b9752b913',2172,724,'reclining big toe pose with rope','1582','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b0dd5ad2-2351-4560-ba44-aab87c183326

Category and type: mobility; mobility

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Seil / Rope (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Waden / Calves, secondary: Hüfte / Hips

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Beinrückseite in Rückenlage mit Seil dehnen
Summary: Die Oberschenkelrückseite sanft dehnen
Purpose: Die Oberschenkelrückseite sanft dehnen
Setup: Auf der Matte in Rückenlage das linke Bein anstellen, ein weiches Seil mittig unter die rechte Sohle legen und beide Enden locker fassen.
Starting position: Auf der Matte in Rückenlage das linke Bein anstellen, ein weiches Seil mittig unter die rechte Sohle legen und beide Enden locker fassen.
Ordered execution: 1. Auf der Matte in Rückenlage das linke Bein anstellen, ein weiches Seil mittig unter die rechte Sohle legen und beide Enden locker fassen.
2. Den rechten Oberschenkel anheben und das Knie nur bis zu einer leichten Dehnung strecken.
3. Das Knie beugen, den Fuß absetzen, das Seil lösen und die Seite wechseln.
Finish and reset: Das Knie beugen, den Fuß absetzen, das Seil lösen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf ablegen und ruhig atmen; Das Seil weder festbinden noch um Hände wickeln oder daran ziehen
Quality criteria: Den Kopf ablegen und ruhig atmen. Das Seil weder festbinden noch um Hände wickeln oder daran ziehen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf ablegen und ruhig atmen. Den Oberschenkel ohne Seil mit den Händen halten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Seil weder festbinden noch um Hände wickeln oder daran ziehen.
Prerequisites: Stoppsignal verstehen. Das Seil weder festbinden noch um Hände wickeln oder daran ziehen.
Fallback: Den Oberschenkel ohne Seil mit den Händen halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine hamstring stretch with a soft rope
Summary: Gently stretch the back of the thigh
Purpose: Gently stretch the back of the thigh
Setup: Lie on a mat with the left foot planted, centre a soft rope under the right sole and loosely hold both ends.
Starting position: Lie on a mat with the left foot planted, centre a soft rope under the right sole and loosely hold both ends.
Ordered execution: 1. Lie on a mat with the left foot planted, centre a soft rope under the right sole and loosely hold both ends.
2. Raise the right thigh and extend the knee only to a gentle stretch.
3. Bend the knee, set the foot down, remove the rope and change sides.
Finish and reset: Bend the knee, set the foot down, remove the rope and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the head and breathe calmly; Never tie the rope, wrap it around the hands or pull on it
Quality criteria: Rest the head and breathe calmly. Never tie the rope, wrap it around the hands or pull on it.
Common mistakes and corrections: Control is lost. → Rest the head and breathe calmly. Support the thigh with hands without the rope.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Never tie the rope, wrap it around the hands or pull on it.
Prerequisites: Understand the stop signal. Never tie the rope, wrap it around the hands or pull on it.
Fallback: Support the thigh with hands without the rope
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Soft rope passes under centre of raised foot, ends loosely held in hands.'),
  ('named/cedar/hipreach-v1.png','53c1416f052693e9214b648059ff6c3e8178e2ef781ebd9c13c1750caab60e11',2172,724,'reverse hyper on flat bench','1423','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a804500f-f54b-481f-b165-2ad8760a735d

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Ein Bein in Bauchlage nach hinten verlängern
Summary: Die Hüfte bei ruhigem Becken strecken
Purpose: Die Hüfte bei ruhigem Becken strecken
Setup: Auf einer Matte in Bauchlage die Stirn auf den Händen ablegen und beide Beine lang ausstrecken.
Starting position: Auf einer Matte in Bauchlage die Stirn auf den Händen ablegen und beide Beine lang ausstrecken.
Ordered execution: 1. Auf einer Matte in Bauchlage die Stirn auf den Händen ablegen und beide Beine lang ausstrecken.
2. Die rechte Ferse nach hinten schieben und den rechten Oberschenkel nur wenig von der Matte lösen.
3. Langsam ablegen und nach einer Pause links wiederholen.
Finish and reset: Langsam ablegen und nach einer Pause links wiederholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Beckenknochen gleichmäßig aufliegen lassen; Sobald sich der Rücken stärker wölbt, wieder ablegen
Quality criteria: Die Beckenknochen gleichmäßig aufliegen lassen. Sobald sich der Rücken stärker wölbt, wieder ablegen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Beckenknochen gleichmäßig aufliegen lassen. Nur die Ferse nach hinten schieben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Sobald sich der Rücken stärker wölbt, wieder ablegen.
Prerequisites: Stoppsignal verstehen. Sobald sich der Rücken stärker wölbt, wieder ablegen.
Fallback: Nur die Ferse nach hinten schieben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single prone leg reach
Summary: Extend one hip with a quiet pelvis
Purpose: Extend one hip with a quiet pelvis
Setup: Lie face down on a mat with forehead resting on hands and both legs extended.
Starting position: Lie face down on a mat with forehead resting on hands and both legs extended.
Ordered execution: 1. Lie face down on a mat with forehead resting on hands and both legs extended.
2. Reach the right heel back and lift the right thigh just clear of the mat.
3. Lower slowly and pause before repeating on the left.
Finish and reset: Lower slowly and pause before repeating on the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both front hip bones evenly grounded; Lower as soon as the back begins to arch further
Quality criteria: Keep both front hip bones evenly grounded. Lower as soon as the back begins to arch further.
Common mistakes and corrections: Control is lost. → Keep both front hip bones evenly grounded. Only reach back through the heel.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Lower as soon as the back begins to arch further.
Prerequisites: Understand the stop signal. Lower as soon as the back begins to arch further.
Fallback: Only reach back through the heel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Face down, forehead on hands. One long leg lifts just a little.'),
  ('named/cedar/heelwalk-v1.png','9af238bc029f8e1fd4cc7806ad5dd84ebc84fb6f3b6d3fbb2a08ab53d184d189',2172,724,'self assisted inverse leg curl (on floor)','0696','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d705361d-23ae-473a-90d7-e6332864939e

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Waden / Calves, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge, Gehen / Walk

German exercise reference
Name: Kleine Fersenschritte in der Beckenbrücke
Summary: Die hinteren Oberschenkel beim Heranholen der Fersen belasten
Purpose: Die hinteren Oberschenkel beim Heranholen der Fersen belasten
Setup: Auf einer griffigen Matte in Rückenlage beide Füße aufstellen und die Hüfte wenig anheben.
Starting position: Auf einer griffigen Matte in Rückenlage beide Füße aufstellen und die Hüfte wenig anheben.
Ordered execution: 1. Auf einer griffigen Matte in Rückenlage beide Füße aufstellen und die Hüfte wenig anheben.
2. Mit den Fersen nacheinander einen winzigen Schritt vom Gesäß weg und wieder zurück machen.
3. Beide Füße flach aufstellen und das Becken kontrolliert ablegen.
Finish and reset: Beide Füße flach aufstellen und das Becken kontrolliert ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken waagerecht halten; Erst nach sicherer Brücke und auf rutschfestem Boden üben
Quality criteria: Das Becken waagerecht halten. Erst nach sicherer Brücke und auf rutschfestem Boden üben.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken waagerecht halten. In der niedrigen Brücke bleiben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherer Brücke und auf rutschfestem Boden üben.
Prerequisites: Stoppsignal verstehen. Erst nach sicherer Brücke und auf rutschfestem Boden üben.
Fallback: In der niedrigen Brücke bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Tiny heel walks in a bridge
Summary: Load the hamstrings when bringing the heels back
Purpose: Load the hamstrings when bringing the heels back
Setup: Lie on a grippy mat with both feet planted and lift the hips a little.
Starting position: Lie on a grippy mat with both feet planted and lift the hips a little.
Ordered execution: 1. Lie on a grippy mat with both feet planted and lift the hips a little.
2. Take one tiny step away from the hips with each heel in turn and step back in.
3. Plant both feet flat and lower the pelvis with control.
Finish and reset: Plant both feet flat and lower the pelvis with control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis level; Practise only after a stable bridge and on a non-slip surface
Quality criteria: Keep the pelvis level. Practise only after a stable bridge and on a non-slip surface.
Common mistakes and corrections: Control is lost. → Keep the pelvis level. Hold a low bridge.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practise only after a stable bridge and on a non-slip surface.
Prerequisites: Understand the stop signal. Practise only after a stable bridge and on a non-slip surface.
Fallback: Hold a low bridge
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Shoulders on mat, middle show small heel step while pelvis stays lifted.'),
  ('named/cedar/wiper-v1.png','65437601e409d24aaa4e42c2c9b7806c44d8d613cb106185f3607f2cf6faa6cc',2172,724,'isometric wipers','0500','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0fd8e01e-563d-4d53-afb9-8caa0996750a

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüfte / Hips

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Kniewischer mit kurzem Halt
Summary: Kleine Drehungen mit der seitlichen Bauchmuskulatur bremsen
Purpose: Kleine Drehungen mit der seitlichen Bauchmuskulatur bremsen
Setup: Auf der Matte in Rückenlage die Arme seitlich ablegen und beide Beine mit gebeugten Knien anheben.
Starting position: Auf der Matte in Rückenlage die Arme seitlich ablegen und beide Beine mit gebeugten Knien anheben.
Ordered execution: 1. Auf der Matte in Rückenlage die Arme seitlich ablegen und beide Beine mit gebeugten Knien anheben.
2. Beide Knie zusammen wenig nach rechts führen und kurz halten.
3. Zur Mitte zurückkehren, Füße absetzen und anschließend links beginnen.
Finish and reset: Zur Mitte zurückkehren, Füße absetzen und anschließend links beginnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern gleichmäßig aufliegen lassen; Bei Zug im Rücken den Weg verkürzen und die Füße abstellen
Quality criteria: Die Schultern gleichmäßig aufliegen lassen. Bei Zug im Rücken den Weg verkürzen und die Füße abstellen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern gleichmäßig aufliegen lassen. Beide Füße am Boden lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Bei Zug im Rücken den Weg verkürzen und die Füße abstellen.
Prerequisites: Stoppsignal verstehen. Bei Zug im Rücken den Weg verkürzen und die Füße abstellen.
Fallback: Beide Füße am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent-knee wipers with a pause
Summary: Brake small rotations with the obliques
Purpose: Brake small rotations with the obliques
Setup: Lie on a mat with arms out to the sides and raise both legs with knees bent.
Starting position: Lie on a mat with arms out to the sides and raise both legs with knees bent.
Ordered execution: 1. Lie on a mat with arms out to the sides and raise both legs with knees bent.
2. Move both knees together slightly to the right and pause.
3. Return to centre, set feet down and then start to the left.
Finish and reset: Return to centre, set feet down and then start to the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both shoulders equally grounded; Shorten the range and plant feet if the back feels strained
Quality criteria: Keep both shoulders equally grounded. Shorten the range and plant feet if the back feels strained.
Common mistakes and corrections: Control is lost. → Keep both shoulders equally grounded. Keep both feet down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Shorten the range and plant feet if the back feels strained.
Prerequisites: Understand the stop signal. Shorten the range and plant feet if the back feels strained.
Fallback: Keep both feet down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Angled view from feet, both bent knees tilted together only slightly in the middle frame.'),
  ('named/cedar/legarc-v1.png','606edb2ed8d953477ae630253de7bbac432d2dc73d6a2ce18c6550d04c7295a8',2172,724,'twisted leg raise','2801','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 13e1ec11-eb94-414e-ae69-fff00199c752

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Ein Bein im kleinen Bogen zur Gegenseite führen
Summary: Die Drehung eines längeren Beinhebels kontrollieren
Purpose: Die Drehung eines längeren Beinhebels kontrollieren
Setup: In Rückenlage auf der Matte den linken Fuß aufstellen, beide Arme seitlich ablegen und das rechte Bein leicht gebeugt anheben.
Starting position: In Rückenlage auf der Matte den linken Fuß aufstellen, beide Arme seitlich ablegen und das rechte Bein leicht gebeugt anheben.
Ordered execution: 1. In Rückenlage auf der Matte den linken Fuß aufstellen, beide Arme seitlich ablegen und das rechte Bein leicht gebeugt anheben.
2. Den rechten Fuß in einem kleinen Bogen zur linken Seite führen, ohne die Schultern zu lösen.
3. Das Bein zur Mitte zurückführen und den Fuß vor dem Seitenwechsel abstellen.
Finish and reset: Das Bein zur Mitte zurückführen und den Fuß vor dem Seitenwechsel abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Bogen klein halten; Erst nach sicheren Kniewischern und ohne Schwung üben
Quality criteria: Den Bogen klein halten. Erst nach sicheren Kniewischern und ohne Schwung üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Bogen klein halten. Das angehobene Knie stärker beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicheren Kniewischern und ohne Schwung üben.
Prerequisites: Stoppsignal verstehen. Erst nach sicheren Kniewischern und ohne Schwung üben.
Fallback: Das angehobene Knie stärker beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single raised leg across the midline
Summary: Control rotation with a longer leg lever
Purpose: Control rotation with a longer leg lever
Setup: Lie on a mat, plant the left foot, rest arms out to the sides and raise the right leg with knee soft.
Starting position: Lie on a mat, plant the left foot, rest arms out to the sides and raise the right leg with knee soft.
Ordered execution: 1. Lie on a mat, plant the left foot, rest arms out to the sides and raise the right leg with knee soft.
2. Move the right foot in a small arc to the left without lifting either shoulder.
3. Bring the leg back to centre and set the foot down before switching.
Finish and reset: Bring the leg back to centre and set the foot down before switching.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the arc small; Master bent-knee wipers first and avoid momentum
Quality criteria: Keep the arc small. Master bent-knee wipers first and avoid momentum.
Common mistakes and corrections: Control is lost. → Keep the arc small. Bend the lifted knee further.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master bent-knee wipers first and avoid momentum.
Prerequisites: Understand the stop signal. Master bent-knee wipers first and avoid momentum.
Fallback: Bend the lifted knee further
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Only one leg raised, other foot planted at all times.'),
  ('named/cedar/legpair-v1.png','06026d5d2897f21b8758cb26feb4f55388de2f85d497e66cdb8563438f8830e8',2172,724,'lying leg raise flat bench','0620','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b4f7f968-7d38-495e-915f-f35edd2108a8

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Beide Beine in Rückenlage kurz absenken
Summary: Das Becken beim Absenken beider Beine stabilisieren
Purpose: Das Becken beim Absenken beider Beine stabilisieren
Setup: Auf der Matte in Rückenlage die Beine nacheinander anheben und beide Knie locker strecken, Arme neben dem Körper.
Starting position: Auf der Matte in Rückenlage die Beine nacheinander anheben und beide Knie locker strecken, Arme neben dem Körper.
Ordered execution: 1. Auf der Matte in Rückenlage die Beine nacheinander anheben und beide Knie locker strecken, Arme neben dem Körper.
2. Beide Beine zusammen aus der Senkrechten ein kleines Stück absenken.
3. Zur Senkrechten zurückführen, Knie beugen und die Füße einzeln abstellen.
Finish and reset: Zur Senkrechten zurückführen, Knie beugen und die Füße einzeln abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf auf der Matte lassen; Bei zunehmendem Hohlkreuz sofort die Knie beugen und abstellen
Quality criteria: Den Kopf auf der Matte lassen. Bei zunehmendem Hohlkreuz sofort die Knie beugen und abstellen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf auf der Matte lassen. Ein Bein am Boden lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Bei zunehmendem Hohlkreuz sofort die Knie beugen und abstellen.
Prerequisites: Stoppsignal verstehen. Bei zunehmendem Hohlkreuz sofort die Knie beugen und abstellen.
Fallback: Ein Bein am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short double leg lowering on the back
Summary: Stabilise the pelvis while lowering both legs
Purpose: Stabilise the pelvis while lowering both legs
Setup: Lie on a mat, raise one leg at a time and straighten both knees gently with arms at the sides.
Starting position: Lie on a mat, raise one leg at a time and straighten both knees gently with arms at the sides.
Ordered execution: 1. Lie on a mat, raise one leg at a time and straighten both knees gently with arms at the sides.
2. Lower both legs together just a short way from vertical.
3. Return to vertical, bend knees and plant one foot at a time.
Finish and reset: Return to vertical, bend knees and plant one foot at a time.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the head on the mat; Bend the knees and set the feet down if the back starts arching further
Quality criteria: Rest the head on the mat. Bend the knees and set the feet down if the back starts arching further.
Common mistakes and corrections: Control is lost. → Rest the head on the mat. Keep one foot down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Bend the knees and set the feet down if the back starts arching further.
Prerequisites: Understand the stop signal. Bend the knees and set the feet down if the back starts arching further.
Fallback: Keep one foot down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Two long legs almost vertical, then slightly diagonal, then knees bent.'),
  ('named/cedar/kneedraw-v2.png','9ab855651a3537e602f72f0171bd71d670645855d7eade2e2ea8cb4662fadc6e',2172,724,'self assisted inverse leg curl','0697','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1948686f-1dbe-4a94-bc79-5b8c0448d311

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Knie aus der Langlage heranziehen
Summary: Den Wechsel zwischen langen und gebeugten Beinen steuern
Purpose: Den Wechsel zwischen langen und gebeugten Beinen steuern
Setup: Auf der Matte in Rückenlage Beine lang und Arme neben dem Körper ablegen.
Starting position: Auf der Matte in Rückenlage Beine lang und Arme neben dem Körper ablegen.
Ordered execution: 1. Auf der Matte in Rückenlage Beine lang und Arme neben dem Körper ablegen.
2. Die Fersen zum Gesäß führen und beide Knie bis über die Hüften heben.
3. Füße nacheinander abstellen und die Beine am Boden wieder lang machen.
Finish and reset: Füße nacheinander abstellen und die Beine am Boden wieder lang machen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken aufliegen lassen; Nur vom Boden aus beginnen und die Beine nicht frei nach vorn absenken
Quality criteria: Das Becken aufliegen lassen. Nur vom Boden aus beginnen und die Beine nicht frei nach vorn absenken.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken aufliegen lassen. Ein Knie nach dem anderen anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur vom Boden aus beginnen und die Beine nicht frei nach vorn absenken.
Prerequisites: Stoppsignal verstehen. Nur vom Boden aus beginnen und die Beine nicht frei nach vorn absenken.
Fallback: Ein Knie nach dem anderen anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Knee draw from long lying
Summary: Control the change between long and bent legs
Purpose: Control the change between long and bent legs
Setup: Lie on a mat with legs long and arms by the sides.
Starting position: Lie on a mat with legs long and arms by the sides.
Ordered execution: 1. Lie on a mat with legs long and arms by the sides.
2. Draw the heels in and lift both knees until they are over the hips.
3. Plant one foot at a time and lengthen the legs again along the floor.
Finish and reset: Plant one foot at a time and lengthen the legs again along the floor.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis grounded; Start on the ground and avoid lowering extended legs through the air
Quality criteria: Keep the pelvis grounded. Start on the ground and avoid lowering extended legs through the air.
Common mistakes and corrections: Control is lost. → Keep the pelvis grounded. Raise one knee at a time.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Start on the ground and avoid lowering extended legs through the air.
Prerequisites: Understand the stop signal. Start on the ground and avoid lowering extended legs through the air.
Fallback: Raise one knee at a time
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view with legs resting flat first and last, middle knees drawn in. Critical correction for panel 2: BOTH shoes are suspended in the air with a clear gap equal to one shin length above mat. Thighs vertical and shins horizontal in tabletop position, feet absolutely not grounded in middle panel.'),
  ('named/cedar/seattuck-v1.png','4793cc64bb09809399247408310d0145eed411fe4d6365ade2bec158e1a6a995',2169,725,'slow leg pull in flat bench','0570','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2ed31fe5-f55c-490d-b3f3-66a4608620fe

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Langsamer Kniezug auf der Box
Summary: Den Rumpf im Sitz gegen das Zurückkippen stabilisieren
Purpose: Den Rumpf im Sitz gegen das Zurückkippen stabilisieren
Setup: Auf einer festen niedrigen Box sitzen, beide Hände seitlich aufstützen und die Fersen vor dem Körper aufstellen.
Starting position: Auf einer festen niedrigen Box sitzen, beide Hände seitlich aufstützen und die Fersen vor dem Körper aufstellen.
Ordered execution: 1. Auf einer festen niedrigen Box sitzen, beide Hände seitlich aufstützen und die Fersen vor dem Körper aufstellen.
2. Beide Knie langsam zum Oberkörper führen und die Füße nur wenig anheben.
3. Die Fersen langsam nach vorn führen, absetzen und aufrecht sitzen.
Finish and reset: Die Fersen langsam nach vorn führen, absetzen und aufrecht sitzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Brust angehoben lassen; Beide Hände fest auflegen und bei Kippen der Box abbrechen
Quality criteria: Die Brust angehoben lassen. Beide Hände fest auflegen und bei Kippen der Box abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Brust angehoben lassen. Nur ein Knie heranziehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Hände fest auflegen und bei Kippen der Box abbrechen.
Prerequisites: Stoppsignal verstehen. Beide Hände fest auflegen und bei Kippen der Box abbrechen.
Fallback: Nur ein Knie heranziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Slow seated knee tuck on a box
Summary: Stabilise the torso against tipping back
Purpose: Stabilise the torso against tipping back
Setup: Sit on a solid low box, hands supporting at the sides and heels on the ground in front.
Starting position: Sit on a solid low box, hands supporting at the sides and heels on the ground in front.
Ordered execution: 1. Sit on a solid low box, hands supporting at the sides and heels on the ground in front.
2. Draw both knees slowly towards the trunk and lift the feet just slightly.
3. Reach the heels forward slowly, set them down and sit tall.
Finish and reset: Reach the heels forward slowly, set them down and sit tall.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest lifted; Keep both hands planted and stop if the box tilts
Quality criteria: Keep the chest lifted. Keep both hands planted and stop if the box tilts.
Common mistakes and corrections: Control is lost. → Keep the chest lifted. Draw in just one knee.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both hands planted and stop if the box tilts.
Prerequisites: Understand the stop signal. Keep both hands planted and stop if the box tilts.
Fallback: Draw in just one knee
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hands beside hips on the box and feet clearly raised in middle.'),
  ('named/cedar/vhold-v1.png','53c780e410126cc65f0e468a82d749776adf554624c6728dd81f792021c52ab5',2149,732,'v-sit on floor','3420','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9d130985-ca27-4648-bd45-400f6681e2cc

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Core / Core, secondary: Bauchmuskulatur / Abdominals, secondary: Hüftbeuger / Hip Flexors, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: V-Sitz mit gebeugten Knien
Summary: Das Gleichgewicht auf den Sitzbeinhöckern halten
Purpose: Das Gleichgewicht auf den Sitzbeinhöckern halten
Setup: Auf der Matte mit gebeugten Knien sitzen, Füße aufstellen und die Hände neben den Hüften abstützen.
Starting position: Auf der Matte mit gebeugten Knien sitzen, Füße aufstellen und die Hände neben den Hüften abstützen.
Ordered execution: 1. Auf der Matte mit gebeugten Knien sitzen, Füße aufstellen und die Hände neben den Hüften abstützen.
2. Mit langem Rücken leicht zurücklehnen und beide Füße knapp anheben, bis die Schienbeine annähernd waagerecht sind.
3. Die Füße weich aufstellen und aufrecht sitzen.
Finish and reset: Die Füße weich aufstellen und aufrecht sitzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Brustkorb angehoben lassen; Nur bei ruhigem Rücken und mit Handstütz üben
Quality criteria: Den Brustkorb angehoben lassen. Nur bei ruhigem Rücken und mit Handstütz üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Brustkorb angehoben lassen. Eine Ferse aufliegen lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei ruhigem Rücken und mit Handstütz üben.
Prerequisites: Stoppsignal verstehen. Nur bei ruhigem Rücken und mit Handstütz üben.
Fallback: Eine Ferse aufliegen lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent-knee V-sit
Summary: Balance on the sitting bones
Purpose: Balance on the sitting bones
Setup: Sit on a mat with knees bent, feet grounded and hands supporting beside the hips.
Starting position: Sit on a mat with knees bent, feet grounded and hands supporting beside the hips.
Ordered execution: 1. Sit on a mat with knees bent, feet grounded and hands supporting beside the hips.
2. Lean back slightly with a long spine and lift the feet until the shins are nearly horizontal.
3. Set the feet down gently and sit upright.
Finish and reset: Set the feet down gently and sit upright.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest lifted; Maintain hand support and a steady back
Quality criteria: Keep the chest lifted. Maintain hand support and a steady back.
Common mistakes and corrections: Control is lost. → Keep the chest lifted. Leave one heel down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Maintain hand support and a steady back.
Prerequisites: Understand the stop signal. Maintain hand support and a steady back.
Fallback: Leave one heel down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Bent knees, both palms on floor throughout.'),
  ('named/cedar/wallarm-v1.png','6af7ace6831a43585d0884c36c8ff4749a2675a710a4bcff1152a925287c7e51',2172,724,'triceps press','0816','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0f848bf6-888b-4ac0-9dff-f398c47cc784

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Unterarme an der Wand wegdrücken
Summary: Die Ellenbogen gegen leichten Widerstand strecken
Purpose: Die Ellenbogen gegen leichten Widerstand strecken
Setup: Nah vor einer festen Wand stehen und beide Handflächen auf Augenhöhe anlegen.
Starting position: Nah vor einer festen Wand stehen und beide Handflächen auf Augenhöhe anlegen.
Ordered execution: 1. Nah vor einer festen Wand stehen und beide Handflächen auf Augenhöhe anlegen.
2. Die Ellenbogen beugen und die Unterarme behutsam an die Wand führen.
3. Die Hände fest an der Wand lassen und die Ellenbogen zum Stand strecken.
Finish and reset: Die Hände fest an der Wand lassen und die Ellenbogen zum Stand strecken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen auf Schulterbreite lassen; Das Gesicht bleibt frei von der Wand und die Füße stehen rutschfest
Quality criteria: Die Ellenbogen auf Schulterbreite lassen. Das Gesicht bleibt frei von der Wand und die Füße stehen rutschfest.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen auf Schulterbreite lassen. Noch näher zur Wand treten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Gesicht bleibt frei von der Wand und die Füße stehen rutschfest.
Prerequisites: Stoppsignal verstehen. Das Gesicht bleibt frei von der Wand und die Füße stehen rutschfest.
Fallback: Noch näher zur Wand treten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall forearm press-away
Summary: Straighten the elbows against light resistance
Purpose: Straighten the elbows against light resistance
Setup: Stand close to a solid wall and place both palms against it at eye height.
Starting position: Stand close to a solid wall and place both palms against it at eye height.
Ordered execution: 1. Stand close to a solid wall and place both palms against it at eye height.
2. Bend the elbows and bring both forearms gently to the wall.
3. Keep the hands planted and extend the elbows to stand tall.
Finish and reset: Keep the hands planted and extend the elbows to stand tall.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbows shoulder-width apart; Keep the face clear of the wall and feet secure
Quality criteria: Keep elbows shoulder-width apart. Keep the face clear of the wall and feet secure.
Common mistakes and corrections: Control is lost. → Keep elbows shoulder-width apart. Step closer to the wall.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep the face clear of the wall and feet secure.
Prerequisites: Understand the stop signal. Keep the face clear of the wall and feet secure.
Fallback: Step closer to the wall
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view, palms at eye height against vertical wall, elbows touch wall in centre.'),
  ('named/cedar/thighcurl-v1.png','72e40857385cd95f733e5ee85d608bbe4c03d7bcc9d71283706f6a97fc8b7513',2172,724,'biceps leg concentration curl','1770','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ba8c6c14-8eee-40eb-8eea-f107ab5ec560

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Einarmiger Konzentrationscurl auf der Box
Summary: Den Ellenbogen bei abgestütztem Oberarm beugen
Purpose: Den Ellenbogen bei abgestütztem Oberarm beugen
Setup: Auf einer festen Box breit sitzen, eine leichte Kurzhantel rechts halten und den rechten Oberarm innen am Oberschenkel abstützen.
Starting position: Auf einer festen Box breit sitzen, eine leichte Kurzhantel rechts halten und den rechten Oberarm innen am Oberschenkel abstützen.
Ordered execution: 1. Auf einer festen Box breit sitzen, eine leichte Kurzhantel rechts halten und den rechten Oberarm innen am Oberschenkel abstützen.
2. Mit der Handfläche nach oben den Ellenbogen beugen und die Hantel ruhig zur Schulter führen.
3. Langsam absenken, die Hantel sicher ablegen und die Seite wechseln.
Finish and reset: Langsam absenken, die Hantel sicher ablegen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Handgelenk gerade halten; Nur mit sicherem Griff und ohne Schwung aus dem Rücken üben
Quality criteria: Das Handgelenk gerade halten. Nur mit sicherem Griff und ohne Schwung aus dem Rücken üben.
Common mistakes and corrections: Kontrolle geht verloren. → Das Handgelenk gerade halten. Ohne Hantel beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit sicherem Griff und ohne Schwung aus dem Rücken üben.
Prerequisites: Stoppsignal verstehen. Nur mit sicherem Griff und ohne Schwung aus dem Rücken üben.
Fallback: Ohne Hantel beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm concentration curl on a box
Summary: Bend the elbow with the upper arm supported
Purpose: Bend the elbow with the upper arm supported
Setup: Sit wide on a firm box with one light dumbbell in the right hand and the upper arm supported against the inner thigh.
Starting position: Sit wide on a firm box with one light dumbbell in the right hand and the upper arm supported against the inner thigh.
Ordered execution: 1. Sit wide on a firm box with one light dumbbell in the right hand and the upper arm supported against the inner thigh.
2. With palm facing up bend the elbow and bring the weight smoothly towards the shoulder.
3. Lower slowly, put the weight down securely and switch sides.
Finish and reset: Lower slowly, put the weight down securely and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the wrist straight; Require a secure grip and avoid swinging the trunk
Quality criteria: Keep the wrist straight. Require a secure grip and avoid swinging the trunk.
Common mistakes and corrections: Control is lost. → Keep the wrist straight. Bend without the weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a secure grip and avoid swinging the trunk.
Prerequisites: Understand the stop signal. Require a secure grip and avoid swinging the trunk.
Fallback: Bend without the weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Single small dumbbell held in right hand, upper arm supported on thigh.'),
  ('named/cedar/kneereset-v1.png','0f06ab33ead27b5c493dc1da19c0a28d5bccf23fe6c40c803ca0e94a9104aa9e',2172,724,'drop push up','1275','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4844862e-c21c-4ccd-8527-7de25b4935f2

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Liegestütz mit ruhigem Kniewechsel unten
Summary: Den Abstieg im langen Stütz kontrollieren
Purpose: Den Abstieg im langen Stütz kontrollieren
Setup: Auf einer griffigen Matte im hohen Stütz die Hände unter den Schultern aufsetzen.
Starting position: Auf einer griffigen Matte im hohen Stütz die Hände unter den Schultern aufsetzen.
Ordered execution: 1. Auf einer griffigen Matte im hohen Stütz die Hände unter den Schultern aufsetzen.
2. Die Ellenbogen wenig beugen und beide Knie sanft auf die Matte setzen.
3. Mit abgelegten Knien hochdrücken und die Hände entlasten.
Finish and reset: Mit abgelegten Knien hochdrücken und die Hände entlasten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Brust und Becken gemeinsam bewegen; Erst mit sicherem Stütz beginnen und die Knie nie fallen lassen
Quality criteria: Brust und Becken gemeinsam bewegen. Erst mit sicherem Stütz beginnen und die Knie nie fallen lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Brust und Becken gemeinsam bewegen. Von Anfang an auf den Knien stützen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst mit sicherem Stütz beginnen und die Knie nie fallen lassen.
Prerequisites: Stoppsignal verstehen. Erst mit sicherem Stütz beginnen und die Knie nie fallen lassen.
Fallback: Von Anfang an auf den Knien stützen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Push-up with a gentle knee reset
Summary: Control the descent in a full plank
Purpose: Control the descent in a full plank
Setup: Start in high plank on a grippy mat with hands beneath shoulders.
Starting position: Start in high plank on a grippy mat with hands beneath shoulders.
Ordered execution: 1. Start in high plank on a grippy mat with hands beneath shoulders.
2. Bend elbows a little and set both knees gently on the mat.
3. Press up with knees resting and take the weight off the hands.
Finish and reset: Press up with knees resting and take the weight off the hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Move chest and pelvis together; Master plank first and never drop onto the knees
Quality criteria: Move chest and pelvis together. Master plank first and never drop onto the knees.
Common mistakes and corrections: Control is lost. → Move chest and pelvis together. Start on both knees.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master plank first and never drop onto the knees.
Prerequisites: Understand the stop signal. Master plank first and never drop onto the knees.
Fallback: Start on both knees
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Knees go onto mat in middle and stay on mat last.'),
  ('named/cedar/wallclap-v1.png','f08979366aee206b0ed84aae049254932df79a7192a33aa58e647b10fc9cd83c',2172,724,'clap push up','1273','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a0e71e37-ca1f-4cff-9b0e-4b2aed1c61d5

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Wandliegestütz mit Klatschen im Stand
Summary: Druck und Handkoordination zeitlich trennen
Purpose: Druck und Handkoordination zeitlich trennen
Setup: Nah vor einer Wand die Hände auf Brusthöhe anlegen, beide Füße fest aufstellen.
Starting position: Nah vor einer Wand die Hände auf Brusthöhe anlegen, beide Füße fest aufstellen.
Ordered execution: 1. Nah vor einer Wand die Hände auf Brusthöhe anlegen, beide Füße fest aufstellen.
2. Einen kleinen Wandliegestütz ausführen und sich mit beiden Händen vollständig in den Stand drücken.
3. Erst im freien sicheren Stand die Hände lösen und einmal vor der Brust klatschen.
Finish and reset: Erst im freien sicheren Stand die Hände lösen und einmal vor der Brust klatschen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße ruhig stehen lassen; Nur aufrecht und ohne Gewicht auf den Händen klatschen
Quality criteria: Die Füße ruhig stehen lassen. Nur aufrecht und ohne Gewicht auf den Händen klatschen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße ruhig stehen lassen. Nach dem Aufrichten die Arme senken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur aufrecht und ohne Gewicht auf den Händen klatschen.
Prerequisites: Stoppsignal verstehen. Nur aufrecht und ohne Gewicht auf den Händen klatschen.
Fallback: Nach dem Aufrichten die Arme senken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall push-up with a standing clap
Summary: Separate pressing from hand coordination
Purpose: Separate pressing from hand coordination
Setup: Stand close to a wall with hands at chest height and both feet secure.
Starting position: Stand close to a wall with hands at chest height and both feet secure.
Ordered execution: 1. Stand close to a wall with hands at chest height and both feet secure.
2. Perform a small wall push-up and press with both hands all the way back to standing.
3. Only once balanced upright release both hands and clap once in front of the chest.
Finish and reset: Only once balanced upright release both hands and clap once in front of the chest.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the feet still; Clap only when upright with no weight through the hands
Quality criteria: Keep the feet still. Clap only when upright with no weight through the hands.
Common mistakes and corrections: Control is lost. → Keep the feet still. Lower the arms after standing.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Clap only when upright with no weight through the hands.
Prerequisites: Understand the stop signal. Clap only when upright with no weight through the hands.
Fallback: Lower the arms after standing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Clap ONLY in final frame fully upright without touching wall.'),
  ('named/cedar/boxpress-v1.png','bc3bb2aea0e4936cbdd0db933089cea9b3badabb23f472c044c4d1833d4a9bec',2149,732,'incline push up depth jump','0492','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4bf4863d-7fc4-4197-8648-fce5fae63700

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Zügiger Druck an der hohen Box mit Handkontakt
Summary: Zügiges Drücken ohne Flugphase üben
Purpose: Zügiges Drücken ohne Flugphase üben
Setup: Beide Hände auf einer festen hohen Box aufsetzen und einen stabilen Schrägstütz einnehmen.
Starting position: Beide Hände auf einer festen hohen Box aufsetzen und einen stabilen Schrägstütz einnehmen.
Ordered execution: 1. Beide Hände auf einer festen hohen Box aufsetzen und einen stabilen Schrägstütz einnehmen.
2. Die Ellenbogen kontrolliert wenig beugen und den Körper als Einheit zur Box senken.
3. Zügig zum langen Stütz drücken und beide Hände auf der Box lassen.
Finish and reset: Zügig zum langen Stütz drücken und beide Hände auf der Box lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Körperlinie halten; Nur nach sicherem Schrägstütz üben und nie von der Box abfedern
Quality criteria: Die Körperlinie halten. Nur nach sicherem Schrägstütz üben und nie von der Box abfedern.
Common mistakes and corrections: Kontrolle geht verloren. → Die Körperlinie halten. Langsam an der Wand drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Schrägstütz üben und nie von der Box abfedern.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Schrägstütz üben und nie von der Box abfedern.
Fallback: Langsam an der Wand drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Brisk incline press with continuous hand contact
Summary: Practise a brisk press without a flight phase
Purpose: Practise a brisk press without a flight phase
Setup: Place both hands on a fixed high box and establish a steady incline plank.
Starting position: Place both hands on a fixed high box and establish a steady incline plank.
Ordered execution: 1. Place both hands on a fixed high box and establish a steady incline plank.
2. Bend the elbows slightly under control and lower the body as a unit towards the box.
3. Press briskly to long arms with both hands still on the box.
Finish and reset: Press briskly to long arms with both hands still on the box.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain a straight body line; Master incline support first and never bounce off the box
Quality criteria: Maintain a straight body line. Master incline support first and never bounce off the box.
Common mistakes and corrections: Control is lost. → Maintain a straight body line. Press slowly at a wall.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master incline support first and never bounce off the box.
Prerequisites: Understand the stop signal. Master incline support first and never bounce off the box.
Fallback: Press slowly at a wall
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hands always ON box. Feet on ground.'),
  ('named/cedar/fastpress-v1.png','1bd36265e2daaa9b966f467be7e7481fd2d114eaf6e89953f59056a9b58b29ba',2172,724,'plyo push up','1306','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9c5ef222-b128-4199-b0f4-8331cc71e22a

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Bodenliegestütz mit zügigem Hochdrücken
Summary: Die Druckgeschwindigkeit bei festem Handkontakt wechseln
Purpose: Die Druckgeschwindigkeit bei festem Handkontakt wechseln
Setup: Im hohen Stütz auf griffigem Boden Hände etwas weiter als schulterbreit aufsetzen.
Starting position: Im hohen Stütz auf griffigem Boden Hände etwas weiter als schulterbreit aufsetzen.
Ordered execution: 1. Im hohen Stütz auf griffigem Boden Hände etwas weiter als schulterbreit aufsetzen.
2. Die Brust langsam mit körpernahen Ellenbogen absenken.
3. Zügig nach oben drücken und die Handflächen fest am Boden lassen.
Finish and reset: Zügig nach oben drücken und die Handflächen fest am Boden lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüfte mit der Brust anheben; Nur mit sicherem Bodenliegestütz und ohne Abheben der Hände üben
Quality criteria: Die Hüfte mit der Brust anheben. Nur mit sicherem Bodenliegestütz und ohne Abheben der Hände üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüfte mit der Brust anheben. Die Knie ablegen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit sicherem Bodenliegestütz und ohne Abheben der Hände üben.
Prerequisites: Stoppsignal verstehen. Nur mit sicherem Bodenliegestütz und ohne Abheben der Hände üben.
Fallback: Die Knie ablegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Floor push-up with a brisk press
Summary: Change pressing speed with the hands planted
Purpose: Change pressing speed with the hands planted
Setup: Take a high plank on grippy ground with hands slightly wider than shoulders.
Starting position: Take a high plank on grippy ground with hands slightly wider than shoulders.
Ordered execution: 1. Take a high plank on grippy ground with hands slightly wider than shoulders.
2. Lower the chest slowly with elbows near the sides.
3. Press briskly back up and keep both palms on the ground.
Finish and reset: Press briskly back up and keep both palms on the ground.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Raise hips and chest together; Master floor push-ups first and keep hands grounded
Quality criteria: Raise hips and chest together. Master floor push-ups first and keep hands grounded.
Common mistakes and corrections: Control is lost. → Raise hips and chest together. Rest both knees down.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master floor push-ups first and keep hands grounded.
Prerequisites: Understand the stop signal. Master floor push-ups first and keep hands grounded.
Fallback: Rest both knees down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both palms always planted on floor.'),
  ('named/cedar/ropehands-v1.png','0fc5b051d6f58f6881dd7d68aad8bb927dff6f79f3b5d53ea2f6501c809f33fa',1920,819,'rope climb','0680','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ad2ad277-8b6b-4729-82b7-7d70e936a784

Category and type: ocr-skill; skill

Difficulty and safety context: intermediate; risk medium; minimum age 10; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Seil / Rope (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Latissimus / Lats, secondary: Oberer Rücken / Upper Back

Movement patterns: Klettern / Climb, Ziehen / Pull

German exercise reference
Name: Handwechsel am Kletterseil im Stand
Summary: Die Griffreihenfolge vor dem Klettern üben
Purpose: Die Griffreihenfolge vor dem Klettern üben
Setup: Vor einem geprüften hängenden Seil stehen, beide Füße auf dem Boden und beide Hände auf Brusthöhe am Seil.
Starting position: Vor einem geprüften hängenden Seil stehen, beide Füße auf dem Boden und beide Hände auf Brusthöhe am Seil.
Ordered execution: 1. Vor einem geprüften hängenden Seil stehen, beide Füße auf dem Boden und beide Hände auf Brusthöhe am Seil.
2. Die untere Hand lösen und dicht über der oberen Hand neu greifen.
3. Mit der anderen Hand nachgreifen, dann mit beiden Händen zur Brusthöhe zurückgehen.
Finish and reset: Mit der anderen Hand nachgreifen, dann mit beiden Händen zur Brusthöhe zurückgehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Mit den Händen einzeln arbeiten; Beide Füße tragen das Gewicht und das Seil wird nie um die Hand gewickelt
Quality criteria: Mit den Händen einzeln arbeiten. Beide Füße tragen das Gewicht und das Seil wird nie um die Hand gewickelt.
Common mistakes and corrections: Kontrolle geht verloren. → Mit den Händen einzeln arbeiten. Nur eine Hand umsetzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Füße tragen das Gewicht und das Seil wird nie um die Hand gewickelt.
Prerequisites: Stoppsignal verstehen. Beide Füße tragen das Gewicht und das Seil wird nie um die Hand gewickelt.
Fallback: Nur eine Hand umsetzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing hand changes on a climbing rope
Summary: Practise the grip sequence before climbing
Purpose: Practise the grip sequence before climbing
Setup: Stand at a checked hanging rope with both feet grounded and both hands gripping at chest height.
Starting position: Stand at a checked hanging rope with both feet grounded and both hands gripping at chest height.
Ordered execution: 1. Stand at a checked hanging rope with both feet grounded and both hands gripping at chest height.
2. Release the lower hand and place it just above the upper hand.
3. Move the other hand up and then return both hands to chest height.
Finish and reset: Move the other hand up and then return both hands to chest height.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Move one hand at a time; Keep weight on both feet and never wrap the rope around a hand
Quality criteria: Move one hand at a time. Keep weight on both feet and never wrap the rope around a hand.
Common mistakes and corrections: Control is lost. → Move one hand at a time. Move just one hand.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep weight on both feet and never wrap the rope around a hand.
Prerequisites: Understand the stop signal. Keep weight on both feet and never wrap the rope around a hand.
Fallback: Move just one hand
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Single vertical rope. Always standing on ground. Show hands stacked at chest height.'),
  ('named/cedar/roperow-v1.png','d229152561545b279edc9c68a5f73dd94fd61c545573e45eb87b30ab49d0e7c4',2172,724,'london bridge','0609','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 12b7fbd0-8fd2-4ee8-bd00-8fc10ddd2429

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Seil / Rope (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Rudern an zwei Seilenden im Stand
Summary: Die Schulterblätter beim Seilzug zusammenführen
Purpose: Die Schulterblätter beim Seilzug zusammenführen
Setup: Zum geprüften hohen Seilanker schauen, je ein Seilende fassen und mit festen Füßen leicht zurücklehnen.
Starting position: Zum geprüften hohen Seilanker schauen, je ein Seilende fassen und mit festen Füßen leicht zurücklehnen.
Ordered execution: 1. Zum geprüften hohen Seilanker schauen, je ein Seilende fassen und mit festen Füßen leicht zurücklehnen.
2. Die Ellenbogen nach hinten führen und den Brustkorb zwischen die Hände ziehen.
3. Langsam in die leichte Rücklage zurückkehren, zum Anker treten und lösen.
Finish and reset: Langsam in die leichte Rücklage zurückkehren, zum Anker treten und lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern und Hüften gemeinsam bewegen; Nur mit belastbarem Anker und rutschfesten Schuhen beginnen
Quality criteria: Schultern und Hüften gemeinsam bewegen. Nur mit belastbarem Anker und rutschfesten Schuhen beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern und Hüften gemeinsam bewegen. Fast aufrecht bleiben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit belastbarem Anker und rutschfesten Schuhen beginnen.
Prerequisites: Stoppsignal verstehen. Nur mit belastbarem Anker und rutschfesten Schuhen beginnen.
Fallback: Fast aufrecht bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing row with two rope ends
Summary: Draw the shoulder blades together during a rope pull
Purpose: Draw the shoulder blades together during a rope pull
Setup: Face a checked high anchor, hold a rope end in each hand and lean back slightly with feet planted.
Starting position: Face a checked high anchor, hold a rope end in each hand and lean back slightly with feet planted.
Ordered execution: 1. Face a checked high anchor, hold a rope end in each hand and lean back slightly with feet planted.
2. Draw elbows back and pull the chest between the hands.
3. Return slowly to a small lean, step towards the anchor and release.
Finish and reset: Return slowly to a small lean, step towards the anchor and release.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Move shoulders and hips together; Require a load-rated anchor and non-slip shoes
Quality criteria: Move shoulders and hips together. Require a load-rated anchor and non-slip shoes.
Common mistakes and corrections: Control is lost. → Move shoulders and hips together. Stay nearly upright.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a load-rated anchor and non-slip shoes.
Prerequisites: Understand the stop signal. Require a load-rated anchor and non-slip shoes.
Fallback: Stay nearly upright
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two ends of a rope leading to one high anchor in FRONT of demonstrator. All feet planted.'),
  ('named/cedar/heelrow-v1.png','8fcb126aba57c9843ec08c2334f5fd7813ee11cedc9f74e9d8fb5e25026f540d',2172,724,'bench pull-ups','3019','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f76fedd2-e433-4dbe-96c9-b83b248df3c7

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Rudern an der niedrigen Stange mit langen Beinen
Summary: Im Schräghang die Spannung von den Fersen bis zur Schulter halten
Purpose: Im Schräghang die Spannung von den Fersen bis zur Schulter halten
Setup: An einer geprüften niedrigen Stange im Obergriff über einer Matte zurücklehnen und beide Fersen mit langen Beinen aufsetzen.
Starting position: An einer geprüften niedrigen Stange im Obergriff über einer Matte zurücklehnen und beide Fersen mit langen Beinen aufsetzen.
Ordered execution: 1. An einer geprüften niedrigen Stange im Obergriff über einer Matte zurücklehnen und beide Fersen mit langen Beinen aufsetzen.
2. Die Brust zur Stange ziehen und den Körper in einer Linie halten.
3. Die Arme kontrolliert strecken und mit gebeugten Knien aufstehen.
Finish and reset: Die Arme kontrolliert strecken und mit gebeugten Knien aufstehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Fersen nicht versetzen; Erst nach sicheren Zügen mit gebeugten Knien üben
Quality criteria: Die Fersen nicht versetzen. Erst nach sicheren Zügen mit gebeugten Knien üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Fersen nicht versetzen. Die Füße näher zur Stange setzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicheren Zügen mit gebeugten Knien üben.
Prerequisites: Stoppsignal verstehen. Erst nach sicheren Zügen mit gebeugten Knien üben.
Fallback: Die Füße näher zur Stange setzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Straight-leg heel-supported low bar row
Summary: Maintain tension from the heels to the shoulders in an inclined hang
Purpose: Maintain tension from the heels to the shoulders in an inclined hang
Setup: Grip an inspected low bar over a mat with palms down and lean back on both heels with legs straight.
Starting position: Grip an inspected low bar over a mat with palms down and lean back on both heels with legs straight.
Ordered execution: 1. Grip an inspected low bar over a mat with palms down and lean back on both heels with legs straight.
2. Pull the chest towards the bar while keeping the body in line.
3. Straighten the arms with control and bend the knees to stand up.
Finish and reset: Straighten the arms with control and bend the knees to stand up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the heels still; Master bent-knee rows first
Quality criteria: Keep the heels still. Master bent-knee rows first.
Common mistakes and corrections: Control is lost. → Keep the heels still. Bring feet closer to the bar.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master bent-knee rows first.
Prerequisites: Understand the stop signal. Master bent-knee rows first.
Fallback: Bring feet closer to the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Straight legs, heels on mat. Body below a low fixed horizontal bar.'),
  ('named/cedar/standrow-v1.png','5b8e532ffc77860fbc0a4812efe5d4cc813fddc873fa76c76f0a27a76713ac5f',2172,724,'inverted row v. 2','0497','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 45add367-cdd7-47b2-968b-773d278cc6e0

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Aufrechtes Rudern im leichten Schräghang
Summary: Den Zug an einer festen Stange mit wenig Rücklage üben
Purpose: Den Zug an einer festen Stange mit wenig Rücklage üben
Setup: Eine geprüfte brusthohe Stange schulterbreit im Obergriff fassen und bei flachen Sohlen leicht zurücklehnen.
Starting position: Eine geprüfte brusthohe Stange schulterbreit im Obergriff fassen und bei flachen Sohlen leicht zurücklehnen.
Ordered execution: 1. Eine geprüfte brusthohe Stange schulterbreit im Obergriff fassen und bei flachen Sohlen leicht zurücklehnen.
2. Den Brustkorb mit gebeugten Ellenbogen zur Stange ziehen.
3. Die Arme langsam strecken und wieder aufrecht stehen.
Finish and reset: Die Arme langsam strecken und wieder aufrecht stehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Körper vom Kopf bis zu den Füßen lang halten; Nur an einer festen Stange mit beiden Füßen am Boden üben
Quality criteria: Den Körper vom Kopf bis zu den Füßen lang halten. Nur an einer festen Stange mit beiden Füßen am Boden üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Körper vom Kopf bis zu den Füßen lang halten. Die Rücklage verkleinern.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur an einer festen Stange mit beiden Füßen am Boden üben.
Prerequisites: Stoppsignal verstehen. Nur an einer festen Stange mit beiden Füßen am Boden üben.
Fallback: Die Rücklage verkleinern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Near-upright fixed bar row
Summary: Practise a fixed bar pull with a slight backward lean
Purpose: Practise a fixed bar pull with a slight backward lean
Setup: Grip a checked chest-high bar overhand at shoulder width and lean back a little with feet flat.
Starting position: Grip a checked chest-high bar overhand at shoulder width and lean back a little with feet flat.
Ordered execution: 1. Grip a checked chest-high bar overhand at shoulder width and lean back a little with feet flat.
2. Bend the elbows to pull the chest towards the bar.
3. Extend the arms slowly and stand upright again.
Finish and reset: Extend the arms slowly and stand upright again.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the body long from head to feet; Use a fixed bar and keep both feet on the ground
Quality criteria: Keep the body long from head to feet. Use a fixed bar and keep both feet on the ground.
Common mistakes and corrections: Control is lost. → Keep the body long from head to feet. Reduce the lean.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a fixed bar and keep both feet on the ground.
Prerequisites: Understand the stop signal. Use a fixed bar and keep both feet on the ground.
Fallback: Reduce the lean
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing with soles on ground and slight backward lean, one fixed bar at chest height.'),
  ('named/cedar/raisedrow-v1.png','1bdefc058eaf712f68dc6efd20a917b13912cc3b08ba45cb08f6a89aabc3ffde',2172,724,'inverted row on bench','2298','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1a44b1d5-0d34-4683-9397-d693eef726ae

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Rudern unter der Stange mit erhöhten Fersen
Summary: Eine waagerechte Körperlinie beim Zug kontrollieren
Purpose: Eine waagerechte Körperlinie beim Zug kontrollieren
Setup: In Rückenlage über einer Matte eine geprüfte niedrige Stange fassen, beide Fersen auf einer gegen Verrutschen gesicherten niedrigen Box ablegen und das Becken anheben.
Starting position: In Rückenlage über einer Matte eine geprüfte niedrige Stange fassen, beide Fersen auf einer gegen Verrutschen gesicherten niedrigen Box ablegen und das Becken anheben.
Ordered execution: 1. In Rückenlage über einer Matte eine geprüfte niedrige Stange fassen, beide Fersen auf einer gegen Verrutschen gesicherten niedrigen Box ablegen und das Becken anheben.
2. Den Brustkorb dicht zur Stange ziehen und die Hüfte in der Körperlinie halten.
3. Arme langsam strecken, Becken auf die Matte senken und Füße von der Box nehmen.
Finish and reset: Arme langsam strecken, Becken auf die Matte senken und Füße von der Box nehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Fersen mittig auf der Box lassen; Erst nach sicherem Rudern mit langen Beinen und mit geprüftem Aufbau beginnen
Quality criteria: Die Fersen mittig auf der Box lassen. Erst nach sicherem Rudern mit langen Beinen und mit geprüftem Aufbau beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Fersen mittig auf der Box lassen. Beide Fersen am Boden lassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Rudern mit langen Beinen und mit geprüftem Aufbau beginnen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Rudern mit langen Beinen und mit geprüftem Aufbau beginnen.
Fallback: Beide Fersen am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Inverted row with heels raised on a box
Summary: Control a horizontal body line during a pull
Purpose: Control a horizontal body line during a pull
Setup: Lie on a mat, grip a checked low bar, rest both heels on a secured low box and lift the hips.
Starting position: Lie on a mat, grip a checked low bar, rest both heels on a secured low box and lift the hips.
Ordered execution: 1. Lie on a mat, grip a checked low bar, rest both heels on a secured low box and lift the hips.
2. Pull the chest close to the bar with hips in line.
3. Slowly straighten arms, lower hips to the mat and remove feet from the box.
Finish and reset: Slowly straighten arms, lower hips to the mat and remove feet from the box.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep heels centred on the box; Master straight-leg rows and check the whole setup first
Quality criteria: Keep heels centred on the box. Master straight-leg rows and check the whole setup first.
Common mistakes and corrections: Control is lost. → Keep heels centred on the box. Keep both heels on the ground.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master straight-leg rows and check the whole setup first.
Prerequisites: Understand the stop signal. Master straight-leg rows and check the whole setup first.
Fallback: Keep both heels on the ground
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Low horizontal bar over torso; heels on fixed low box, shoulders over mat.'),
  ('named/cedar/straprow-v1.png','e2945fc02c2b59ac51747c319a1ad6801d822981041580d958adda93c22da321',2172,724,'inverted row with straps','0498','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4ebfa7c8-a3e3-48ee-bf13-24bc797c0d18

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Rudern an Ringen im Obergriff
Summary: Den Obergriff an beweglichen Griffen halten
Purpose: Den Obergriff an beweglichen Griffen halten
Setup: Zu zwei tiefen geprüften Ringen schauen, beide Ringe mit Handflächen zum Boden fassen und bei festen Füßen leicht zurücklehnen.
Starting position: Zu zwei tiefen geprüften Ringen schauen, beide Ringe mit Handflächen zum Boden fassen und bei festen Füßen leicht zurücklehnen.
Ordered execution: 1. Zu zwei tiefen geprüften Ringen schauen, beide Ringe mit Handflächen zum Boden fassen und bei festen Füßen leicht zurücklehnen.
2. Die Ringe mit gebeugten Ellenbogen seitlich zur Brust ziehen, die Handrücken zeigen nach oben.
3. Langsam zurücklehnen und zum Anker treten, bevor die Hände lösen.
Finish and reset: Langsam zurücklehnen und zum Anker treten, bevor die Hände lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ringe auf gleicher Höhe halten; Nur nach sicherem Rudern an fester Stange und ohne Abknicken der Handgelenke beginnen
Quality criteria: Die Ringe auf gleicher Höhe halten. Nur nach sicherem Rudern an fester Stange und ohne Abknicken der Handgelenke beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ringe auf gleicher Höhe halten. Aufrechter stehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Rudern an fester Stange und ohne Abknicken der Handgelenke beginnen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Rudern an fester Stange und ohne Abknicken der Handgelenke beginnen.
Fallback: Aufrechter stehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhand ring row
Summary: Maintain an overhand grip on moving handles
Purpose: Maintain an overhand grip on moving handles
Setup: Face two inspected low rings, hold both with palms down and lean back slightly with feet planted.
Starting position: Face two inspected low rings, hold both with palms down and lean back slightly with feet planted.
Ordered execution: 1. Face two inspected low rings, hold both with palms down and lean back slightly with feet planted.
2. Bend elbows to draw rings to the sides of the chest with backs of hands uppermost.
3. Lean back slowly and step towards the anchor before releasing.
Finish and reset: Lean back slowly and step towards the anchor before releasing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep rings level; Master fixed bar rows and keep wrists straight
Quality criteria: Keep rings level. Master fixed bar rows and keep wrists straight.
Common mistakes and corrections: Control is lost. → Keep rings level. Stand more upright.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master fixed bar rows and keep wrists straight.
Prerequisites: Understand the stop signal. Master fixed bar rows and keep wrists straight.
Fallback: Stand more upright
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two suspended gymnastics rings in front of chest, palms down. Feet on ground.'),
  ('named/cedar/ringreach-v1.png','06065e0357ad672ec3397b1e04246915ee81d76be779584f3866eb45491d0088',2172,724,'suspended abdominal fallout','0805','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 16bc8051-07eb-41c0-b8f2-35adfd920c9e

Category and type: ocr-skill; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Core / Core, secondary: Bauchmuskulatur / Abdominals, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Kurzes Vorreichen an Ringen im Stand
Summary: Die Körpermitte gegen ein Hohlkreuz stabilisieren
Purpose: Die Körpermitte gegen ein Hohlkreuz stabilisieren
Setup: Mit dem Rücken zum geprüften Anker stehen und zwei Ringe vor der Brust mit fast gestreckten Armen halten.
Starting position: Mit dem Rücken zum geprüften Anker stehen und zwei Ringe vor der Brust mit fast gestreckten Armen halten.
Ordered execution: 1. Mit dem Rücken zum geprüften Anker stehen und zwei Ringe vor der Brust mit fast gestreckten Armen halten.
2. Beide Hände wenig nach vorn oben führen und den Körper mit aufgestellten Füßen leicht vorlehnen.
3. Die Ringe zur Brusthöhe zurückführen und wieder aufrecht stehen.
Finish and reset: Die Ringe zur Brusthöhe zurückführen und wieder aufrecht stehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen über dem Becken halten; Erst nach stabilem Schrägstütz üben und vor jedem Durchhängen umkehren
Quality criteria: Die Rippen über dem Becken halten. Erst nach stabilem Schrägstütz üben und vor jedem Durchhängen umkehren.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen über dem Becken halten. In der aufrechten Position bleiben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem Schrägstütz üben und vor jedem Durchhängen umkehren.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem Schrägstütz üben und vor jedem Durchhängen umkehren.
Fallback: In der aufrechten Position bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short standing ring fallout
Summary: Brace the trunk against arching
Purpose: Brace the trunk against arching
Setup: Stand facing away from a checked anchor with two rings in front of the chest and arms almost straight.
Starting position: Stand facing away from a checked anchor with two rings in front of the chest and arms almost straight.
Ordered execution: 1. Stand facing away from a checked anchor with two rings in front of the chest and arms almost straight.
2. Reach both hands slightly forward and up while leaning the body a little with feet planted.
3. Guide the rings back to chest height and stand upright.
Finish and reset: Guide the rings back to chest height and stand upright.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs over the pelvis; Master incline support first and reverse before any sagging
Quality criteria: Keep ribs over the pelvis. Master incline support first and reverse before any sagging.
Common mistakes and corrections: Control is lost. → Keep ribs over the pelvis. Stay in the upright position.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master incline support first and reverse before any sagging.
Prerequisites: Understand the stop signal. Master incline support first and reverse before any sagging.
Fallback: Stay in the upright position
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two actual gymnastics rings in front, arms nearly straight. Feet on floor, minimal lean.'),
  ('named/cedar/ringpress-v1.png','9efc4ffa0153645638cb930300eade52104811a95d29573f7a8212e9f029be6f',2172,724,'suspended push-up','0806','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8b057fce-c4fb-4d87-9121-86920ec93b59

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Kurzer Schrägliegestütz an Ringen
Summary: Die Griffe beim Drücken stabilisieren
Purpose: Die Griffe beim Drücken stabilisieren
Setup: Mit dem Rücken zum geprüften Anker die Ringe auf Brusthöhe halten und bei festem Stand leicht vorlehnen.
Starting position: Mit dem Rücken zum geprüften Anker die Ringe auf Brusthöhe halten und bei festem Stand leicht vorlehnen.
Ordered execution: 1. Mit dem Rücken zum geprüften Anker die Ringe auf Brusthöhe halten und bei festem Stand leicht vorlehnen.
2. Ellenbogen wenig beugen und die Brust zwischen die Ringe führen.
3. Gleichmäßig zurückdrücken und zum sicheren Stand aufrichten.
Finish and reset: Gleichmäßig zurückdrücken und zum sicheren Stand aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme parallel führen; Erst nach sicheren festen Schrägliegestützen beginnen und bei auseinanderweichenden Ringen stoppen
Quality criteria: Die Unterarme parallel führen. Erst nach sicheren festen Schrägliegestützen beginnen und bei auseinanderweichenden Ringen stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme parallel führen. An einer festen Stange drücken.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicheren festen Schrägliegestützen beginnen und bei auseinanderweichenden Ringen stoppen.
Prerequisites: Stoppsignal verstehen. Erst nach sicheren festen Schrägliegestützen beginnen und bei auseinanderweichenden Ringen stoppen.
Fallback: An einer festen Stange drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow incline ring push-up
Summary: Stabilise the handles during a press
Purpose: Stabilise the handles during a press
Setup: Face away from an inspected anchor, hold the rings at chest height and lean forward slightly with feet planted.
Starting position: Face away from an inspected anchor, hold the rings at chest height and lean forward slightly with feet planted.
Ordered execution: 1. Face away from an inspected anchor, hold the rings at chest height and lean forward slightly with feet planted.
2. Bend elbows a little to bring the chest between the rings.
3. Press back evenly and return to steady standing.
Finish and reset: Press back evenly and return to steady standing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep forearms parallel; Master fixed incline push-ups first and stop if rings drift apart
Quality criteria: Keep forearms parallel. Master fixed incline push-ups first and stop if rings drift apart.
Common mistakes and corrections: Control is lost. → Keep forearms parallel. Press on a fixed bar.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master fixed incline push-ups first and stop if rings drift apart.
Prerequisites: Understand the stop signal. Master fixed incline push-ups first and stop if rings drift apart.
Fallback: Press on a fixed bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two actual gymnastics rings at chest height, body leans slightly forward.'),
  ('named/cedar/ringsplit-v1.png','d9aaafcb104469f0246e384d22e5b1852b7f03e83a3a096f3d182fb2a4613ae0',2172,724,'suspended split squat','0809','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1be04537-da1c-47e1-ac51-2567443b62ee

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Kniebeuge im Schrittstand mit Ringhilfe
Summary: Das Gleichgewicht im Schrittstand mit Handhilfe sichern
Purpose: Das Gleichgewicht im Schrittstand mit Handhilfe sichern
Setup: Zum geprüften Anker schauen, zwei Ringe mit den Händen fassen und den rechten Fuß einen Schritt nach vorn setzen.
Starting position: Zum geprüften Anker schauen, zwei Ringe mit den Händen fassen und den rechten Fuß einen Schritt nach vorn setzen.
Ordered execution: 1. Zum geprüften Anker schauen, zwei Ringe mit den Händen fassen und den rechten Fuß einen Schritt nach vorn setzen.
2. Beide Knie ein wenig beugen, die vordere Sohle und der hintere Vorfuß bleiben am Boden.
3. Mit den Beinen hochdrücken und erst im Stand die Seite wechseln.
Finish and reset: Mit den Beinen hochdrücken und erst im Stand die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ringe nur leicht belasten; Beide Füße bleiben am Boden und kommen nie in die Ringe
Quality criteria: Die Ringe nur leicht belasten. Beide Füße bleiben am Boden und kommen nie in die Ringe.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ringe nur leicht belasten. Den Schritt verkürzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Füße bleiben am Boden und kommen nie in die Ringe.
Prerequisites: Stoppsignal verstehen. Beide Füße bleiben am Boden und kommen nie in die Ringe.
Fallback: Den Schritt verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Ring-assisted split squat
Summary: Balance in a split stance using hand support
Purpose: Balance in a split stance using hand support
Setup: Face an inspected anchor, grip two rings with the hands and step the right foot forward.
Starting position: Face an inspected anchor, grip two rings with the hands and step the right foot forward.
Ordered execution: 1. Face an inspected anchor, grip two rings with the hands and step the right foot forward.
2. Bend both knees a little, keeping the front sole and rear forefoot on the ground.
3. Press up with the legs and switch sides only once standing.
Finish and reset: Press up with the legs and switch sides only once standing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Use light pressure on the rings; Keep both feet on the ground and never put them in the rings
Quality criteria: Use light pressure on the rings. Keep both feet on the ground and never put them in the rings.
Common mistakes and corrections: Control is lost. → Use light pressure on the rings. Shorten the stance.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both feet on the ground and never put them in the rings.
Prerequisites: Understand the stop signal. Keep both feet on the ground and never put them in the rings.
Fallback: Shorten the stance
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both hands grip two suspended gymnastic rings, both feet on floor, split stance.'),
  ('named/cedar/archer-v1.png','ce5763d65efaec35012c23d893cf1f2f2d83a0425c082c5053ebca1a6a52231f',2149,732,'archer pull up','3293','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 65f6146c-1652-4934-8f17-78e1c5e4620f

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Seitlicher Zug an der Stange mit Bodenhilfe
Summary: Die Zugkraft vorsichtig zwischen beiden Armen verlagern
Purpose: Die Zugkraft vorsichtig zwischen beiden Armen verlagern
Setup: Vor einer geprüften brusthohen Stange beide Füße auf die Matte stellen, etwas weiter als schulterbreit greifen und leicht zurücklehnen.
Starting position: Vor einer geprüften brusthohen Stange beide Füße auf die Matte stellen, etwas weiter als schulterbreit greifen und leicht zurücklehnen.
Ordered execution: 1. Vor einer geprüften brusthohen Stange beide Füße auf die Matte stellen, etwas weiter als schulterbreit greifen und leicht zurücklehnen.
2. Den Brustkorb zur rechten Hand ziehen, der linke Arm bleibt leicht gebeugt und beide Füße tragen mit.
3. Zur Mitte zurückkehren und nach einer Pause die andere Seite üben.
Finish and reset: Zur Mitte zurückkehren und nach einer Pause die andere Seite üben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken gerade halten; Erst nach sicherem beidarmigem Rudern und immer mit beiden Händen greifen
Quality criteria: Das Becken gerade halten. Erst nach sicherem beidarmigem Rudern und immer mit beiden Händen greifen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken gerade halten. Gerade zur Mitte ziehen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem beidarmigem Rudern und immer mit beiden Händen greifen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem beidarmigem Rudern und immer mit beiden Händen greifen.
Fallback: Gerade zur Mitte ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Foot-supported side pull at a bar
Summary: Shift pulling effort gently between both arms
Purpose: Shift pulling effort gently between both arms
Setup: Stand with both feet on a mat facing a checked chest-high bar, grip slightly wider than shoulders and lean back slightly.
Starting position: Stand with both feet on a mat facing a checked chest-high bar, grip slightly wider than shoulders and lean back slightly.
Ordered execution: 1. Stand with both feet on a mat facing a checked chest-high bar, grip slightly wider than shoulders and lean back slightly.
2. Pull the chest towards the right hand, keeping the left arm soft and weight on both feet.
3. Return to centre and pause before trying the other side.
Finish and reset: Return to centre and pause before trying the other side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips square; Master two-arm rows first and keep both hands on the bar
Quality criteria: Keep hips square. Master two-arm rows first and keep both hands on the bar.
Common mistakes and corrections: Control is lost. → Keep hips square. Pull straight to centre.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master two-arm rows first and keep both hands on the bar.
Prerequisites: Understand the stop signal. Master two-arm rows first and keep both hands on the bar.
Fallback: Pull straight to centre
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Chest-high fixed horizontal rail, hands apart. Both feet grounded on mat throughout.'),
  ('named/cedar/bandpull-v1.png','7b4b143d93cff832fd0c31c0beaf2211158a793e241fb0febcfd5217cfd3a8c5',2149,732,'band assisted pull-up','0970','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b0e4def7-1ace-4535-9014-456b5c6e1239

Category and type: grip-rig; skill

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Klimmzug mit Bandhilfe am Knie
Summary: Mit leichter Unterstützung kontrolliert ziehen
Purpose: Mit leichter Unterstützung kontrolliert ziehen
Setup: An einer geprüften erreichbaren Stange über einer Matte mit direkter Hilfe ein Knie in die geprüfte geschlossene Klimmzugschlaufe setzen und mit beiden Händen im Obergriff fassen.
Starting position: An einer geprüften erreichbaren Stange über einer Matte mit direkter Hilfe ein Knie in die geprüfte geschlossene Klimmzugschlaufe setzen und mit beiden Händen im Obergriff fassen.
Ordered execution: 1. An einer geprüften erreichbaren Stange über einer Matte mit direkter Hilfe ein Knie in die geprüfte geschlossene Klimmzugschlaufe setzen und mit beiden Händen im Obergriff fassen.
2. Aus dem aktiven Hang mit ruhigem Knie das Kinn zur Stange ziehen.
3. Kontrolliert absenken, den freien Fuß sicher aufstellen und die Schlaufe mit Hilfe entspannt abnehmen.
Finish and reset: Kontrolliert absenken, den freien Fuß sicher aufstellen und die Schlaufe mit Hilfe entspannt abnehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Knie gebeugt und die Schlaufe ruhig halten; Nur mit passender gesicherter Schlaufe und direkter Trainerhilfe beim Ein- und Ausstieg üben
Quality criteria: Das Knie gebeugt und die Schlaufe ruhig halten. Nur mit passender gesicherter Schlaufe und direkter Trainerhilfe beim Ein- und Ausstieg üben.
Common mistakes and corrections: Kontrolle geht verloren. → Das Knie gebeugt und die Schlaufe ruhig halten. Mit beiden Füßen am Boden an einer niedrigen Stange ziehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit passender gesicherter Schlaufe und direkter Trainerhilfe beim Ein- und Ausstieg üben.
Prerequisites: Stoppsignal verstehen. Nur mit passender gesicherter Schlaufe und direkter Trainerhilfe beim Ein- und Ausstieg üben.
Fallback: Mit beiden Füßen am Boden an einer niedrigen Stange ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Pull-up with band support at the knee
Summary: Control a lightly assisted pull
Purpose: Control a lightly assisted pull
Setup: With hands-on supervision at an inspected reachable bar over a mat, place one knee in a checked closed pull-up band and grip the bar overhand with both hands.
Starting position: With hands-on supervision at an inspected reachable bar over a mat, place one knee in a checked closed pull-up band and grip the bar overhand with both hands.
Ordered execution: 1. With hands-on supervision at an inspected reachable bar over a mat, place one knee in a checked closed pull-up band and grip the bar overhand with both hands.
2. Pull from active hang with the knee still until the chin approaches the bar.
3. Lower with control, plant the free foot securely and remove the slack loop with help.
Finish and reset: Lower with control, plant the free foot securely and remove the slack loop with help.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knee bent and the loop still; Require a correctly secured loop and direct coach assistance getting in and out
Quality criteria: Keep the knee bent and the loop still. Require a correctly secured loop and direct coach assistance getting in and out.
Common mistakes and corrections: Control is lost. → Keep the knee bent and the loop still. Pull on a low bar with both feet down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a correctly secured loop and direct coach assistance getting in and out.
Prerequisites: Understand the stop signal. Require a correctly secured loop and direct coach assistance getting in and out.
Fallback: Pull on a low bar with both feet down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Closed single loop pull-up resistance band from bar centre under ONE bent knee. Free foot can reach mat. Keep band off feet and away from face.'),
  ('named/cedar/wristpull-v1.png','de922ab11a22db733eff287603aa18f5af9d704fddc8fdd2f6dd463fd874eb6a',2172,724,'one arm chin-up','0638','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 421ae1e6-9b6c-49ba-aa77-738cb2173cd8

Category and type: grip-rig; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Einseitiger Zug mit Griff am Handgelenk und Bodenhilfe
Summary: Den einseitigen Zug mit der zweiten Hand unterstützen
Purpose: Den einseitigen Zug mit der zweiten Hand unterstützen
Setup: Vor einer geprüften brusthohen Stange auf einer Matte stehen, rechts im Untergriff fassen und mit links das rechte Handgelenk locker umfassen.
Starting position: Vor einer geprüften brusthohen Stange auf einer Matte stehen, rechts im Untergriff fassen und mit links das rechte Handgelenk locker umfassen.
Ordered execution: 1. Vor einer geprüften brusthohen Stange auf einer Matte stehen, rechts im Untergriff fassen und mit links das rechte Handgelenk locker umfassen.
2. Beide Füße belasten, den rechten Ellenbogen beugen und die Brust ein kleines Stück zur Hand ziehen.
3. Langsam aufrichten, den Griff lösen und die Seite wechseln.
Finish and reset: Langsam aufrichten, den Griff lösen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern nebeneinander lassen; Nur nach sicherem beidarmigem Zug und ohne freien Hang üben
Quality criteria: Die Schultern nebeneinander lassen. Nur nach sicherem beidarmigem Zug und ohne freien Hang üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern nebeneinander lassen. Mit beiden Händen an der Stange ziehen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem beidarmigem Zug und ohne freien Hang üben.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem beidarmigem Zug und ohne freien Hang üben.
Fallback: Mit beiden Händen an der Stange ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Foot-supported pull with wrist assistance
Summary: Assist a single-sided pull with the other hand
Purpose: Assist a single-sided pull with the other hand
Setup: Stand on a mat at a checked chest-high bar, grip underhand with the right hand and lightly hold the right wrist with the left hand.
Starting position: Stand on a mat at a checked chest-high bar, grip underhand with the right hand and lightly hold the right wrist with the left hand.
Ordered execution: 1. Stand on a mat at a checked chest-high bar, grip underhand with the right hand and lightly hold the right wrist with the left hand.
2. Keep weight on both feet, bend the right elbow and draw the chest a short way towards the hand.
3. Stand upright slowly, release the grip and change sides.
Finish and reset: Stand upright slowly, release the grip and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders level; Master two-handed pulls first and avoid free hanging
Quality criteria: Keep shoulders level. Master two-handed pulls first and avoid free hanging.
Common mistakes and corrections: Control is lost. → Keep shoulders level. Grip the bar with both hands.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master two-handed pulls first and avoid free hanging.
Prerequisites: Understand the stop signal. Master two-handed pulls first and avoid free hanging.
Fallback: Grip the bar with both hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Low horizontal bar at chest level. Right hand holds rail palm up. Left hand holds own right wrist. Feet grounded.'),
  ('named/cedar/overpull-v1.png','f27dfc85cc87115010572e25736b512a001693758e7d95f32699538ab01db156',2172,724,'shoulder grip pull-up','1763','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e7021239-5173-40f3-9215-62fed51d0ed0

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Schulterbreiter Klimmzug im Obergriff
Summary: Aus dem aktiven Hang gerade hochziehen
Purpose: Aus dem aktiven Hang gerade hochziehen
Setup: An einer geprüften erreichbaren Stange über einer Matte schulterbreit im Obergriff fassen und die Füße leicht lösen.
Starting position: An einer geprüften erreichbaren Stange über einer Matte schulterbreit im Obergriff fassen und die Füße leicht lösen.
Ordered execution: 1. An einer geprüften erreichbaren Stange über einer Matte schulterbreit im Obergriff fassen und die Füße leicht lösen.
2. Beide Ellenbogen nach unten ziehen und das Kinn ohne Vorstrecken bis zur Stange führen.
3. Langsam absenken und die Füße sicher auf die Matte stellen.
Finish and reset: Langsam absenken und die Füße sicher auf die Matte stellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Beine ruhig unter dem Körper halten; Nur nach sicherem aktivem Hang und ohne Schwung beginnen
Quality criteria: Die Beine ruhig unter dem Körper halten. Nur nach sicherem aktivem Hang und ohne Schwung beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Beine ruhig unter dem Körper halten. Die Füße am Boden mittragen lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem aktivem Hang und ohne Schwung beginnen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem aktivem Hang und ohne Schwung beginnen.
Fallback: Die Füße am Boden mittragen lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shoulder-width overhand pull-up
Summary: Pull vertically from active hang
Purpose: Pull vertically from active hang
Setup: Grip a checked reachable bar over a mat overhand at shoulder width and lift the feet a little.
Starting position: Grip a checked reachable bar over a mat overhand at shoulder width and lift the feet a little.
Ordered execution: 1. Grip a checked reachable bar over a mat overhand at shoulder width and lift the feet a little.
2. Draw both elbows down to bring the chin level with the bar without craning forward.
3. Lower slowly and plant both feet securely on the mat.
Finish and reset: Lower slowly and plant both feet securely on the mat.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep legs quiet beneath the body; Master active hang first and avoid swinging
Quality criteria: Keep legs quiet beneath the body. Master active hang first and avoid swinging.
Common mistakes and corrections: Control is lost. → Keep legs quiet beneath the body. Let the feet support some weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master active hang first and avoid swinging.
Prerequisites: Understand the stop signal. Master active hang first and avoid swinging.
Fallback: Let the feet support some weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Grip with palms facing away, hands shoulder-width apart.'),
  ('named/cedar/supinepull-v1.png','c30c896891d60f9489e0a5a7b86000847e82e03853d7cc891d4e6338bb9fb05c',2146,732,'mixed grip chin-up','0627','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3f766f0d-8948-47bd-b324-97f685fb5a6c

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Klimmzug im etwas breiteren Untergriff
Summary: Einen symmetrischen Untergriff halten
Purpose: Einen symmetrischen Untergriff halten
Setup: Eine geprüfte erreichbare Stange über einer Matte mit beiden Handflächen zum Gesicht knapp außerhalb der Schulterbreite fassen und aktiv hängen.
Starting position: Eine geprüfte erreichbare Stange über einer Matte mit beiden Handflächen zum Gesicht knapp außerhalb der Schulterbreite fassen und aktiv hängen.
Ordered execution: 1. Eine geprüfte erreichbare Stange über einer Matte mit beiden Handflächen zum Gesicht knapp außerhalb der Schulterbreite fassen und aktiv hängen.
2. Die Ellenbogen nach unten ziehen und die Brust bis kurz unter die Stange führen.
3. Kontrolliert absenken und beide Füße auf der Matte abstellen.
Finish and reset: Kontrolliert absenken und beide Füße auf der Matte abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Schultern auf gleicher Höhe lassen; Nur bei sicherem Klimmzug und beschwerdefreiem Untergriff üben
Quality criteria: Beide Schultern auf gleicher Höhe lassen. Nur bei sicherem Klimmzug und beschwerdefreiem Untergriff üben.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Schultern auf gleicher Höhe lassen. Mit den Füßen am Boden ziehen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem Klimmzug und beschwerdefreiem Untergriff üben.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem Klimmzug und beschwerdefreiem Untergriff üben.
Fallback: Mit den Füßen am Boden ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Slightly wider underhand chin-up
Summary: Maintain a symmetrical underhand grip
Purpose: Maintain a symmetrical underhand grip
Setup: Grip a checked reachable bar over a mat with both palms facing you just outside shoulder width and hang actively.
Starting position: Grip a checked reachable bar over a mat with both palms facing you just outside shoulder width and hang actively.
Ordered execution: 1. Grip a checked reachable bar over a mat with both palms facing you just outside shoulder width and hang actively.
2. Draw elbows down to bring the chest just below the bar.
3. Lower with control and plant both feet on the mat.
Finish and reset: Lower with control and plant both feet on the mat.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders level; Require a steady chin-up and comfortable underhand grip
Quality criteria: Keep shoulders level. Require a steady chin-up and comfortable underhand grip.
Common mistakes and corrections: Control is lost. → Keep shoulders level. Pull with feet down.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady chin-up and comfortable underhand grip.
Prerequisites: Understand the stop signal. Require a steady chin-up and comfortable underhand grip.
Fallback: Pull with feet down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Grip both palms facing athlete, hands slightly wider than shoulders.'),
  ('named/cedar/sternum-v1.png','7554b01d4034f57ebdfcbff0481b1efc28b46376e59faaa0380c9962611eea23',2172,724,'gironda sternum chin','0466','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b993db95-2d20-4a94-b3d4-2931a050690e

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats

Movement patterns: Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Brustzug mit leichter Rücklage im Hang
Summary: Den oberen Rücken beim Zug zur Stange einsetzen
Purpose: Den oberen Rücken beim Zug zur Stange einsetzen
Setup: Eine geprüfte erreichbare Stange über einer Matte etwas weiter als schulterbreit im Obergriff fassen und aktiv hängen.
Starting position: Eine geprüfte erreichbare Stange über einer Matte etwas weiter als schulterbreit im Obergriff fassen und aktiv hängen.
Ordered execution: 1. Eine geprüfte erreichbare Stange über einer Matte etwas weiter als schulterbreit im Obergriff fassen und aktiv hängen.
2. Den Körper als Einheit leicht zurücklehnen und das Brustbein zur Stange ziehen, ohne sie zu überqueren.
3. Langsam in den senkrechten Hang zurückkehren und die Füße absetzen.
Finish and reset: Langsam in den senkrechten Hang zurückkehren und die Füße absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen über dem Becken halten; Erst nach sicheren Klimmzügen und ohne Hohlkreuz üben
Quality criteria: Die Rippen über dem Becken halten. Erst nach sicheren Klimmzügen und ohne Hohlkreuz üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen über dem Becken halten. Mit Bodenkontakt zur niedrigen Stange ziehen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicheren Klimmzügen und ohne Hohlkreuz üben.
Prerequisites: Stoppsignal verstehen. Erst nach sicheren Klimmzügen und ohne Hohlkreuz üben.
Fallback: Mit Bodenkontakt zur niedrigen Stange ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Slight lean-back sternum pull
Summary: Engage the upper back in a pull towards the bar
Purpose: Engage the upper back in a pull towards the bar
Setup: Grip a checked reachable bar over a mat overhand just outside shoulder width and hang actively.
Starting position: Grip a checked reachable bar over a mat overhand just outside shoulder width and hang actively.
Ordered execution: 1. Grip a checked reachable bar over a mat overhand just outside shoulder width and hang actively.
2. Lean back slightly as a unit and draw the sternum towards the bar without passing over it.
3. Return slowly to a vertical hang and plant the feet.
Finish and reset: Return slowly to a vertical hang and plant the feet.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs over the pelvis; Master strict pull-ups first and avoid back arching
Quality criteria: Keep ribs over the pelvis. Master strict pull-ups first and avoid back arching.
Common mistakes and corrections: Control is lost. → Keep ribs over the pelvis. Pull at a low bar with feet planted.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master strict pull-ups first and avoid back arching.
Prerequisites: Understand the stop signal. Master strict pull-ups first and avoid back arching.
Fallback: Pull at a low bar with feet planted
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Sternum approaches bar with small lean, no turnover.'),
  ('named/cedar/pullpause-v2.png','3e9c9ece6c246d5544438805b6667aeff8a80ccd5b6b21a6188dc3833babce1a',2172,724,'weighted pull-up','0841','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 48d12c40-087d-49e4-9582-b878622b4b8a

Category and type: grip-rig; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Klimmzug mit Zwischenhalt ohne Zusatzgewicht
Summary: Die Zugbewegung auf halber Höhe bremsen
Purpose: Die Zugbewegung auf halber Höhe bremsen
Setup: Eine geprüfte erreichbare Stange über einer Matte etwas breiter als schulterbreit im Obergriff fassen und aktiv hängen.
Starting position: Eine geprüfte erreichbare Stange über einer Matte etwas breiter als schulterbreit im Obergriff fassen und aktiv hängen.
Ordered execution: 1. Eine geprüfte erreichbare Stange über einer Matte etwas breiter als schulterbreit im Obergriff fassen und aktiv hängen.
2. Bis zu etwa rechtwinkligen Ellenbogen hochziehen und dort kurz ruhig halten.
3. Langsam absenken und beide Füße sicher auf der Matte abstellen.
Finish and reset: Langsam absenken und beide Füße sicher auf der Matte abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf in der Körperlinie lassen; Nur nach sicherem Klimmzug und ohne Zusatzlast beginnen
Quality criteria: Den Kopf in der Körperlinie lassen. Nur nach sicherem Klimmzug und ohne Zusatzlast beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf in der Körperlinie lassen. Beide Füße am Boden belasten.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Klimmzug und ohne Zusatzlast beginnen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Klimmzug und ohne Zusatzlast beginnen.
Fallback: Beide Füße am Boden belasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Midpoint pull-up hold without added load
Summary: Brake the pull halfway up
Purpose: Brake the pull halfway up
Setup: Grip a checked reachable bar over a mat overhand just wider than shoulders and hang actively.
Starting position: Grip a checked reachable bar over a mat overhand just wider than shoulders and hang actively.
Ordered execution: 1. Grip a checked reachable bar over a mat overhand just wider than shoulders and hang actively.
2. Pull up until the elbows are roughly at right angles and pause there briefly.
3. Lower slowly and place both feet securely on the mat.
Finish and reset: Lower slowly and place both feet securely on the mat.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head in line; Master strict pull-ups and use no additional weight
Quality criteria: Keep the head in line. Master strict pull-ups and use no additional weight.
Common mistakes and corrections: Control is lost. → Keep the head in line. Keep both feet weighted on the ground.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master strict pull-ups and use no additional weight.
Prerequisites: Understand the stop signal. Master strict pull-ups and use no additional weight.
Fallback: Keep both feet weighted on the ground
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Only partial pull to ninety-degree elbows. No weights. The middle pause MUST be halfway through, athlete''s chin remains well BELOW the bar, bar at forehead height, elbow bend 90 degrees. Never depict a complete pullup.'),
  ('named/cedar/vertical-v1.png','de26c26d8b887479cb28e0ae94e109e0dd3ed69097fb3e3cdc36f960fdbd7674',2172,724,'muscle-up (on vertical bar)','1401','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d6338c3d-13d0-4515-9515-725c3805ae82

Category and type: ocr-skill; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Seil / Rope (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Zug am senkrechten Seil mit gestaffeltem Griff
Summary: Den Zug am senkrechten Griff vorbereiten
Purpose: Den Zug am senkrechten Griff vorbereiten
Setup: Auf einer Matte vor einem geprüften hängenden Seil stehen, rechts über links auf Brusthöhe greifen und die Knie beugen.
Starting position: Auf einer Matte vor einem geprüften hängenden Seil stehen, rechts über links auf Brusthöhe greifen und die Knie beugen.
Ordered execution: 1. Auf einer Matte vor einem geprüften hängenden Seil stehen, rechts über links auf Brusthöhe greifen und die Knie beugen.
2. Das Seil zur Brust ziehen und mit beiden Beinen aufrichten, ohne die Hände zu versetzen.
3. Die Knie wieder beugen, aufstehen und die Griffreihenfolge wechseln.
Finish and reset: Die Knie wieder beugen, aufstehen und die Griffreihenfolge wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Seil dicht vor der Brust halten; Beide Füße bleiben belastet, weder hochklettern noch umsetzen
Quality criteria: Das Seil dicht vor der Brust halten. Beide Füße bleiben belastet, weder hochklettern noch umsetzen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Seil dicht vor der Brust halten. Nur den gestaffelten Griff üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Füße bleiben belastet, weder hochklettern noch umsetzen.
Prerequisites: Stoppsignal verstehen. Beide Füße bleiben belastet, weder hochklettern noch umsetzen.
Fallback: Nur den gestaffelten Griff üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Grounded vertical rope pull with stacked grip
Summary: Prepare a pull on a vertical grip
Purpose: Prepare a pull on a vertical grip
Setup: Stand on a mat at a checked hanging rope, grip right above left at chest height and bend the knees.
Starting position: Stand on a mat at a checked hanging rope, grip right above left at chest height and bend the knees.
Ordered execution: 1. Stand on a mat at a checked hanging rope, grip right above left at chest height and bend the knees.
2. Pull the rope towards the chest and stand using both legs without moving the hands along the rope.
3. Bend knees again, stand up and reverse the grip order.
Finish and reset: Bend knees again, stand up and reverse the grip order.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the rope close in front of the chest; Keep both feet loaded and avoid climbing or turning over
Quality criteria: Keep the rope close in front of the chest. Keep both feet loaded and avoid climbing or turning over.
Common mistakes and corrections: Control is lost. → Keep the rope close in front of the chest. Just practise the stacked grip.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both feet loaded and avoid climbing or turning over.
Prerequisites: Understand the stop signal. Keep both feet loaded and avoid climbing or turning over.
Fallback: Just practise the stacked grip
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Single vertical rope. Feet never leave mat, elbow bend with knee extension.'),
  ('named/cedar/tucklever-v1.png','1832b59733cb815c74312f287a4ce12ea4d6e2b5289700c59e92d5dfa8a077f7',2172,724,'front lever','3296','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9cecd75f-7349-4684-b0a9-64b5d57d1b9f

Category and type: grip-rig; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Hängen / Hang

German exercise reference
Name: Vorübung zur Hangwaage mit angezogenen Knien
Summary: Die Rücklage im aktiven Hang vorbereiten
Purpose: Die Rücklage im aktiven Hang vorbereiten
Setup: An einer geprüften erreichbaren Stange über einer Matte schulterbreit im Obergriff hängen und beide Knie anziehen.
Starting position: An einer geprüften erreichbaren Stange über einer Matte schulterbreit im Obergriff hängen und beide Knie anziehen.
Ordered execution: 1. An einer geprüften erreichbaren Stange über einer Matte schulterbreit im Obergriff hängen und beide Knie anziehen.
2. Mit langen Armen die Stange nach unten drücken und den Rumpf nur wenig nach hinten neigen.
3. In den senkrechten Hang zurückkehren, Beine senken und Füße absetzen.
Finish and reset: In den senkrechten Hang zurückkehren, Beine senken und Füße absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schulterblätter stabil halten; Nur nach sicheren Kniezügen üben und das Becken unter den Schultern lassen
Quality criteria: Die Schulterblätter stabil halten. Nur nach sicheren Kniezügen üben und das Becken unter den Schultern lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schulterblätter stabil halten. Die Füße am Boden lassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicheren Kniezügen üben und das Becken unter den Schultern lassen.
Prerequisites: Stoppsignal verstehen. Nur nach sicheren Kniezügen üben und das Becken unter den Schultern lassen.
Fallback: Die Füße am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Tucked front lever preparation
Summary: Prepare a backward lean in active hang
Purpose: Prepare a backward lean in active hang
Setup: Hang over a mat from a checked reachable bar with a shoulder-width overhand grip and tuck both knees.
Starting position: Hang over a mat from a checked reachable bar with a shoulder-width overhand grip and tuck both knees.
Ordered execution: 1. Hang over a mat from a checked reachable bar with a shoulder-width overhand grip and tuck both knees.
2. With long arms press the bar down and lean the trunk back only a little.
3. Return to vertical hang, lower the legs and plant the feet.
Finish and reset: Return to vertical hang, lower the legs and plant the feet.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the shoulder blades steady; Master hanging knee raises and keep hips below shoulders
Quality criteria: Keep the shoulder blades steady. Master hanging knee raises and keep hips below shoulders.
Common mistakes and corrections: Control is lost. → Keep the shoulder blades steady. Leave the feet grounded.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master hanging knee raises and keep hips below shoulders.
Prerequisites: Understand the stop signal. Master hanging knee raises and keep hips below shoulders.
Fallback: Leave the feet grounded
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Tucked knees, slight lean only. Pelvis always below shoulders.'),
  ('named/cedar/legstop-v1.png','1a68a10143dea4089c8746c61677476011a7ca5b43ffc15bfae30c13f1462161',2172,724,'front lever reps','3295','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5ef6d959-a91c-42e7-8b37-9c888d4266c6

Category and type: grip-rig; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats

Movement patterns: Rumpf stabilisieren / Brace, Hängen / Hang

German exercise reference
Name: Gestrecktes Beinheben mit Halt in der Waagerechten
Summary: Die Beinposition im Hang stabilisieren
Purpose: Die Beinposition im Hang stabilisieren
Setup: Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und mit langen Beinen aktiv hängen.
Starting position: Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und mit langen Beinen aktiv hängen.
Ordered execution: 1. Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und mit langen Beinen aktiv hängen.
2. Beide Beine langsam höchstens bis zur Waagerechten heben und kurz halten.
3. Ruhig in die Senkrechte absenken, das Pendeln stoppen und abstellen.
Finish and reset: Ruhig in die Senkrechte absenken, das Pendeln stoppen und abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Arme lang lassen; Erst nach sicherem gestrecktem Beinheben und ohne Schwung üben
Quality criteria: Die Arme lang lassen. Erst nach sicherem gestrecktem Beinheben und ohne Schwung üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Arme lang lassen. Knie beugen und weniger hoch führen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem gestrecktem Beinheben und ohne Schwung üben.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem gestrecktem Beinheben und ohne Schwung üben.
Fallback: Knie beugen und weniger hoch führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hanging straight-leg raise with horizontal pause
Summary: Stabilise leg position in a hang
Purpose: Stabilise leg position in a hang
Setup: Grip a checked reachable bar over a mat overhand and hang actively with long legs.
Starting position: Grip a checked reachable bar over a mat overhand and hang actively with long legs.
Ordered execution: 1. Grip a checked reachable bar over a mat overhand and hang actively with long legs.
2. Raise both legs slowly no higher than horizontal and pause briefly.
3. Lower smoothly to vertical, stop any swing and set the feet down.
Finish and reset: Lower smoothly to vertical, stop any swing and set the feet down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep arms long; Master straight-leg raises first and avoid momentum
Quality criteria: Keep arms long. Master straight-leg raises first and avoid momentum.
Common mistakes and corrections: Control is lost. → Keep arms long. Bend knees and raise less.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master straight-leg raises first and avoid momentum.
Prerequisites: Understand the stop signal. Master straight-leg raises first and avoid momentum.
Fallback: Bend knees and raise less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view, torso vertical. Middle legs straight at right angle, no inversion.'),
  ('named/cedar/backprep-v1.png','a6f592b4bc88b220831981fedfbf6d29f9a7ec7c7f53c5b7ec69187aa3d33528',2146,733,'back lever','3297','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3ffbedc9-c7d0-4bed-ae95-98c2fe75de3a

Category and type: ocr-skill; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Vorbereitung zur rücklings gehaltenen Hangwaage mit Bodenhilfe
Summary: Die Schulterspannung mit den Händen neben den Hüften üben
Purpose: Die Schulterspannung mit den Händen neben den Hüften üben
Setup: Zwischen zwei geprüften niedrigen Ringen auf der Matte stehen und die Ringe neben den Hüften fassen.
Starting position: Zwischen zwei geprüften niedrigen Ringen auf der Matte stehen und die Ringe neben den Hüften fassen.
Ordered execution: 1. Zwischen zwei geprüften niedrigen Ringen auf der Matte stehen und die Ringe neben den Hüften fassen.
2. Die Hände wenige Zentimeter hinter die Hüften führen und die Arme leicht nach unten drücken, beide Füße tragen das Gewicht.
3. Die Hände wieder neben die Hüften führen und die Ringe lösen.
Finish and reset: Die Hände wieder neben die Hüften führen und die Ringe lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberkörper aufrecht halten; Nur nach sicherem Ringstütz und ohne Dehnung vorn in der Schulter üben
Quality criteria: Den Oberkörper aufrecht halten. Nur nach sicherem Ringstütz und ohne Dehnung vorn in der Schulter üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberkörper aufrecht halten. Die Hände neben den Hüften lassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Ringstütz und ohne Dehnung vorn in der Schulter üben.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Ringstütz und ohne Dehnung vorn in der Schulter üben.
Fallback: Die Hände neben den Hüften lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Grounded back lever preparation
Summary: Practise shoulder tension with hands beside the hips
Purpose: Practise shoulder tension with hands beside the hips
Setup: Stand on a mat between two checked low rings and grip them beside the hips.
Starting position: Stand on a mat between two checked low rings and grip them beside the hips.
Ordered execution: 1. Stand on a mat between two checked low rings and grip them beside the hips.
2. Move hands just behind the hips and press the arms gently down while both feet carry the weight.
3. Return hands beside the hips and release the rings.
Finish and reset: Return hands beside the hips and release the rings.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stay upright; Master ring support first and avoid any stretch at the front of the shoulder
Quality criteria: Stay upright. Master ring support first and avoid any stretch at the front of the shoulder.
Common mistakes and corrections: Control is lost. → Stay upright. Keep hands beside the hips.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master ring support first and avoid any stretch at the front of the shoulder.
Prerequisites: Understand the stop signal. Master ring support first and avoid any stretch at the front of the shoulder.
Fallback: Keep hands beside the hips
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Feet on mat, two gymnastic rings beside hips. Show side profile.'),
  ('named/cedar/rollprep-v1.png','0757b637ade73756aeb226bc105a9fc1aef7f5da610d5003586fce65d58ff687',2172,724,'skin the cat','3304','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7b215752-30a2-4cbb-9611-75f69ee884d3

Category and type: grip-rig; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Hüftbeuger / Hip Flexors, secondary: Latissimus / Lats

Movement patterns: Rumpf stabilisieren / Brace, Hängen / Hang

German exercise reference
Name: Knie zur Brust im Hang ohne Überschlag
Summary: Den Beginn einer Hockbewegung im Hang kontrollieren
Purpose: Den Beginn einer Hockbewegung im Hang kontrollieren
Setup: Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und im aktiven Hang beide Knie beugen.
Starting position: Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und im aktiven Hang beide Knie beugen.
Ordered execution: 1. Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und im aktiven Hang beide Knie beugen.
2. Beide Knie mit langen Armen zur Brust führen und deutlich unter den Händen stoppen.
3. Die Knie langsam senken und beide Füße auf der Matte abstellen.
Finish and reset: Die Knie langsam senken und beide Füße auf der Matte abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Blick nach vorn richten; Nur nach sicheren Kniezügen üben und niemals die Beine durch die Arme führen
Quality criteria: Den Blick nach vorn richten. Nur nach sicheren Kniezügen üben und niemals die Beine durch die Arme führen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Blick nach vorn richten. Die Knie nur bis zur Hüfte heben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicheren Kniezügen üben und niemals die Beine durch die Arme führen.
Prerequisites: Stoppsignal verstehen. Nur nach sicheren Kniezügen üben und niemals die Beine durch die Arme führen.
Fallback: Die Knie nur bis zur Hüfte heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hanging knee tuck without inversion
Summary: Control the start of a hanging tuck
Purpose: Control the start of a hanging tuck
Setup: Grip an inspected reachable bar over a mat overhand and bend both knees in active hang.
Starting position: Grip an inspected reachable bar over a mat overhand and bend both knees in active hang.
Ordered execution: 1. Grip an inspected reachable bar over a mat overhand and bend both knees in active hang.
2. Keep the arms long and bring both knees towards the chest, stopping well below the hands.
3. Lower the knees slowly and place both feet on the mat.
Finish and reset: Lower the knees slowly and place both feet on the mat.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Look forward; Master hanging knee raises and never pass the legs between the arms
Quality criteria: Look forward. Master hanging knee raises and never pass the legs between the arms.
Common mistakes and corrections: Control is lost. → Look forward. Lift knees only to hip level.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master hanging knee raises and never pass the legs between the arms.
Prerequisites: Understand the stop signal. Master hanging knee raises and never pass the legs between the arms.
Fallback: Lift knees only to hip level
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Hands on overhead bar with arms straight, hips below shoulders in all views.'),
  ('named/cedar/hangarc-v1.png','5e93fed9b08ad1a091bf9ce149940e57ed3b9cf8cc2f1cdac6ae7317b02796ea',2172,724,'hanging straight twisting leg hip raise','0474','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4bdf90e0-9e0d-4c4f-b950-21e93aa75e5b

Category and type: grip-rig; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Hüftbeuger / Hip Flexors, secondary: Latissimus / Lats

Movement patterns: Rumpf stabilisieren / Brace, Hängen / Hang, Rotieren / Rotate

German exercise reference
Name: Kleiner seitlicher Beinbogen im Hang
Summary: Die Drehung unterhalb der Hüfte dosieren
Purpose: Die Drehung unterhalb der Hüfte dosieren
Setup: An einer geprüften erreichbaren Stange über einer Matte im Obergriff aktiv hängen und beide Beine leicht nach vorn anheben.
Starting position: An einer geprüften erreichbaren Stange über einer Matte im Obergriff aktiv hängen und beide Beine leicht nach vorn anheben.
Ordered execution: 1. An einer geprüften erreichbaren Stange über einer Matte im Obergriff aktiv hängen und beide Beine leicht nach vorn anheben.
2. Beide langen Beine zusammen ein kleines Stück nach rechts führen, ohne die Schultern zu drehen.
3. Zur Mitte zurückkehren, Füße absetzen und links neu beginnen.
Finish and reset: Zur Mitte zurückkehren, Füße absetzen und links neu beginnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Bogen klein halten; Nur nach sicherem Beinheben und ohne Pendeln üben
Quality criteria: Den Bogen klein halten. Nur nach sicherem Beinheben und ohne Pendeln üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Bogen klein halten. Die Knie beugen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Beinheben und ohne Pendeln üben.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Beinheben und ohne Pendeln üben.
Fallback: Die Knie beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small side arc with raised legs in hang
Summary: Control rotation below the hips
Purpose: Control rotation below the hips
Setup: Take an active overhand hang from an inspected reachable bar over a mat and lift both legs slightly forward.
Starting position: Take an active overhand hang from an inspected reachable bar over a mat and lift both legs slightly forward.
Ordered execution: 1. Take an active overhand hang from an inspected reachable bar over a mat and lift both legs slightly forward.
2. Guide the long legs together a little to the right without turning the shoulders.
3. Return to centre, set feet down and restart to the left.
Finish and reset: Return to centre, set feet down and restart to the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the arc small; Master hanging leg raises first and avoid swinging
Quality criteria: Keep the arc small. Master hanging leg raises first and avoid swinging.
Common mistakes and corrections: Control is lost. → Keep the arc small. Bend both knees.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master hanging leg raises first and avoid swinging.
Prerequisites: Understand the stop signal. Master hanging leg raises first and avoid swinging.
Fallback: Bend both knees
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view, long legs only slightly in front, a small sideways shift in middle.'),
  ('named/cedar/pelviclift-v1.png','85fbee25afd57d266861d67a4041e29c383658965d16a5abc4e1a9c169807e9d',2172,724,'suspended reverse crunch','0807','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ff99249d-daaa-49f7-8393-5c03305a6715

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Hüftbeuger / Hip Flexors, secondary: Latissimus / Lats

Movement patterns: Rumpf stabilisieren / Brace, Hängen / Hang

German exercise reference
Name: Kleines Beckenrollen beim Knieheben im Hang
Summary: Den unteren Bauch beim Aufrollen anspannen
Purpose: Den unteren Bauch beim Aufrollen anspannen
Setup: An einer geprüften erreichbaren Stange über einer Matte im aktiven Obergriff hängen und beide Knie bis Hüfthöhe heben.
Starting position: An einer geprüften erreichbaren Stange über einer Matte im aktiven Obergriff hängen und beide Knie bis Hüfthöhe heben.
Ordered execution: 1. An einer geprüften erreichbaren Stange über einer Matte im aktiven Obergriff hängen und beide Knie bis Hüfthöhe heben.
2. Beim Ausatmen das Becken leicht zur Brust rollen, die Knie bleiben gebeugt.
3. Das Becken zurückführen, die Füße senken und sicher abstellen.
Finish and reset: Das Becken zurückführen, die Füße senken und sicher abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern ruhig halten; Erst nach sicheren Kniezügen beginnen und nicht in die Umkehrlage rollen
Quality criteria: Die Schultern ruhig halten. Erst nach sicheren Kniezügen beginnen und nicht in die Umkehrlage rollen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern ruhig halten. Nur ein wenig die Knie anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicheren Kniezügen beginnen und nicht in die Umkehrlage rollen.
Prerequisites: Stoppsignal verstehen. Erst nach sicheren Kniezügen beginnen und nicht in die Umkehrlage rollen.
Fallback: Nur ein wenig die Knie anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small pelvic curl in a hanging knee raise
Summary: Engage the abdominals during a pelvic curl
Purpose: Engage the abdominals during a pelvic curl
Setup: Hang actively with an overhand grip on a checked reachable bar over a mat and lift both knees to hip level.
Starting position: Hang actively with an overhand grip on a checked reachable bar over a mat and lift both knees to hip level.
Ordered execution: 1. Hang actively with an overhand grip on a checked reachable bar over a mat and lift both knees to hip level.
2. Exhale and curl the pelvis slightly towards the chest with knees bent.
3. Uncurl the pelvis, lower the feet and set them down securely.
Finish and reset: Uncurl the pelvis, lower the feet and set them down securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders steady; Master hanging knee raises and never roll into inversion
Quality criteria: Keep shoulders steady. Master hanging knee raises and never roll into inversion.
Common mistakes and corrections: Control is lost. → Keep shoulders steady. Just lift the knees a little.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master hanging knee raises and never roll into inversion.
Prerequisites: Understand the stop signal. Master hanging knee raises and never roll into inversion.
Fallback: Just lift the knees a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Straight arms throughout; small pelvic curl.'),
  ('named/cedar/supportleg-v1.png','516cf11240187b69be84574728442338c34ce2726ee38cdff20555597615192c',1920,819,'vertical leg raise (on parallel bars)','0826','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 238f14a3-312c-4e87-b83c-e1a2741c1426

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Niedriger Barren / Low parallel bars (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Kurzes Beinheben im Barrenstütz
Summary: Die Hüfte im aufrechten Armstütz beugen
Purpose: Die Hüfte im aufrechten Armstütz beugen
Setup: Auf geprüften niedrigen Holmen über einer Matte aufrecht stützen, die Füße knapp über dem Boden.
Starting position: Auf geprüften niedrigen Holmen über einer Matte aufrecht stützen, die Füße knapp über dem Boden.
Ordered execution: 1. Auf geprüften niedrigen Holmen über einer Matte aufrecht stützen, die Füße knapp über dem Boden.
2. Beide Beine mit leicht gebeugten Knien ein kleines Stück nach vorn heben.
3. Die Beine zur Senkrechten zurückführen und beide Füße sicher aufstellen.
Finish and reset: Die Beine zur Senkrechten zurückführen und beide Füße sicher aufstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern von den Ohren fernhalten; Erst nach stabilem Stütz und ohne Schwung beginnen
Quality criteria: Die Schultern von den Ohren fernhalten. Erst nach stabilem Stütz und ohne Schwung beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern von den Ohren fernhalten. Eine Fußspitze am Boden lassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem Stütz und ohne Schwung beginnen.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem Stütz und ohne Schwung beginnen.
Fallback: Eine Fußspitze am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short leg raise in parallel bar support
Summary: Flex the hips in upright arm support
Purpose: Flex the hips in upright arm support
Setup: Support yourself upright on inspected low parallel bars above a mat with feet just clear.
Starting position: Support yourself upright on inspected low parallel bars above a mat with feet just clear.
Ordered execution: 1. Support yourself upright on inspected low parallel bars above a mat with feet just clear.
2. Raise both legs a small distance forward with soft knees.
3. Return the legs to vertical and plant both feet securely.
Finish and reset: Return the legs to vertical and plant both feet securely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders away from the ears; Master steady support first and avoid swinging
Quality criteria: Keep shoulders away from the ears. Master steady support first and avoid swinging.
Common mistakes and corrections: Control is lost. → Keep shoulders away from the ears. Keep one toe grounded.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master steady support first and avoid swinging.
Prerequisites: Understand the stop signal. Master steady support first and avoid swinging.
Fallback: Keep one toe grounded
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Separate parallel bars one either side of body, palms pressing on them. Legs raised forward, not hanging by hands.'),
  ('named/cedar/sidewall-v1.png','3e69686e58e16182772d9af4d61156df92f6c9481562ce65e2cd3a68389e147c',2172,724,'flag','3303','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5eafb961-a511-4732-b12f-f70537ecf7db

Category and type: ocr-skill; skill

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Seitlicher Wandstütz als Vorbereitung zur Fahne
Summary: Den Rumpf gegen seitliches Abknicken stabilisieren
Purpose: Den Rumpf gegen seitliches Abknicken stabilisieren
Setup: Seitlich vor einer festen Wand stehen und den rechten Unterarm auf Schulterhöhe senkrecht anlegen.
Starting position: Seitlich vor einer festen Wand stehen und den rechten Unterarm auf Schulterhöhe senkrecht anlegen.
Ordered execution: 1. Seitlich vor einer festen Wand stehen und den rechten Unterarm auf Schulterhöhe senkrecht anlegen.
2. Die Füße zusammen etwas von der Wand wegsetzen und die rechte Schulter leicht zur Wand führen, der Körper bleibt lang.
3. Mit dem Unterarm zurückdrücken, aufrichten und zur anderen Seite drehen.
Finish and reset: Mit dem Unterarm zurückdrücken, aufrichten und zur anderen Seite drehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schulter und Hüfte in einer Linie halten; Beide Füße tragen das Gewicht und bleiben am Boden
Quality criteria: Schulter und Hüfte in einer Linie halten. Beide Füße tragen das Gewicht und bleiben am Boden.
Common mistakes and corrections: Kontrolle geht verloren. → Schulter und Hüfte in einer Linie halten. Näher an der Wand stehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Füße tragen das Gewicht und bleiben am Boden.
Prerequisites: Stoppsignal verstehen. Beide Füße tragen das Gewicht und bleiben am Boden.
Fallback: Näher an der Wand stehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Side wall support for flag preparation
Summary: Resist side bending of the trunk
Purpose: Resist side bending of the trunk
Setup: Stand side on to a solid wall and rest the right forearm vertically against it at shoulder height.
Starting position: Stand side on to a solid wall and rest the right forearm vertically against it at shoulder height.
Ordered execution: 1. Stand side on to a solid wall and rest the right forearm vertically against it at shoulder height.
2. Step both feet together a little away from the wall and ease the right shoulder towards it with the body long.
3. Press away with the forearm, stand tall and turn to the other side.
Finish and reset: Press away with the forearm, stand tall and turn to the other side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulder and hip aligned; Both feet bear weight and stay on the ground
Quality criteria: Keep shoulder and hip aligned. Both feet bear weight and stay on the ground.
Common mistakes and corrections: Control is lost. → Keep shoulder and hip aligned. Stand closer to the wall.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Both feet bear weight and stay on the ground.
Prerequisites: Understand the stop signal. Both feet bear weight and stay on the ground.
Fallback: Stand closer to the wall
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Standing, visible right forearm against a vertical wall. Feet both grounded.'),
  ('named/cedar/frogrock-v1.png','3eed825c5abf6ee5df56dd483006c70c5d428c15371681a4d449a55ead29eff0',2172,724,'frog planche','3301','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: da7af7a2-3220-46e1-8018-d67c790dbd64

Category and type: ocr-skill; skill

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Trizeps / Triceps

Movement patterns: Balancieren / Balance, Drücken / Push

German exercise reference
Name: Froschstütz mit Bodenkontakt
Summary: Handdruck in der Hocke dosieren
Purpose: Handdruck in der Hocke dosieren
Setup: Auf einer griffigen Matte in eine bequeme Hocke gehen und beide Hände zwischen den Knien fest aufsetzen.
Starting position: Auf einer griffigen Matte in eine bequeme Hocke gehen und beide Hände zwischen den Knien fest aufsetzen.
Ordered execution: 1. Auf einer griffigen Matte in eine bequeme Hocke gehen und beide Hände zwischen den Knien fest aufsetzen.
2. Die Ellenbogen leicht beugen und das Gewicht ein wenig zu den Händen verlagern, die Zehen bleiben aufgesetzt.
3. Das Gewicht zurück auf die Füße verlagern und die Hände entlasten.
Finish and reset: Das Gewicht zurück auf die Füße verlagern und die Hände entlasten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Finger spreizen; Nur bei belastbaren Handgelenken üben und nie beide Füße lösen
Quality criteria: Die Finger spreizen. Nur bei belastbaren Handgelenken üben und nie beide Füße lösen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Finger spreizen. Aus dem Vierfüßlerstand vorlehnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei belastbaren Handgelenken üben und nie beide Füße lösen.
Prerequisites: Stoppsignal verstehen. Nur bei belastbaren Handgelenken üben und nie beide Füße lösen.
Fallback: Aus dem Vierfüßlerstand vorlehnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Grounded frog support
Summary: Control hand pressure in a squat
Purpose: Control hand pressure in a squat
Setup: Squat comfortably on a grippy mat and plant both hands firmly between the knees.
Starting position: Squat comfortably on a grippy mat and plant both hands firmly between the knees.
Ordered execution: 1. Squat comfortably on a grippy mat and plant both hands firmly between the knees.
2. Bend elbows a little and shift weight slightly towards the hands with toes still grounded.
3. Shift weight back onto the feet and unload the hands.
Finish and reset: Shift weight back onto the feet and unload the hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Spread the fingers; Require comfortable wrist loading and keep both feet grounded
Quality criteria: Spread the fingers. Require comfortable wrist loading and keep both feet grounded.
Common mistakes and corrections: Control is lost. → Spread the fingers. Lean forward from all fours.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require comfortable wrist loading and keep both feet grounded.
Prerequisites: Understand the stop signal. Require comfortable wrist loading and keep both feet grounded.
Fallback: Lean forward from all fours
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Low squat. Toes stay firmly planted. No flight.'),
  ('named/cedar/tlean-v1.png','6d4952b11485d0bbdeec782fcf9870cf3a1b19e6b0609af10c8e86fee38ecec7',2172,724,'full maltese','3315','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e145a525-4b32-422c-b8aa-3db0a41d7e13

Category and type: ocr-skill; skill

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Hüftbeuge / Hinge

German exercise reference
Name: Hüftbeuge mit seitlich geöffneten Armen
Summary: Die breite Armposition im Stand halten
Purpose: Die breite Armposition im Stand halten
Setup: Hüftbreit stehen, Knie locker lassen und die Arme seitlich bis Schulterhöhe öffnen.
Starting position: Hüftbreit stehen, Knie locker lassen und die Arme seitlich bis Schulterhöhe öffnen.
Ordered execution: 1. Hüftbreit stehen, Knie locker lassen und die Arme seitlich bis Schulterhöhe öffnen.
2. Mit langem Rücken die Hüfte nach hinten führen und den Oberkörper wenig vorbeugen, beide Arme bleiben seitlich geöffnet.
3. Aus der Hüfte aufrichten und die Arme wieder absenken.
Finish and reset: Aus der Hüfte aufrichten und die Arme wieder absenken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schulterblätter ruhig führen; Freien Armraum prüfen und nur bei sicherem Stand vorbeugen
Quality criteria: Die Schulterblätter ruhig führen. Freien Armraum prüfen und nur bei sicherem Stand vorbeugen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schulterblätter ruhig führen. Die Arme tiefer halten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Freien Armraum prüfen und nur bei sicherem Stand vorbeugen.
Prerequisites: Stoppsignal verstehen. Freien Armraum prüfen und nur bei sicherem Stand vorbeugen.
Fallback: Die Arme tiefer halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hip hinge with arms in a T
Summary: Maintain a wide arm position while standing
Purpose: Maintain a wide arm position while standing
Setup: Stand hip-width apart with soft knees and open both arms sideways to shoulder height.
Starting position: Stand hip-width apart with soft knees and open both arms sideways to shoulder height.
Ordered execution: 1. Stand hip-width apart with soft knees and open both arms sideways to shoulder height.
2. Send the hips back with a long spine and lean the torso slightly forward with arms still wide.
3. Stand tall from the hips and lower the arms.
Finish and reset: Stand tall from the hips and lower the arms.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulder blades steady; Check arm clearance and hinge only from steady footing
Quality criteria: Keep shoulder blades steady. Check arm clearance and hinge only from steady footing.
Common mistakes and corrections: Control is lost. → Keep shoulder blades steady. Hold the arms lower.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check arm clearance and hinge only from steady footing.
Prerequisites: Understand the stop signal. Check arm clearance and hinge only from steady footing.
Fallback: Hold the arms lower
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both arms spread sideways to form a T in middle. Slight hip hinge.'),
  ('named/cedar/longlean-v1.png','0b0bd3060f9e37bdcc247dc04fe22cadd74d5a97d7fa08f5e9f3fe9622c70f32',2172,724,'full planche','3299','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4a1c7f3b-1906-47d0-857a-a03e1db5228c

Category and type: ocr-skill; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Brust / Chest, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Vorverlagerung im langen Stütz mit geschlossenen Füßen
Summary: Die Schulterlast bei festem Fußkontakt kontrollieren
Purpose: Die Schulterlast bei festem Fußkontakt kontrollieren
Setup: Auf einer griffigen Matte den hohen Stütz mit geschlossenen Füßen einnehmen, Hände unter den Schultern.
Starting position: Auf einer griffigen Matte den hohen Stütz mit geschlossenen Füßen einnehmen, Hände unter den Schultern.
Ordered execution: 1. Auf einer griffigen Matte den hohen Stütz mit geschlossenen Füßen einnehmen, Hände unter den Schultern.
2. Den Körper als Einheit wenige Zentimeter nach vorn schieben und beide Fußspitzen auf der Matte lassen.
3. Zur Mitte zurückkehren und beide Knie absetzen.
Finish and reset: Zur Mitte zurückkehren und beide Knie absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Boden gleichmäßig wegdrücken; Nur nach sicherem Stütz mit kniender Vorverlagerung und ohne Handgelenkdruck üben
Quality criteria: Den Boden gleichmäßig wegdrücken. Nur nach sicherem Stütz mit kniender Vorverlagerung und ohne Handgelenkdruck üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Boden gleichmäßig wegdrücken. Die Knie ablegen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Stütz mit kniender Vorverlagerung und ohne Handgelenkdruck üben.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Stütz mit kniender Vorverlagerung und ohne Handgelenkdruck üben.
Fallback: Die Knie ablegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Feet-together planche lean with toe support
Summary: Control shoulder loading while maintaining toe contact
Purpose: Control shoulder loading while maintaining toe contact
Setup: Take a high plank on a grippy mat with feet together and hands beneath shoulders.
Starting position: Take a high plank on a grippy mat with feet together and hands beneath shoulders.
Ordered execution: 1. Take a high plank on a grippy mat with feet together and hands beneath shoulders.
2. Shift the body a few centimetres forward as a unit with both toes on the mat.
3. Return to centre and rest both knees down.
Finish and reset: Return to centre and rest both knees down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Press the ground away evenly; Master kneeling leans first and avoid wrist discomfort
Quality criteria: Press the ground away evenly. Master kneeling leans first and avoid wrist discomfort.
Common mistakes and corrections: Control is lost. → Press the ground away evenly. Rest the knees down.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master kneeling leans first and avoid wrist discomfort.
Prerequisites: Understand the stop signal. Master kneeling leans first and avoid wrist discomfort.
Fallback: Rest the knees down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Feet together and toes planted, straight-arm high plank. Knees rest last.'),
  ('named/cedar/wallpike-v1.png','4d3d891879e78fe4357aa77fd9ea411f9957f9226c3bfb86c37f04d54ea6a546',2172,724,'handstand','3302','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7d9c7000-3281-4127-9549-6a11c21219bc

Category and type: ocr-skill; skill

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Drücken / Push

German exercise reference
Name: Handstandvorbereitung mit den Händen an der Wand
Summary: Den Schulterwinkel mit festem Stand öffnen
Purpose: Den Schulterwinkel mit festem Stand öffnen
Setup: Beide Handflächen auf Brusthöhe an eine feste Wand legen und die Füße einen Schritt zurücksetzen.
Starting position: Beide Handflächen auf Brusthöhe an eine feste Wand legen und die Füße einen Schritt zurücksetzen.
Ordered execution: 1. Beide Handflächen auf Brusthöhe an eine feste Wand legen und die Füße einen Schritt zurücksetzen.
2. Die Hüften nach hinten führen und den Brustkorb zwischen den langen Armen leicht senken.
3. Die Knie etwas beugen, zur Wand treten und aufrichten.
Finish and reset: Die Knie etwas beugen, zur Wand treten und aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken lang lassen; Beide Füße bleiben auf dem Boden und der Kopf berührt die Wand nicht
Quality criteria: Den Nacken lang lassen. Beide Füße bleiben auf dem Boden und der Kopf berührt die Wand nicht.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken lang lassen. Weniger weit zurücktreten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Füße bleiben auf dem Boden und der Kopf berührt die Wand nicht.
Prerequisites: Stoppsignal verstehen. Beide Füße bleiben auf dem Boden und der Kopf berührt die Wand nicht.
Fallback: Weniger weit zurücktreten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Handstand preparation with hands on a wall
Summary: Open the shoulder angle from stable footing
Purpose: Open the shoulder angle from stable footing
Setup: Set both palms on a solid wall at chest height and step back.
Starting position: Set both palms on a solid wall at chest height and step back.
Ordered execution: 1. Set both palms on a solid wall at chest height and step back.
2. Send hips back and lower the chest gently between the long arms.
3. Soften the knees, step towards the wall and stand tall.
Finish and reset: Soften the knees, step towards the wall and stand tall.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Keep feet grounded and head clear of the wall
Quality criteria: Keep the neck long. Keep feet grounded and head clear of the wall.
Common mistakes and corrections: Control is lost. → Keep the neck long. Take a shorter step back.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep feet grounded and head clear of the wall.
Prerequisites: Understand the stop signal. Keep feet grounded and head clear of the wall.
Fallback: Take a shorter step back
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hands pressed on wall, feet always grounded. No inversion.'),
  ('named/cedar/pikebend-v1.png','7d2a88d68fcf89f83e0e4835dcefb8ed58bd7b1e8596c6e9e3132478507f8d8d',2172,724,'handstand push-up','0471','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 504b05b7-7a3d-46cd-9a67-967d94906476

Category and type: ocr-skill; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Brust / Chest, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Kurzer Schulterdruck aus dem Kniestand mit hoher Hüfte
Summary: Den Druck über die Arme vor dem Handstandliegestütz steuern
Purpose: Den Druck über die Arme vor dem Handstandliegestütz steuern
Setup: Auf einer griffigen Matte aus dem Vierfüßlerstand die Hüfte nach hinten oben schieben und die Hände fest aufsetzen.
Starting position: Auf einer griffigen Matte aus dem Vierfüßlerstand die Hüfte nach hinten oben schieben und die Hände fest aufsetzen.
Ordered execution: 1. Auf einer griffigen Matte aus dem Vierfüßlerstand die Hüfte nach hinten oben schieben und die Hände fest aufsetzen.
2. Bei aufliegenden Knien die Ellenbogen wenig beugen und den Kopf mit Abstand zur Matte zwischen die Hände führen.
3. Die Arme strecken und das Gesäß Richtung Fersen führen.
Finish and reset: Die Arme strecken und das Gesäß Richtung Fersen führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme nahezu senkrecht halten; Nur nach sicherem Schulterstütz und ohne Kopfkontakt üben
Quality criteria: Die Unterarme nahezu senkrecht halten. Nur nach sicherem Schulterstütz und ohne Kopfkontakt üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme nahezu senkrecht halten. Die Ellenbogen gestreckt lassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Schulterstütz und ohne Kopfkontakt üben.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Schulterstütz und ohne Kopfkontakt üben.
Fallback: Die Ellenbogen gestreckt lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short kneeling pike press with hips high
Summary: Control arm loading before handstand push-ups
Purpose: Control arm loading before handstand push-ups
Setup: Start on all fours on a grippy mat, send hips back and up and plant palms firmly.
Starting position: Start on all fours on a grippy mat, send hips back and up and plant palms firmly.
Ordered execution: 1. Start on all fours on a grippy mat, send hips back and up and plant palms firmly.
2. Keep knees grounded, bend elbows a little and guide the head between the hands well clear of the mat.
3. Press to long arms and ease hips towards the heels.
Finish and reset: Press to long arms and ease hips towards the heels.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep forearms nearly upright; Master shoulder support first and avoid head contact
Quality criteria: Keep forearms nearly upright. Master shoulder support first and avoid head contact.
Common mistakes and corrections: Control is lost. → Keep forearms nearly upright. Keep elbows straight.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master shoulder support first and avoid head contact.
Prerequisites: Understand the stop signal. Master shoulder support first and avoid head contact.
Fallback: Keep elbows straight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both knees firmly grounded. Head remains well above mat throughout.'),
  ('named/cedar/kneelean-v1.png','818a8623a815361bd25d802df9e1446f51c7f53938f6b54a67df7558bfa94a7e',2172,724,'lean planche','3300','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7d8ab801-cf1a-4c17-bd9a-840a28a3d4ed

Category and type: ocr-skill; skill

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Vorverlagerung im knienden Stütz
Summary: Den Druck auf die Hände langsam erhöhen
Purpose: Den Druck auf die Hände langsam erhöhen
Setup: Auf einer griffigen Matte im Kniestütz die Hände unter den Schultern aufsetzen und die Hüfte strecken.
Starting position: Auf einer griffigen Matte im Kniestütz die Hände unter den Schultern aufsetzen und die Hüfte strecken.
Ordered execution: 1. Auf einer griffigen Matte im Kniestütz die Hände unter den Schultern aufsetzen und die Hüfte strecken.
2. Die Schultern nur wenig nach vorn verlagern, beide Knie und Hände bleiben fest auf der Matte.
3. Über die Hände zurückschieben und im Vierfüßlerstand pausieren.
Finish and reset: Über die Hände zurückschieben und im Vierfüßlerstand pausieren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen nicht überstrecken; Bei Druckschmerz in Händen oder Schultern sofort entlasten
Quality criteria: Die Ellenbogen nicht überstrecken. Bei Druckschmerz in Händen oder Schultern sofort entlasten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen nicht überstrecken. Im Vierfüßlerstand bleiben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Bei Druckschmerz in Händen oder Schultern sofort entlasten.
Prerequisites: Stoppsignal verstehen. Bei Druckschmerz in Händen oder Schultern sofort entlasten.
Fallback: Im Vierfüßlerstand bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Kneeling planche lean
Summary: Increase hand pressure gradually
Purpose: Increase hand pressure gradually
Setup: Take a kneeling plank on a grippy mat with hands beneath shoulders and hips extended.
Starting position: Take a kneeling plank on a grippy mat with hands beneath shoulders and hips extended.
Ordered execution: 1. Take a kneeling plank on a grippy mat with hands beneath shoulders and hips extended.
2. Shift shoulders slightly forward with both knees and hands planted on the mat.
3. Press back through the hands and rest on all fours.
Finish and reset: Press back through the hands and rest on all fours.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Avoid locking the elbows back; Unload immediately for pressure pain in hands or shoulders
Quality criteria: Avoid locking the elbows back. Unload immediately for pressure pain in hands or shoulders.
Common mistakes and corrections: Control is lost. → Avoid locking the elbows back. Stay on all fours.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Unload immediately for pressure pain in hands or shoulders.
Prerequisites: Understand the stop signal. Unload immediately for pressure pain in hands or shoulders.
Fallback: Stay on all fours
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Knees always touching mat, straight-arm kneeling plank shifting forward.'),
  ('named/cedar/straddlesit-v1.png','7acb6778761bde31818faa4daa51b23231a4aec3381eecc095b5eebbd0449bf5',2172,724,'stalder press','3291','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: dd0e53ef-229f-421d-8334-b6f18a70c0a3

Category and type: ocr-skill; skill

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Einzelnes Beinheben im Grätschsitz mit Handstütz
Summary: Die Hüftbeugung vor dem Stalderstütz üben
Purpose: Die Hüftbeugung vor dem Stalderstütz üben
Setup: Auf einer Matte mit mäßig geöffneten Beinen aufrecht sitzen und beide Handflächen vor der Hüfte aufsetzen.
Starting position: Auf einer Matte mit mäßig geöffneten Beinen aufrecht sitzen und beide Handflächen vor der Hüfte aufsetzen.
Ordered execution: 1. Auf einer Matte mit mäßig geöffneten Beinen aufrecht sitzen und beide Handflächen vor der Hüfte aufsetzen.
2. Die Hände leicht in die Matte drücken und die rechte Ferse mit langem Bein kurz anheben.
3. Die Ferse ablegen, die Hände entlasten und die Seite wechseln.
Finish and reset: Die Ferse ablegen, die Hände entlasten und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken lang halten; Das Gesäß bleibt auf der Matte und die Grätsche bequem
Quality criteria: Den Rücken lang halten. Das Gesäß bleibt auf der Matte und die Grätsche bequem.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken lang halten. Das Knie leicht beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Gesäß bleibt auf der Matte und die Grätsche bequem.
Prerequisites: Stoppsignal verstehen. Das Gesäß bleibt auf der Matte und die Grätsche bequem.
Fallback: Das Knie leicht beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single leg lift in supported straddle sit
Summary: Practise hip flexion for Stalder support
Purpose: Practise hip flexion for Stalder support
Setup: Sit upright on a mat with legs moderately apart and both palms planted in front of the hips.
Starting position: Sit upright on a mat with legs moderately apart and both palms planted in front of the hips.
Ordered execution: 1. Sit upright on a mat with legs moderately apart and both palms planted in front of the hips.
2. Press hands lightly into the mat and raise the right heel briefly with a long leg.
3. Rest the heel down, unload hands and switch sides.
Finish and reset: Rest the heel down, unload hands and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the back long; Keep hips seated and use a comfortable straddle
Quality criteria: Keep the back long. Keep hips seated and use a comfortable straddle.
Common mistakes and corrections: Control is lost. → Keep the back long. Bend the knee a little.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep hips seated and use a comfortable straddle.
Prerequisites: Understand the stop signal. Keep hips seated and use a comfortable straddle.
Fallback: Bend the knee a little
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Front view, sitting with legs spread, hips always on mat, only one foot lifted.'),
  ('named/cedar/widepress-v1.png','ada46523beda195103ba649fca09fddbc5b83ee2a45f79af2ec11f8437d75b6c',2172,724,'straddle maltese','3314','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5ce32d48-0ec1-4fca-bd1d-6077a0bc02df

Category and type: ocr-skill; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Ringdruck im Grätschstand mit Bodenhilfe
Summary: Die Ringe neben dem Körper bei breitem Stand stabilisieren
Purpose: Die Ringe neben dem Körper bei breitem Stand stabilisieren
Setup: Auf einer Matte mit breitem stabilem Stand zwei geprüfte niedrige Ringe neben den Hüften fassen.
Starting position: Auf einer Matte mit breitem stabilem Stand zwei geprüfte niedrige Ringe neben den Hüften fassen.
Ordered execution: 1. Auf einer Matte mit breitem stabilem Stand zwei geprüfte niedrige Ringe neben den Hüften fassen.
2. Die Ringe nur wenig nach außen führen und leicht nach unten drücken, beide Füße tragen weiter das Gewicht.
3. Die Ringe zurück an die Hüften führen und erst dann lösen.
Finish and reset: Die Ringe zurück an die Hüften führen und erst dann lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern tief halten; Nur nach sicherem Ringstütz und ohne weites Öffnen der Arme üben
Quality criteria: Die Schultern tief halten. Nur nach sicherem Ringstütz und ohne weites Öffnen der Arme üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern tief halten. Die Ringe direkt neben den Hüften halten.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Ringstütz und ohne weites Öffnen der Arme üben.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Ringstütz und ohne weites Öffnen der Arme üben.
Fallback: Die Ringe direkt neben den Hüften halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Grounded straddle ring press
Summary: Stabilise rings beside the body in a wide stance
Purpose: Stabilise rings beside the body in a wide stance
Setup: Take a steady wide stance on a mat and grip two checked low rings beside the hips.
Starting position: Take a steady wide stance on a mat and grip two checked low rings beside the hips.
Ordered execution: 1. Take a steady wide stance on a mat and grip two checked low rings beside the hips.
2. Guide rings just slightly outward and press gently down while both feet carry the weight.
3. Return rings beside the hips before letting go.
Finish and reset: Return rings beside the hips before letting go.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders low; Master ring support first and avoid a wide arm spread
Quality criteria: Keep shoulders low. Master ring support first and avoid a wide arm spread.
Common mistakes and corrections: Control is lost. → Keep shoulders low. Keep rings next to hips.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master ring support first and avoid a wide arm spread.
Prerequisites: Understand the stop signal. Master ring support first and avoid a wide arm spread.
Fallback: Keep rings next to hips
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hands in low gymnastics rings at hip height, feet spread firmly planted on mat.'),
  ('named/cedar/widelean-v1.png','3d927d66f74fb49f558dc49732eafb12873bce7f2bff03ddff2823f7addfeced',2172,724,'straddle planche','3298','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e5d6fbc6-8d7d-4591-972d-069a512cbc5e

Category and type: ocr-skill; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Brust / Chest, secondary: Core / Core, secondary: Hüfte / Hips, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Vorverlagerung im Stütz mit breiten Füßen
Summary: Den Stütz mit geöffneter Beinstellung kontrollieren
Purpose: Den Stütz mit geöffneter Beinstellung kontrollieren
Setup: Auf einer griffigen Matte im hohen Stütz die Füße breiter als die Hüften aufstellen.
Starting position: Auf einer griffigen Matte im hohen Stütz die Füße breiter als die Hüften aufstellen.
Ordered execution: 1. Auf einer griffigen Matte im hohen Stütz die Füße breiter als die Hüften aufstellen.
2. Den Körper mit langen Armen wenig vorverlagern, die Fußspitzen bleiben breit aufgesetzt.
3. Zur Mitte zurückkehren und die Knie sanft ablegen.
Finish and reset: Zur Mitte zurückkehren und die Knie sanft ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüften auf gleicher Höhe halten; Nur nach sicherem Kniestütz und ohne Abheben der Füße üben
Quality criteria: Die Hüften auf gleicher Höhe halten. Nur nach sicherem Kniestütz und ohne Abheben der Füße üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüften auf gleicher Höhe halten. Die Knie ablegen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Kniestütz und ohne Abheben der Füße üben.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Kniestütz und ohne Abheben der Füße üben.
Fallback: Die Knie ablegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide-foot planche lean with toe support
Summary: Control support with the feet spread
Purpose: Control support with the feet spread
Setup: Take a high plank on a grippy mat with feet wider than hips.
Starting position: Take a high plank on a grippy mat with feet wider than hips.
Ordered execution: 1. Take a high plank on a grippy mat with feet wider than hips.
2. Shift the body slightly forward with arms long and toes still planted wide.
3. Return to centre and gently rest the knees down.
Finish and reset: Return to centre and gently rest the knees down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips level; Master kneeling support and keep feet grounded
Quality criteria: Keep hips level. Master kneeling support and keep feet grounded.
Common mistakes and corrections: Control is lost. → Keep hips level. Rest the knees down.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master kneeling support and keep feet grounded.
Prerequisites: Understand the stop signal. Master kneeling support and keep feet grounded.
Fallback: Rest the knees down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Three-quarter view. Wide feet planted, only shoulders advance over hands.'),
  ('named/cedar/leanbend-v1.png','92a4e9c83921474e49d975e91d758933e9efb1b3f84457f5672f36460c88afda',2172,724,'stretched full planche push-up','3327','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 28b3e94c-81fc-4bea-a7e8-ac2661e3b2c5

Category and type: ocr-skill; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Kurze Armbeuge im vorgeneigten Stütz
Summary: Den Handdruck beim Beugen der Arme halten
Purpose: Den Handdruck beim Beugen der Arme halten
Setup: Auf einer griffigen Matte im hohen Stütz mit festen Fußspitzen die Schultern wenig vor die Hände schieben.
Starting position: Auf einer griffigen Matte im hohen Stütz mit festen Fußspitzen die Schultern wenig vor die Hände schieben.
Ordered execution: 1. Auf einer griffigen Matte im hohen Stütz mit festen Fußspitzen die Schultern wenig vor die Hände schieben.
2. Die Ellenbogen nur wenig beugen und die Brust kontrolliert senken.
3. Gleichmäßig nach oben drücken, die Schultern zurückführen und beide Knie ablegen.
Finish and reset: Gleichmäßig nach oben drücken, die Schultern zurückführen und beide Knie ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Körper in einer Linie führen; Nur nach sicherer Vorverlagerung und ohne Abheben der Füße üben
Quality criteria: Den Körper in einer Linie führen. Nur nach sicherer Vorverlagerung und ohne Abheben der Füße üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Körper in einer Linie führen. Die Knie durchgehend ablegen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherer Vorverlagerung und ohne Abheben der Füße üben.
Prerequisites: Stoppsignal verstehen. Nur nach sicherer Vorverlagerung und ohne Abheben der Füße üben.
Fallback: Die Knie durchgehend ablegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow forward-lean push-up
Summary: Maintain palm pressure while bending the arms
Purpose: Maintain palm pressure while bending the arms
Setup: Start in high plank on a grippy mat with toes planted and shift shoulders slightly ahead of hands.
Starting position: Start in high plank on a grippy mat with toes planted and shift shoulders slightly ahead of hands.
Ordered execution: 1. Start in high plank on a grippy mat with toes planted and shift shoulders slightly ahead of hands.
2. Bend elbows a little and lower the chest under control.
3. Press up evenly, move shoulders back and set both knees down.
Finish and reset: Press up evenly, move shoulders back and set both knees down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Maintain a straight body line; Master the supported lean first and keep feet grounded
Quality criteria: Maintain a straight body line. Master the supported lean first and keep feet grounded.
Common mistakes and corrections: Control is lost. → Maintain a straight body line. Leave both knees down.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master the supported lean first and keep feet grounded.
Prerequisites: Understand the stop signal. Master the supported lean first and keep feet grounded.
Fallback: Leave both knees down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Planted feet and shoulders slightly in front of palms. Knees lower last.'),
  ('named/cedar/chairraise-v1.png','ea1dc195bbce5e846200b84f2b0e4272b4117fe068758531fc828ba3df6d3ced',1920,819,'captains chair straight leg raise','2963','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3b115a15-f18b-41a2-bbee-0459fefcc9b5

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable false.

Equipment: Beinhebeständer mit Rücken- und Unterarmpolstern / Padded captain’s chair (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Gestrecktes Beinheben am Gerät mit Unterarmpolstern
Summary: Das Becken beim Beinheben am Gerät stabilisieren
Purpose: Das Becken beim Beinheben am Gerät stabilisieren
Setup: Am geprüften Beinhebeständer im Studio auf die Trittflächen steigen, Rücken ans Polster lehnen, Unterarme auflegen und Griffe fassen.
Starting position: Am geprüften Beinhebeständer im Studio auf die Trittflächen steigen, Rücken ans Polster lehnen, Unterarme auflegen und Griffe fassen.
Ordered execution: 1. Am geprüften Beinhebeständer im Studio auf die Trittflächen steigen, Rücken ans Polster lehnen, Unterarme auflegen und Griffe fassen.
2. Die Füße von den Tritten lösen und beide langen Beine ohne Schwung nur so weit anheben, wie der Rücken am Polster bleibt.
3. Die Beine langsam senken und vor dem Loslassen beide Füße wieder sicher auf die Tritte stellen.
Finish and reset: Die Beine langsam senken und vor dem Loslassen beide Füße wieder sicher auf die Tritte stellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken lang lassen; Nur nach Einweisung und mit passenden Rücken- und Unterarmpolstern üben
Quality criteria: Den Nacken lang lassen. Nur nach Einweisung und mit passenden Rücken- und Unterarmpolstern üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken lang lassen. Die Knie beugen und weniger hoch führen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach Einweisung und mit passenden Rücken- und Unterarmpolstern üben.
Prerequisites: Stoppsignal verstehen. Nur nach Einweisung und mit passenden Rücken- und Unterarmpolstern üben.
Fallback: Die Knie beugen und weniger hoch führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Straight-leg raise at a padded captain’s chair
Summary: Stabilise the pelvis during a machine-supported leg raise
Purpose: Stabilise the pelvis during a machine-supported leg raise
Setup: Step onto the checked gym station footrests, place the back against the pad, support both forearms on the pads and grip the handles.
Starting position: Step onto the checked gym station footrests, place the back against the pad, support both forearms on the pads and grip the handles.
Ordered execution: 1. Step onto the checked gym station footrests, place the back against the pad, support both forearms on the pads and grip the handles.
2. Clear the steps and raise both long legs only as far as the back stays against the pad without swinging.
3. Lower slowly and plant both feet on the steps before releasing the handles.
Finish and reset: Lower slowly and plant both feet on the steps before releasing the handles.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Require equipment instruction and correctly fitted back and forearm pads
Quality criteria: Keep the neck long. Require equipment instruction and correctly fitted back and forearm pads.
Common mistakes and corrections: Control is lost. → Keep the neck long. Bend knees and raise less.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require equipment instruction and correctly fitted back and forearm pads.
Prerequisites: Understand the stop signal. Require equipment instruction and correctly fitted back and forearm pads.
Fallback: Bend knees and raise less
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Real captain’s chair gym station with upright padded backrest, two padded forearm rests, two upright grips and steps for feet. Middle: legs lifted forward with back on cushion.')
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
INSERT INTO schema_migrations(version,name) VALUES (118,'outdoor_bodyweight');
