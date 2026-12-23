-- DuckDB rewrites referenced rows when an indexed column changes. Temporarily
-- remove only the three non-unique lookup indexes, leaving all keys intact.
DROP INDEX IF EXISTS exercises_category_idx;
DROP INDEX IF EXISTS exercises_default_phase_idx;

DROP INDEX IF EXISTS exercise_media_assets_primary_idx;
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

-- Match only known, unedited imports. A prior machine equipment conversion
-- is not approval of the new movement or its illustrations.
CREATE TEMP TABLE legacy_art AS SELECT * FROM (VALUES
  ('alternating bear crawl','named/stations/import-bear-crawl-v1.png','6520195f01b3ace180a030f0353f1ab9311f6996369aab4e187f31f4f98218d2','pending','unreviewed',0),
  ('band bicycle crunch','named/3470a286-5475-4249-8f61-d658c35da493/p1-regenerated.png','f24deb2df798a0f90fb4ffc5595879e1acac2682d02e003d5be8f597cee3e802','pending','unreviewed',0),
  ('band reverse fly','named/2028f56d-700c-48c3-afaf-69dc6fb5df4b/12-resistance-band-pull-apart.png','5b686a15e473e3f743d1b745c826b65b1fea896dd8858a1b669a6dce3505e72a','approved','unreviewed',0),
  ('barbell lateral lunge','named/219caf49-6101-4445-86fa-e91498d5c820/63-lateral-lunges.png','bdef568053f2c7c5a61cc6a5deb3ced9526ccf379358af4f0c131f307307b18a','pending','needs_changes',0),
  ('barbell lateral lunge','named/219caf49-6101-4445-86fa-e91498d5c820/p1-regenerated.png','5d18df4bcc7512e77bb3ba0ab56fe37ab96e7e9427431f4b1dd6a79e3f542afa','pending','unreviewed',1),
  ('barbell reverse wrist curl - prone variation','eccf8c2d-90dc-4f60-80e5-5b9abe6164a9/6bed332b-121e-462b-a44d-da12b4a638f4.png','aaf9cf620a769514fe73b82797834cbdae6eb39eabf3b8fa10d4bb43ac144002','pending','unreviewed',1),
  ('clock push-up extreme','e70e32ff-4e84-4506-b4c3-a2fd00e5064c/648441bb-995a-411a-b42c-62156ea82397.png','240cf815a4b4a358a0abbf9fee462e6bc2898b41926274298efb9ceb6750525e','pending','unreviewed',1),
  ('decline push-up','named/77a30ecb-aa88-4639-a1ca-00e55b96a84d/p1-regenerated.png','d8e71d2aa9eb1647b5f73cfb0ffbc520b826c4e86776b21731acc794bac2e2be','pending','unreviewed',1),
  ('diamond push-up','named/c5a35b12-005a-4dc6-b3b6-c1d3b89114cf/40-diamond-push-ups.png','4d7f578c0cfd9cde7e03b5cfcc2d54c5bc2b0f2e1cb1c60ea29a5b52c2cd4db3','pending','unreviewed',0),
  ('diamond push-up','named/c5a35b12-005a-4dc6-b3b6-c1d3b89114cf/p1-regenerated.png','f7f504b4c835260790e52fe31652959b3c8e11f4c64580212b596e5e928e33ac','pending','unreviewed',0),
  ('dumbbell romanian deadlift','named/f78dea7e-040a-46f5-a496-fb92d5cf3874/03-sandbag-romanian-deadlift.png','b63373e0baaefebc8c71364062de25a5f1fefe4e37f56ca3c157ff273df3f9fb','pending','needs_changes',0),
  ('dumbbell single arm overhead carry','named/0e0075a3-de48-412a-8b65-ac521b6b8849/80-overhead-carry.png','0ade6c1856738d315d0f09665cd730939248c2e5e4332a4ae772c98960b90cf6','pending','needs_changes',0),
  ('dumbbell single arm overhead carry','named/0e0075a3-de48-412a-8b65-ac521b6b8849/p1-regenerated.png','097b48bd11e217e091c592f810f352d76762f921d07564b52e9ac9996b6a1744','pending','unreviewed',0),
  ('flutter kicks','named/2b1793b5-eb3a-4473-b117-13de0db9aa66/52-flutter-kicks.png','4f8f0c578ebb89b106fc6949a4743d69f10ad2a44f007a4b1db4a321c7becf4f','pending','unreviewed',1),
  ('flutter kicks','named/2b1793b5-eb3a-4473-b117-13de0db9aa66/p1-regenerated.png','bc264ffa040b53e6320aafce1c0fb4b220e869b17e8aab0e02796f5e5a898b0d','pending','unreviewed',0),
  ('kipping muscle up with triple','7d4b770d-ab87-4e75-9df2-735a97c036d0/0cf89175-fc3b-443e-ae2a-7313815611f3.png','e54cd668b2591564241a357855fcbc0e2691090f69678d9e576c2e7683777610','pending','unreviewed',1),
  ('march sit (wall)','named/979275ec-6996-4ffa-aa95-75e59f637f41/65-wall-sit.png','51072e8da0e178913fa835b188e9dbf1af02fab3e62ede4420693e4ab332a6a0','pending','needs_changes',0),
  ('medicine ball overhead slam','named/0712f4fb-0121-4db5-8463-247be8aff6a0/02-medicine-ball-slam.png','eaa529b24467e68108806089b2c944a0c95b741610620e505d0dfc00a556c592','approved','unreviewed',0),
  ('resistance band seated chest press','named/5aaa8302-a8e1-4f19-998c-7e7bfbd5a4f0/04-resistance-band-chest-press.png','0fa38f4e8ca0a53d56e5816eb4de8552e75259547945527cc8d636690186cbe9','pending','needs_changes',0),
  ('resistance band seated shoulder press','named/7bfa6743-4407-4957-a121-2d30fe29d07a/11-resistance-band-overhead-press.png','3a461d75f558e957ab933abf882069277f95677d0ad847de20203307e539e135','pending','needs_changes',0),
  ('superman push-up','named/59f41ed7-98bc-49fd-9bca-40f522e0f87b/48-superman.png','4460893b27660d73f0b9b313eb1ef1a74b18ff02c4a966fa2c0704a625de2303','pending','unreviewed',1),
  ('weighted tricep dips','named/6044f6f6-abd3-4a38-a279-ed248d844255/66-tricep-dips.png','2cca9e2c68e52ed0cf96731e1aa180e2afcbf9d28df98bdba2435b848756b1a7','pending','needs_changes',0)
) a(original,file_key,digest,state,alignment,mismatch);

CREATE TEMP TABLE selected_imports AS
SELECT e.id,x.*
FROM raw_imports e JOIN (VALUES
  ('alternating bear crawl','56cd30aa41163fbe523dfc56d06133942176677b85b132fad534a1e4ccd971d9','gTGciXz','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('band bicycle crunch','d9e959e0b5022231b41a678eb06cff7a168c831739541b1b157359c088a97fa8','0972','resistance-band','resistance-band','approved','resistance-band','low'),
  ('band reverse fly','a79832a69f663a71f0ca8967a85d25fd147f3af22b64b65a14301b2ad0bab2ff','0993','resistance-band','resistance-band','approved','resistance-band','low'),
  ('barbell lateral lunge','716f04fbf154966c088984a9397d5915783596066da1d1b923073c3052dbbddb','1410','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell reverse wrist curl - prone variation','808b3a242b5894c9a3213193a68501aec318fddbd21b67675c6c2e7c7b10fe1a','YA2HKGz','external-barbell',NULL,'approved','sandbag','low'),
  ('barbell wrist curl','349179eae03364e880c119a68af2decba9b8ef3fec2b774680bc6bbf4aade8bc','0079','external-barbell',NULL,'approved','sandbag','low'),
  ('bench dip (knees bent)','a421bf81ef819712ed4c14a29a7f44290bb7c65cf6573d853632924200e4f084','0129','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('bench dip on floor','f6a678f0291a9455af7dc0c9a1a2cc80f65ca97107d6b8abae2773a0603a0f08','1399','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('chest dip','66f697d1eb6458ae785f56afaa70fb58224da46991d401b4d57d2e7e2d55f2b1','0251','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('chest dip (on dip-pull-up cage)','026da341dec91c86b5bcc8a9afebeaf0a6b512d454e09f44f527e56fcdddb538','1430','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('chest dip on straight bar','994e5a08a4ee49a7393a109392364342cd77f411b070dbaf5b17f597856b4a43','2462','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('clock push-up extreme','6540d5dd5296cd0b3a59a3ecab6d4e072f03d8f2b8a27b9e3bd7cbcfd4c35f8f','xOXZJRZ','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('decline push-up','1e2e9b40dcfb2f92314c3aeca28eaa4058ef6a060feb19627f72185072221ee7','0279','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('diamond push-up','9d09ece8d505f8f248333a528783511fd9ca992b62d8c29f25feb1f3123ba6f0','0283','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('dumbbell reverse wrist curl','d1dfce4f5004502943fee1081b20fd5d22ff0efbe8be8dc14f44b58e5f0a8dc1','0385','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell romanian deadlift','85e09735f36ed8181bde3f4da91ace1af7a9feafa03de01f65d62d323dd2e163','1459','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell seated palms up wrist curl','f14b86a370571f32f3b9a69af97f264b15db93bfa5ba963260502eec644e43ff','0401','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('dumbbell single arm overhead carry','ad1a0112a8c66a43149f5647a5102eb8bb147f95dc620d63a9257d58875dfc58','3548','external-dumbbell',NULL,'approved','kettlebell','low'),
  ('elbow dips','d646f35f8d5f9057c5365c86b022477131a75f0228376567149e52e2b9a75602','3287','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('exercise ball dip','3b8fcbc626f076d21accc5f81088c61b2be002057b2ec00a6405bcc3c3d81a16','1744','external-stability-ball',NULL,'approved','mat','low'),
  ('flutter kicks','4a24cf8053e50f4fa7e466de21f61989153bdd9d9b2b1600898e3394c60fb13d','0459','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('impossible dips','d050ea4388a24efb12c2224d7948a0e87aaaf2cbc962215528ee22677c724f77','05Cf2v8','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('kipping muscle up','1e4ac6a58e09d8856d554b7892ff5362921716af3ad98dd7cc0ef02d4457622c','0558','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('kipping muscle up with triple','9ba004ea9c98faf4735382a9f6c8ea85d5587b9eaade192866ce53fd30af001f','znf7t8E','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('korean dips','387eaa30e1a72c97c50d50166fccaac21b0aab1aa87b18e0786be7771ee7b9fc','3288','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('march sit (wall)','817d327ddc46ef06ce0337f27c5a2450fd5ecebe65847f3337ee84741d697e48','0624','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('medicine ball overhead slam','3367562a3cf19ebcdc6e6f1a5619e4dfac31ace12f50c9fba018789525b9b946','1354','medicine-ball','medicine-ball','approved','medicine-ball','low'),
  ('muscle up','d4043d8f7fe76675fd29e6a8c540ec800ab647c159beb98fb3197606bf3de452','0631','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('one arm dip','854d6b18f417c53f651c2fad33785d9af0a94f7bdd1287af4eac62ec61c2cfc8','0639','external-body-weight','external-body-weight','catalog','external-body-weight','high'),
  ('one arm slam (with medicine ball)','e45aa5d6376388872fc4f8b9101bd6e417e16c3688ecc6ee901808bfc8c8fab6','0640','medicine-ball','medicine-ball','approved','medicine-ball','low'),
  ('resistance band seated chest press','e9528baa964651c2e661fcde4d6b7ba217aa321f1d90e70f30b683549c0c2c70','3124','resistance-band','resistance-band','approved','resistance-band','low'),
  ('resistance band seated shoulder press','3d4ac66a162be9e097d79c95327d2e30142a2a027802d4b1d2a6a993f83ccab4','3122','resistance-band','resistance-band','approved','resistance-band','low'),
  ('resistance band seated shoulder press with declined','b0abc0a32d0b9851ee620f66425a2f94434942bb8de44c30fc07a192ec95e1da','hTLtkXL','resistance-band','resistance-band','approved','resistance-band','low'),
  ('reverse dip','83b81e566ccee51ae0727e33f2f67ff43a42da1cdfe8efd9a7f17cb534035d86','0672','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('ring dips','7e458c406ae93b050dce212f52f147deea50989a3cc3b6586a5153cf127cdfd9','0677','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('scapula dips','8d98c64c4edb0f3af78c8de696fc22ae7be36a3cc7d20abd13bcdc3595b8081d','3012','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('superman push-up','bbf356051bfeb83d82b8267c97164d453670b2c3e40fb3507d3ccec446bb6488','0803','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('three bench dip','f536aa3d3c008a75bcb6db1e5e78720e7e78d026a9559407dbf56a8cf844e827','1753','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('traditional barbell romanian deadlift','5f4fafb78776f40afe8a919449e582a10e256e1810fb3cbb04cbe691b00095cf','0085','external-barbell',NULL,'approved','sandbag','low'),
  ('triceps dip','ab926b6d593ed3339b4499c620a178291359173f9b499199c53c70deb2f741ac','0814','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('triceps dip (bench leg)','b55c7288c7de41f11e44a042a85bb19efee25d38f0ad282e8f4f24695bf3fab0','0812','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('triceps dip (between benches)','eb57ea9d8c39704f0300a3abc00ae50ae5873927021ca44d523a931427dae64e','0813','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('triceps dip (between benches) - extreme variation','52634fa2505fa3b6ef4d730e894faf63d085cbc8d47d5276cb8c9d3a6cdb1597','9ZGnq1w','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('triceps dips floor','8100a34b15bdbcc352d3ab5b0ad1dc45d0d2fefe85ebb0d443fe77f9f51982bb','0815','external-body-weight','external-body-weight','catalog','external-body-weight','low'),
  ('weighted bench dip','7f0e37f18f147d0f42683c29f6e3dd1ade99e1700fd745472d16ecb4d18bf80d','0830','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted close grip chin-up on dip cage','d37e3cb954777cc847055fbd262217d5d5cd427aac1cbd43a4d920f237216646','2987','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted muscle up','1af8755f651e80441003d2c7868a8d72cb0597a7088fc05cecc7d8fb0e2c2b20','3286','external-weighted',NULL,'approved','sandbag','high'),
  ('weighted muscle up (on bar)','bdbea1191f977b0d21b6c280a936b73a82b7565feb9d47299b438750bad92677','3312','external-weighted',NULL,'approved','sandbag','high'),
  ('weighted straight bar dip','a8838218329a7e69f386bbf98a70d3a7989f741368e225cfd2ab194fc21ab59a','3313','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted three bench dips','1c744e8ec0af43058197fcf8fe50c6bbf1a8159ecb484be2e1ea88fe0866287e','1754','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted tricep dips','9b0040ee258baca5bb68eb6084b80b5a4f1c9dd17db8688fc6a53f2dc4d7e411','1755','external-weighted',NULL,'approved','sandbag','low'),
  ('weighted triceps dip on high parallel bars','8407eaa1cd90065b182658f8cc84667ab2e035bd54323430ad6fbe279ebfe04a','1767','external-weighted',NULL,'approved','sandbag','low'),
  ('wide-grip chest dip on high parallel bars - low variation','44217ea916e8220aeeeeb9016c9b84e90b8d960b012ab6e2b1efea322c7fc8cf','2363','external-body-weight','external-body-weight','catalog','external-body-weight','low')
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
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=e.id AND (t.digest=x.digest OR
        (x.original='barbell reverse wrist curl - prone variation' AND
         t.digest='a871bf90418ae8fc923dac51226ea1f6f0e345a09e303b05524edd3a5cc28e9e'))
WHERE EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
  AND r.source_url=IF(length(x.source_id)=7,'https://oss.exercisedb.dev/docs#','https://github.com/hasaneyldrm/exercises-dataset#')||x.source_id)
  AND coalesce((SELECT string_agg(coalesce(q.seed_key,'unknown'),',' ORDER BY q.seed_key)
    FROM exercise_equipment m JOIN equipment q ON m.equipment_id=q.id WHERE m.exercise_id=e.id),'')=coalesce(x.gear,'')
  AND NOT EXISTS (SELECT 1 FROM exercise_equipment m WHERE m.exercise_id=e.id AND m.quantity_required IS DISTINCT FROM 1)
  AND coalesce((SELECT string_agg(coalesce(q.seed_key,'unknown'),',' ORDER BY q.seed_key)
    FROM exercise_outdoor_variant_equipment m JOIN equipment q ON m.equipment_id=q.id WHERE m.exercise_id=e.id),'')=coalesce(x.og,'')
  AND NOT EXISTS (SELECT 1 FROM exercise_outdoor_variant_equipment m WHERE m.exercise_id=e.id AND m.quantity_required IS DISTINCT FROM 1)
  AND NOT EXISTS (SELECT 1 FROM exercise_media_assets m WHERE m.exercise_id=e.id
    AND m.media_type IN ('image','illustration') AND m.review_status<>'rejected'
    AND NOT EXISTS (SELECT 1 FROM legacy_art a WHERE a.original=x.original AND a.file_key=m.storage_key
      AND a.digest=m.sha256 AND a.state=m.review_status AND a.alignment=m.text_match_review
      AND m.reviewed_at IS NULL AND m.reviewed_by IS NULL))
QUALIFY count(*) OVER (PARTITION BY x.original)=1;

CREATE TEMP TABLE consolidation AS
SELECT l.id AS winner,r.id AS loser,v.reason
FROM (VALUES
  ('kipping muscle up with triple','kipping muscle up','Beide Quellen zeigen denselben Schwungzug in den Stütz. Der Zusatz Triple benennt keine weitere Phase.'),
  ('resistance band seated shoulder press','resistance band seated shoulder press with declined','Beide Banddrückvarianten beginnen aufrecht im Sitz. Der Zusatz zur Neigung ändert keinen Schritt.'),
  ('bench dip (knees bent)','elbow dips','Hände hinter den Hüften, Fersen am Boden und gestreckte Beine trotz abweichender Quellnamen.'),
  ('bench dip (knees bent)','triceps dips floor','Beide Beschreibungen nennen eine Sitzkante und lange Beine am Boden.'),
  ('triceps dip','bench dip on floor','Die Anleitung nutzt eine einzelne Sitzkante, denselben Stütz und dieselbe Rückkehr. Keine zweite Auflage beschrieben.'),
  ('triceps dip','three bench dip','Die Anleitung nutzt eine einzelne Sitzkante, denselben Stütz und dieselbe Rückkehr. Keine zweite Auflage beschrieben.'),
  ('triceps dip','triceps dip (bench leg)','Die Anleitung nutzt eine einzelne Sitzkante, denselben Stütz und dieselbe Rückkehr. Keine zweite Auflage beschrieben.'),
  ('triceps dip','triceps dip (between benches)','Die Anleitung nutzt eine einzelne Sitzkante, denselben Stütz und dieselbe Rückkehr. Keine zweite Auflage beschrieben.'),
  ('triceps dip','triceps dip (between benches) - extreme variation','Die Anleitung nutzt eine einzelne Sitzkante, denselben Stütz und dieselbe Rückkehr. Keine zweite Auflage beschrieben.'),
  ('chest dip','chest dip on straight bar','Trotz des Namens mit gerader Stange beschreiben beide Anleitungen zwei parallele Holme und den Brustdip.'),
  ('reverse dip','korean dips','Beide Anleitungen beschreiben den aufrechten beidarmigen Stütz an zwei Holmen.'),
  ('weighted tricep dips','weighted bench dip','Gleicher Stütz an einer Sitzkante. Als belastet importiert, ohne definierte Last in den Schritten.'),
  ('weighted tricep dips','weighted three bench dips','Gleicher Stütz an einer Sitzkante. Keine zweite Bank und keine definierte Last in den Schritten.'),
  ('weighted triceps dip on high parallel bars','weighted straight bar dip','Beide Quellen beschreiben zwei parallele Holme, aufrechten Stütz und eine Pause bei gebeugten Armen.')
) v(keeper,copy_name,reason)
JOIN selected_imports l ON l.original=v.keeper
JOIN selected_imports r ON r.original=v.copy_name
WHERE l.gear=r.gear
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
  ('bearpause','gTGciXz','alternating bear crawl','56cd30aa41163fbe523dfc56d06133942176677b85b132fad534a1e4ccd971d9',8,'warmup','skill','balance-agility','coordination,strength_endurance','crawl,brace','full-body,core,shoulders,triceps,quadriceps,glutes','alternating','sagittal',1,'','low','low','low'),
  ('wallmarch','0624','march sit (wall)','817d327ddc46ef06ce0337f27c5a2450fd5ecebe65847f3337ee84741d697e48',12,'main','strength','strength','strength','squat,balance','quadriceps,glutes,hip-flexors,core','alternating','sagittal',1,'wall','low','medium','low'),
  ('lowpress','3012','scapula dips','8d98c64c4edb0f3af78c8de696fc22ae7be36a3cc7d20abd13bcdc3595b8081d',10,'main','strength','strength','strength','push,brace','upper-back,shoulders,triceps,core','bilateral','sagittal',1,'parallel-bars','low','low','low'),
  ('seatpress','1744','exercise ball dip','3b8fcbc626f076d21accc5f81088c61b2be002057b2ec00a6405bcc3c3d81a16',8,'main','strength','strength','strength','push,brace','triceps,shoulders,chest,core','bilateral','sagittal',1,'box','low','low','low'),
  ('crossreach','0803','superman push-up','bbf356051bfeb83d82b8267c97164d453670b2c3e40fb3507d3ccec446bb6488',12,'main','strength','core','strength_endurance,strength','brace,balance','core,shoulders,glutes,chest,triceps','alternating','multiplanar',1,'box','low','medium','low'),
  ('clockstep','xOXZJRZ','clock push-up extreme','6540d5dd5296cd0b3a59a3ecab6d4e072f03d8f2b8a27b9e3bd7cbcfd4c35f8f',14,'main','strength','strength','strength','push,brace,agility','chest,triceps,shoulders,core,obliques','alternating','frontal',1,'box','low','medium','low'),
  ('decline','0279','decline push-up','1e2e9b40dcfb2f92314c3aeca28eaa4058ef6a060feb19627f72185072221ee7',16,'main','strength','strength','strength','push,brace','chest,shoulders,triceps,core','bilateral','sagittal',1,'box','low','medium','low'),
  ('diamond','0283','diamond push-up','9d09ece8d505f8f248333a528783511fd9ca992b62d8c29f25feb1f3123ba6f0',16,'main','strength','strength','strength','push,brace','triceps,chest,shoulders,core','bilateral','sagittal',1,'','low','medium','low'),
  ('bikeband','0972','band bicycle crunch','d9e959e0b5022231b41a678eb06cff7a168c831739541b1b157359c088a97fa8',16,'main','strength','core','strength_endurance,strength','rotate,brace','obliques,abs,hip-flexors,quadriceps,core','alternating','multiplanar',1,'resistance-band,mat','low','medium','low'),
  ('bandopen','0993','band reverse fly','a79832a69f663a71f0ca8967a85d25fd147f3af22b64b65a14301b2ad0bab2ff',12,'main','strength','strength','strength','pull','shoulders,upper-back,forearms-grip','bilateral','transverse',1,'resistance-band','low','medium','low'),
  ('sidebag','1410','barbell lateral lunge','716f04fbf154966c088984a9397d5915783596066da1d1b923073c3052dbbddb',16,'main','strength','strength','strength','lunge,brace','glutes,quadriceps,adductors,hamstrings,core','alternating','frontal',1,'sandbag','low','medium','low'),
  ('bellhinge','1459','dumbbell romanian deadlift','85e09735f36ed8181bde3f4da91ace1af7a9feafa03de01f65d62d323dd2e163',16,'main','strength','strength','strength','hinge,brace','hamstrings,glutes,core,lower-back,forearms-grip','bilateral','sagittal',1,'external-dumbbell','low','medium','low'),
  ('highcarry','3548','dumbbell single arm overhead carry','ad1a0112a8c66a43149f5647a5102eb8bb147f95dc620d63a9257d58875dfc58',18,'main','strength','carry-lift','grip,strength_endurance','carry,walk,brace','shoulders,core,forearms-grip,upper-back,triceps,obliques','unilateral','sagittal',1,'external-dumbbell','low','high','low'),
  ('flutter','0459','flutter kicks','4a24cf8053e50f4fa7e466de21f61989153bdd9d9b2b1600898e3394c60fb13d',14,'main','strength','core','strength_endurance,strength','brace','hip-flexors,abs,quadriceps,core','alternating','sagittal',1,'mat','low','medium','low'),
  ('slam','1354','medicine ball overhead slam','3367562a3cf19ebcdc6e6f1a5619e4dfac31ace12f50c9fba018789525b9b946',18,'main','strength','throw','strength','throw,hinge','core,lats,shoulders,glutes,quadriceps,upper-back','bilateral','sagittal',1,'medicine-ball','low','high','low'),
  ('oneslam','0640','one arm slam (with medicine ball)','e45aa5d6376388872fc4f8b9101bd6e417e16c3688ecc6ee901808bfc8c8fab6',18,'main','strength','throw','strength','throw,hinge','core,lats,obliques,shoulders,forearms-grip,glutes','unilateral','multiplanar',1,'medicine-ball','low','high','low'),
  ('seatchest','3124','resistance band seated chest press','e9528baa964651c2e661fcde4d6b7ba217aa321f1d90e70f30b683549c0c2c70',14,'main','strength','strength','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'resistance-band,box','low','medium','low'),
  ('seatshoulder','3122','resistance band seated shoulder press','3d4ac66a162be9e097d79c95327d2e30142a2a027802d4b1d2a6a993f83ccab4',16,'main','strength','strength','strength','push,brace','shoulders,triceps,upper-back,core','bilateral','sagittal',1,'resistance-band,box','low','medium','low'),
  ('barwristup','YA2HKGz','barbell reverse wrist curl - prone variation','808b3a242b5894c9a3213193a68501aec318fddbd21b67675c6c2e7c7b10fe1a',16,'main','strength','grip-rig','grip,strength','pull','forearms-grip','bilateral','sagittal',1,'external-barbell,box','low','medium','low'),
  ('barwristin','0079','barbell wrist curl','349179eae03364e880c119a68af2decba9b8ef3fec2b774680bc6bbf4aade8bc',16,'main','strength','grip-rig','grip,strength','pull','forearms-grip','bilateral','sagittal',1,'external-barbell,box','low','medium','low'),
  ('wristup','0385','dumbbell reverse wrist curl','d1dfce4f5004502943fee1081b20fd5d22ff0efbe8be8dc14f44b58e5f0a8dc1',14,'main','strength','grip-rig','grip,strength','pull','forearms-grip','bilateral','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('wristin','0401','dumbbell seated palms up wrist curl','f14b86a370571f32f3b9a69af97f264b15db93bfa5ba963260502eec644e43ff',14,'main','strength','grip-rig','grip,strength','pull','forearms-grip','bilateral','sagittal',1,'external-dumbbell,box','low','medium','low'),
  ('barhinge','0085','traditional barbell romanian deadlift','5f4fafb78776f40afe8a919449e582a10e256e1810fb3cbb04cbe691b00095cf',18,'main','strength','strength','strength','hinge,brace','hamstrings,glutes,core,lower-back,forearms-grip','bilateral','sagittal',1,'external-barbell','low','high','low'),
  ('heelsdip','0129','bench dip (knees bent)','a421bf81ef819712ed4c14a29a7f44290bb7c65cf6573d853632924200e4f084',18,'main','strength','grip-rig','strength','push,brace','triceps,chest,shoulders,core','bilateral','sagittal',1,'box','low','high','low'),
  ('boxdip','0814','triceps dip','ab926b6d593ed3339b4499c620a178291359173f9b499199c53c70deb2f741ac',16,'main','strength','grip-rig','strength','push,brace','triceps,chest,shoulders,core','bilateral','sagittal',1,'box','low','high','low'),
  ('dipstop','1755','weighted tricep dips','9b0040ee258baca5bb68eb6084b80b5a4f1c9dd17db8688fc6a53f2dc4d7e411',18,'main','strength','grip-rig','strength','push,brace','triceps,chest,shoulders,core','bilateral','sagittal',1,'box','low','high','low'),
  ('shiftpress','0639','one arm dip','854d6b18f417c53f651c2fad33785d9af0a94f7bdd1287af4eac62ec61c2cfc8',18,'main','strength','grip-rig','strength','push,brace,balance','triceps,shoulders,core,obliques,chest','alternating','frontal',1,'box','low','high','high'),
  ('chestdip','0251','chest dip','66f697d1eb6458ae785f56afaa70fb58224da46991d401b4d57d2e7e2d55f2b1',18,'main','strength','grip-rig','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'parallel-bars','low','high','low'),
  ('footdip','1430','chest dip (on dip-pull-up cage)','026da341dec91c86b5bcc8a9afebeaf0a6b512d454e09f44f527e56fcdddb538',16,'main','strength','grip-rig','strength','push,brace','chest,triceps,shoulders,core','bilateral','sagittal',1,'parallel-bars','low','high','low'),
  ('benddip','05Cf2v8','impossible dips','d050ea4388a24efb12c2224d7948a0e87aaaf2cbc962215528ee22677c724f77',18,'main','strength','grip-rig','strength','push,brace','triceps,shoulders,chest,core','bilateral','sagittal',1,'parallel-bars','low','high','low'),
  ('straightdip','0672','reverse dip','83b81e566ccee51ae0727e33f2f67ff43a42da1cdfe8efd9a7f17cb534035d86',18,'main','strength','grip-rig','strength','push,brace','triceps,shoulders,chest,core','bilateral','sagittal',1,'parallel-bars','low','high','low'),
  ('ringdip','0677','ring dips','7e458c406ae93b050dce212f52f147deea50989a3cc3b6586a5153cf127cdfd9',18,'main','strength','grip-rig','strength','push,brace','triceps,shoulders,chest,core,forearms-grip','bilateral','sagittal',1,'rings','low','high','low'),
  ('slowdip','1767','weighted triceps dip on high parallel bars','8407eaa1cd90065b182658f8cc84667ab2e035bd54323430ad6fbe279ebfe04a',18,'main','strength','grip-rig','strength','push,brace','triceps,shoulders,chest,core','bilateral','sagittal',1,'parallel-bars','low','high','low'),
  ('widedip','2363','wide-grip chest dip on high parallel bars - low variation','44217ea916e8220aeeeeb9016c9b84e90b8d960b012ab6e2b1efea322c7fc8cf',18,'main','strength','grip-rig','strength','push,brace','chest,triceps,shoulders,core','bilateral','frontal',1,'parallel-bars','low','high','low'),
  ('kipprep','znf7t8E','kipping muscle up with triple','9ba004ea9c98faf4735382a9f6c8ea85d5587b9eaade192866ce53fd30af001f',18,'main','skill','grip-rig','ocr_technique,grip','hang,pull,swing','lats,biceps,upper-back,core,shoulders,forearms-grip','bilateral','sagittal',1,'pullup-bar,mat','low','high','high'),
  ('lowturn','0631','muscle up','d4043d8f7fe76675fd29e6a8c540ec800ab647c159beb98fb3197606bf3de452',18,'main','skill','grip-rig','ocr_technique,grip','pull,push,brace','lats,biceps,forearms-grip,chest,triceps,shoulders,core','bilateral','sagittal',1,'pullup-bar,mat','low','high','high'),
  ('underpull','2987','weighted close grip chin-up on dip cage','d37e3cb954777cc847055fbd262217d5d5cd427aac1cbd43a4d920f237216646',18,'main','skill','grip-rig','ocr_technique,grip','hang,pull','lats,biceps,forearms-grip,shoulders,core','bilateral','sagittal',1,'pullup-bar,mat','low','high','low'),
  ('highpull','3286','weighted muscle up','1af8755f651e80441003d2c7868a8d72cb0597a7088fc05cecc7d8fb0e2c2b20',18,'main','skill','grip-rig','ocr_technique,grip','hang,pull','lats,biceps,upper-back,core,forearms-grip,shoulders','bilateral','sagittal',1,'pullup-bar,mat','low','high','high'),
  ('topdown','3312','weighted muscle up (on bar)','bdbea1191f977b0d21b6c280a936b73a82b7565feb9d47299b438750bad92677',18,'main','skill','grip-rig','ocr_technique,grip','push,pull,brace','lats,triceps,shoulders,forearms-grip,chest,core','bilateral','sagittal',1,'pullup-bar,mat','low','high','high')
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
  ('bearpause','de','Bärengang mit Halt nach jedem Schritt','Diagonal gehen und nach jedem Schritt das Gleichgewicht finden','Auf einer freien weichen Bahn im Vierfüßler starten, Hände unter den Schultern und Knie unter der Hüfte.','Die Knie wenig anheben, rechte Hand und linken Fuß zusammen kurz vorsetzen und anhalten.','Linke Hand und rechten Fuß vorsetzen, kurz stillhalten und beide Knie absetzen.','Den Rücken ruhig halten','Nur mit Abstand auf steinfreier Bahn starten','Mit Knien am Boden krabbeln','Vor jedem Schritt einen Atemzug warten'),
  ('bearpause','en','Bear crawl with a stop after each step','Balance after each diagonal step','Start on all fours on a clear soft lane with hands below shoulders and knees below hips.','Hover the knees low, advance right hand and left foot a short step together and pause.','Advance left hand and right foot, pause and rest both knees down.','Keep the back steady','Use a clear stone-free lane with space ahead','Crawl with knees down','Wait one breath before each step'),
  ('wallmarch','de','Kleine Schritte im hohen Wandsitz','Im Wandsitz das Gewicht von einem Fuß auf den anderen verlagern','Mit dem Rücken an einer festen Wand stehen, die Füße etwas nach vorn setzen und die Knie leicht beugen.','Bei stetigem Wandkontakt den rechten Fuß knapp anheben und wieder aufsetzen.','Den linken Fuß kurz anheben, absetzen und mit beiden Füßen am Boden aufrichten.','Das Becken waagerecht halten','Nur nach stabilem Wandsitz auf griffigem Boden beginnen','Beide Füße am Boden lassen','Vor dem Fußwechsel kurz anhalten'),
  ('wallmarch','en','Small steps in a high wall sit','Shift weight from foot to foot against the wall','Stand with the back against a solid wall, step feet slightly forward and bend knees a little.','Keep the back against the wall, lift the right foot just clear and replace it.','Briefly lift the left foot, set it down and rise with both feet grounded.','Keep hips level','Require a steady wall sit on grippy ground','Leave both feet down','Pause before changing feet'),
  ('lowpress','de','Schultertiefzug im Stand am niedrigen Barren','Die Schulterblätter bei langen Armen kontrollieren','Aufrecht zwischen zwei geprüften niedrigen Barrenholmen stehen und beide Holme mit langen Armen fassen.','Die Hände leicht nach unten drücken, sodass die Schultern von den Ohren weg wandern und beide Füße am Boden bleiben.','Den Druck lösen und nach sicherem Stand die Hände öffnen.','Die Ellenbogen locker gestreckt lassen','Die Füße durchgehend belasten und nicht frei hängen','Die Schultern ohne Holme senken','Den Druck einen Atemzug halten'),
  ('lowpress','en','Standing shoulder depression on low parallel bars','Control shoulder blade movement with long arms','Stand tall between two checked low parallel bars with long arms holding both rails.','Press down gently to move shoulders away from the ears while both feet stay on the ground.','Release pressure and let go once standing steadily.','Keep elbows long but soft','Keep weight on the feet throughout without hanging','Lower the shoulders without rails','Hold pressure for one breath'),
  ('seatpress','de','Im Sitzen auf die Box drücken','Armdruck üben und dabei sitzen bleiben','Auf einer festen niedrigen Box sitzen, beide Füße flach aufstellen und die Handflächen neben den Hüften ablegen.','Sanft in die Box drücken und den Oberkörper aufrichten, das Gesäß bleibt auf der Box.','Die Hände entspannen und die Arme locker auf die Oberschenkel legen.','Schultern tief lassen','Nur bei fester Box und vollem Fußkontakt beginnen','Nur die Handflächen auflegen','Den Druck kurz halten'),
  ('seatpress','en','Seated palm press on a box','Practise pressing down while staying seated','Sit on a solid low box with feet flat and both palms beside the hips.','Gently press down into the box and sit taller with hips staying on the box.','Relax the hands and rest the arms on the thighs.','Keep shoulders low','Use a stable box with both feet fully grounded','Simply place the palms down','Hold the pressure briefly'),
  ('crossreach','de','Diagonale Streckung im schrägen Stütz','Den Rumpf beim diagonalen Entlasten stabil halten','Beide Hände an einer festen hohen Box aufsetzen und im schrägen Stütz die Füße breit aufstellen.','Den rechten Arm nur ein Stück vorschieben und den linken Fuß knapp anheben, die linke Hand bleibt auf der Box.','Hand und Fuß wieder aufsetzen und erst nach einer Pause die Seite wechseln.','Die Hüften parallel zum Boden halten','Nur bei sicherem Stütz und ohne gleichzeitigen Liegestütz beginnen','Nur den Fuß entlasten','Vor dem Wechsel einen Atemzug warten'),
  ('crossreach','en','Diagonal reach in an incline plank','Stabilise the trunk during a diagonal weight shift','Plant both hands on a fixed high box and set feet apart in an incline plank.','Reach the right arm slightly forward and lift the left foot just clear, keeping the left palm on the box.','Replace hand and foot and pause before changing sides.','Keep hips square to the ground','Require a secure plank and do not lower into a push-up during the reach','Unweight only the foot','Wait one breath before changing sides'),
  ('clockstep','de','Seitlicher Handwechsel vor dem Boxliegestütz','Den Stütz vor dem Beugen sicher neu setzen','An der Mitte einer breiten festen Box beide Hände aufsetzen und einen stabilen schrägen Stütz einnehmen.','Die rechte Hand etwas nach rechts setzen und erst mit beiden Händen fest auf der Box einen kleinen Liegestütz ausführen.','Nach vollständigem Hochdrücken die rechte Hand zur Mitte zurücksetzen und stabilisieren.','Die Füße bleiben stehen','Nur nach sicherem Boxliegestütz und nie im Absenken eine Hand lösen','Beide Hände an ihrem Platz lassen','Nach dem Umsetzen kurz warten'),
  ('clockstep','en','Side hand step before an incline push-up','Reset the support before bending the elbows','Plant both hands near the middle of a wide fixed box and establish a stable incline plank.','Step the right hand slightly right and perform a shallow push-up only once both palms are firmly planted.','Press all the way up before bringing the right hand back to centre and steadying the body.','Keep feet planted','Require a stable incline push-up and never release a hand while lowering','Keep both hands in place','Pause after moving the hand'),
  ('decline','de','Liegestütz mit Füßen auf niedriger Box','Den Körper bei erhöhten Füßen in einer Linie halten','Hände auf griffigen Boden setzen und die Fußspitzen einzeln auf eine niedrige fixierte Box stellen.','Mit den Füßen auf der Box die Brust ein kleines Stück zum Boden senken.','Als Einheit hochdrücken und die Füße nacheinander sicher absetzen.','Den Kopf in Rückenverlängerung halten','Erst nach sicherem Bodenliegestütz und mit geprüfter Box beginnen','Füße am Boden lassen','Langsamer absenken'),
  ('decline','en','Push-up with feet on a low box','Hold a straight body line with feet raised','Place hands on grippy ground and set the toes one foot at a time on a fixed low box.','With feet on the box lower the chest a short way towards the ground.','Press up as a unit and step the feet down one at a time.','Keep the head in line with the back','Require a stable floor push-up and a checked box','Keep feet on the ground','Slow the descent'),
  ('diamond','de','Diamantliegestütz mit kurzer Abwärtsbewegung','Die Ellenbogen bei eng gesetzten Händen strecken','Im hohen Stütz die Hände unter der Brust nahe zusammenstellen, Daumen und Zeigefinger bilden eine kleine Raute.','Bei ruhigem Rumpf die Ellenbogen eng beugen und die Brust ein Stück zur Raute senken.','Gleichmäßig hochdrücken und beide Knie zum Abschluss absetzen.','Den Rumpf in einer Linie halten','Erst nach sicherem engem Liegestütz und ohne Druckschmerz im Handgelenk beginnen','Hände etwas weiter auseinander setzen','Kurz über dem tiefsten Punkt anhalten'),
  ('diamond','en','Short-range diamond push-up','Extend the elbows with closely placed hands','In high plank place hands close together beneath the chest with thumbs and index fingers forming a small diamond.','Keep the trunk steady, bend elbows close to the sides and lower the chest slightly towards the diamond.','Press evenly back up and finish by resting both knees down.','Hold a straight body line','Require a steady narrow push-up and comfortable wrists','Space hands a little farther apart','Pause just above the bottom'),
  ('bikeband','de','Fahrradcrunch mit leichtem Miniband','Den Rumpf bei wechselndem Beindruck drehen','In Rückenlage auf der Matte mit geprüftem Miniband um beide Mittelfüße die Knie anwinkeln, Fingerspitzen an die Schläfen legen.','Die rechte Schulter leicht zum linken Knie drehen und das rechte Bein schräg nach oben strecken.','Über die Mitte zurückkehren, beide Füße absetzen und das Band vor dem Seitenwechsel prüfen.','Die Hände ziehen nicht am Kopf','Nur nach sicherem Fahrradcrunch mit rutschfestem Band auf festen Schuhen üben','Das Band weglassen','Die Rückkehr verlangsamen'),
  ('bikeband','en','Bicycle crunch with a light mini band','Rotate the trunk while alternating leg pressure','Lie on a mat with a checked mini band around both midfeet, knees bent and fingertips at temples.','Turn the right shoulder slightly towards the left knee and extend the right leg diagonally upwards.','Return through centre, set feet down and check the band before swapping sides.','Do not pull the head','Require a steady bicycle crunch with a secure band on closed shoes','Remove the band','Slow the return'),
  ('bandopen','de','Widerstandsband vor der Brust auseinanderziehen','Den oberen Rücken beim Öffnen der Arme ansteuern','Aufrecht stehen und ein geprüftes leichtes Widerstandsband mit beiden Händen vor der Brust halten.','Die Hände auf Brusthöhe gleichmäßig auseinanderführen und die Ellenbogen locker gestreckt lassen.','Die Hände langsam wieder annähern, bis das Band entspannt ist.','Schultern tief lassen','Band vorab auf Schäden prüfen und unter Gesichtshöhe führen','Ohne Band öffnen','In der Öffnung kurz pausieren'),
  ('bandopen','en','Chest-height band pull-apart','Engage the upper back as the arms open','Stand tall holding a checked light resistance band in both hands in front of the chest.','Separate hands evenly at chest height with the elbows long and soft.','Bring hands back together slowly until the band is slack.','Keep shoulders down','Inspect the band and keep it below face height','Open arms without a band','Pause briefly with arms open'),
  ('sidebag','de','Seitlicher Ausfallschritt mit leichtem Sandsack','Seitlich abbremsen und den Rumpf aufrecht halten','Hüftbreit stehen und einen leichten geschlossenen Sandsack mit beiden Armen vor die Brust nehmen.','Nach rechts treten, die rechte Hüfte nach hinten führen und das rechte Knie beugen, beide Sohlen bleiben unten.','Über den rechten Fuß zurück in den Stand drücken und erst dann die Richtung wechseln.','Das gebeugte Knie zeigt zur Fußspitze','Erst nach sicherem Seitenausfallschritt ohne Last und mit freiem Seitenraum üben','Den Sandsack weglassen','Den Rückweg verlangsamen'),
  ('sidebag','en','Lateral lunge with a light sandbag','Brake a sideways step with a tall torso','Stand hip-width and hug a light sealed sandbag against the chest with both arms.','Step right, sit the right hip back and bend the right knee with both soles down.','Push through the right foot to return to standing before changing direction.','Track the bent knee over the toes','Require a steady unloaded lateral lunge and clear space to each side','Omit the sandbag','Slow the return'),
  ('bellhinge','de','Rumänisches Kreuzheben mit zwei leichten Kurzhanteln','Die Hüfte bei ruhigem Rücken beugen und strecken','Aufrecht stehen, die Knie leicht beugen und vor jedem Oberschenkel eine leichte Kurzhantel halten.','Die Hüfte zurückschieben und beide Hanteln dicht an den Beinen bis knapp über die Knie führen.','Aus der Hüfte wieder aufrichten und beide Hanteln ruhig vor den Oberschenkeln halten.','Den Rücken lang lassen','Erst nach sicherem Hüftknick ohne Gewicht und unter direkter Aufsicht belasten','Ohne Hanteln üben','Die Abwärtsbewegung verlangsamen'),
  ('bellhinge','en','Romanian deadlift with two light dumbbells','Hinge at the hips with a steady back','Stand tall with knees soft and one light dumbbell in front of each thigh.','Send hips back and keep both weights close to the legs until just above the knees.','Extend the hips to stand tall with both dumbbells still in front of the thighs.','Keep the back long','Require a steady unloaded hinge and direct supervision before adding weight','Rehearse empty-handed','Slow the descent'),
  ('highcarry','de','Kurze Strecke mit einer leichten Kurzhantel über Kopf','Das Gewicht beim Gehen über der Schulter stabilisieren','Nach geprüfter Überkopfposition auf freier Bahn eine leichte Kurzhantel rechts auf Schulterhöhe halten.','Die Hantel kontrolliert über die Schulter drücken und bei ruhigem Rumpf zwei kleine Schritte gehen.','Stehen bleiben und die Hantel erst zur Schulter und dann mit beiden Händen nach unten führen.','Den Oberkörper aufrecht halten','Nur nach stabilem Halten über Kopf mit freiem Weg und direkter Aufsicht starten','Die Hantel auf Schulterhöhe lassen','Nach jedem Schritt kurz stabilisieren'),
  ('highcarry','en','Short single-dumbbell overhead carry','Steady a load over the shoulder while walking','After checking overhead control hold a light dumbbell at the right shoulder in a clear lane.','Press it steadily above the shoulder and take two short steps with the trunk still.','Stop walking, lower the weight to the shoulder and then bring it down using both hands.','Stay upright','Require a steady overhead hold, a clear path and direct supervision','Keep the weight at the shoulder','Steady yourself after each step'),
  ('flutter','de','Kleine Wechselschläge in Rückenlage','Beim Beinwechsel den Rücken auf der Matte stabilisieren','Auf der Matte in Rückenlage den Kopf ablegen, die Arme neben den Körper legen und beide Beine nacheinander schräg anheben.','Ein langes Bein etwas höher und das andere etwas tiefer führen und langsam wechseln.','Beide Knie beugen und die Füße nacheinander abstellen.','Ruhig weiteratmen','Nur bei stabilem Rücken beginnen und vor dem Hohlkreuz stoppen','Die Knie stärker beugen','Die Wechsel verlangsamen'),
  ('flutter','en','Small supine flutter kicks','Keep the back steady as the legs alternate','Lie on a mat with head resting, arms alongside and legs lifted diagonally one at a time.','Raise one long leg slightly and lower the other a little, then slowly alternate.','Bend both knees and set the feet down one at a time.','Keep breathing freely','Require a stable back and stop before it arches','Bend the knees more','Slow the switches'),
  ('slam','de','Beidarmiger Bodenwurf mit rückprallarmem Ball','Rumpf und Arme beim Abwurf koordinieren','Auf freier Wurffläche breit stehen und einen leichten für Bodenwürfe zugelassenen Medizinball ohne Rücksprung mit beiden Händen über den Kopf führen.','Die Hüften leicht beugen und den Ball vor den Füßen kontrolliert auf die freie Fläche werfen.','Den Ball vollständig zur Ruhe kommen lassen und erst auf Signal mit gebeugten Knien aufnehmen.','Die Füße bleiben stehen','Nur einzeln mit geprüftem Ball ohne Rücksprung und freier Wurfzone üben','Aus Brusthöhe fallen lassen','Vor dem Wurf kurz stabilisieren'),
  ('slam','en','Two-hand overhead slam with a dead ball','Coordinate trunk and arms at release','Stand wide in an empty throwing zone and raise a light non-bouncing medicine ball rated for slams overhead with both hands.','Hinge slightly and send the ball down under control into clear ground ahead of the feet.','Wait until it stops and bend the knees to collect it only on the signal.','Keep feet planted','Work alone in a clear zone with a checked non-bouncing ball','Drop from chest height','Pause briefly before release'),
  ('oneslam','de','Einarmiger Bodenwurf aus Schulterhöhe','Die Wurfrichtung mit einer Hand steuern','Auf freier Wurffläche einen kleinen leichten Medizinball ohne Rücksprung mit beiden Händen an die rechte Schulter führen.','Den griffsicheren Ball mit der rechten Hand vor dem rechten Fuß kontrolliert nach unten werfen.','Nach Stillstand und auf Signal den Ball mit beiden Händen aufnehmen und die Seite wechseln.','Den Oberkörper nach vorn ausrichten','Nur mit sicherem Einhandgriff und freier Wurfzone ohne Rücksprung starten','Mit beiden Händen aus Brusthöhe ablegen','Die Ausgangshaltung länger stabilisieren'),
  ('oneslam','en','One-hand downward throw from shoulder height','Guide the release with one hand','In an empty throwing area bring a small light non-bouncing medicine ball to the right shoulder with both hands.','Hold it securely in the right hand and throw it down under control ahead of the right foot.','After it stops and on the signal retrieve it with both hands and switch sides.','Face forward','Require a secure one-hand grip, a clear zone and no rebound','Lower it with both hands from chest height','Steady the starting position longer'),
  ('seatchest','de','Brustdrücken im Sitz mit Band um den Rücken','Im aufrechten Sitz beide Arme nach vorn drücken','Auf einer festen Box die Füße aufstellen, ein geprüftes breites Band unter den Achseln um den oberen Rücken legen und die Enden auf Brusthöhe halten.','Beide Hände gleichzeitig vor die Brust drücken und den Oberkörper aufrecht halten.','Die Hände langsam zur Brust zurückführen und das Band ganz entspannen.','Die Schultern tief halten','Das Band bleibt unter den Achseln und fern vom Hals','Ohne Band nach vorn drücken','Die Rückkehr verlangsamen'),
  ('seatchest','en','Seated chest press with band around the back','Press forward evenly while sitting tall','Sit on a solid box with feet planted and a checked broad band around the upper back below the armpits, ends held at chest height.','Press both hands forward at chest height with the trunk upright.','Bring hands back slowly to the chest and release band tension fully.','Keep shoulders low','Keep the band below the armpits and away from the neck','Press without a band','Slow the return'),
  ('seatshoulder','de','Schulterdrücken im Sitz mit Band unter beiden Füßen','Die Arme bei ruhigem Rumpf nach oben führen','Auf einer festen niedrigen Box sitzen, ein geprüftes langes Band unter beiden ganzen Sohlen sichern und die Enden auf Schulterhöhe halten.','Die Hände langsam über die Schultern drücken, beide Füße bleiben flach auf dem Boden.','Die Hände kontrolliert zu den Schultern zurückführen und das Band vor dem Aufstehen entspannen.','Die Rippen unten halten','Nur mit sicherem Band unter beiden Schuhen und freiem Raum über Kopf starten','Ohne Band üben','Auf dem Rückweg kurz pausieren'),
  ('seatshoulder','en','Seated overhead press with band under both feet','Lift both arms with a steady trunk','Sit on a solid low box, secure a checked long band beneath both full soles and hold its ends at shoulder level.','Press hands slowly above shoulders with both feet flat on the ground.','Lower hands to shoulders under control and slacken the band before standing.','Keep ribs down','Require a secure band under both shoes and clear overhead space','Practise without a band','Pause briefly on the return'),
  ('barwristup','de','Handgelenke strecken mit leichter Übungsstange im Sitz','Die Unterarme bei der Streckung ruhig halten','Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und eine leichte Übungsstange mit beiden Händen mit den Handflächen nach unten halten, Handgelenke knapp vor den Knien.','Beide Handrücken aus dem Handgelenk leicht anheben, die Unterarme bleiben liegen.','Langsam in die neutrale Handstellung zurückkehren und die Stange sicher ablegen.','Den Griff geschlossen lassen','Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben','Ohne Gewicht bewegen','Die Rückkehr verlangsamen'),
  ('barwristup','en','Seated wrist extension with a light practice bar','Keep forearms still during wrist extension','Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing down holding a light practice bar with both hands.','Lift both backs of the hands slightly at the wrists with forearms still supported.','Return slowly to neutral and put the bar down safely.','Keep a closed grip','Require a comfortable unloaded rehearsal and no swing','Practise without weight','Slow the return'),
  ('barwristin','de','Handgelenke beugen mit leichter Übungsstange im Sitz','Die Unterarme bei der Beugung ruhig halten','Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und eine leichte Übungsstange mit beiden Händen mit den Handflächen nach oben halten, Handgelenke knapp vor den Knien.','Beide Handflächen aus dem Handgelenk leicht anheben, die Unterarme bleiben liegen.','Langsam in die neutrale Handstellung zurückkehren und die Stange sicher ablegen.','Den Griff geschlossen lassen','Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben','Ohne Gewicht bewegen','Die Rückkehr verlangsamen'),
  ('barwristin','en','Seated wrist flexion with a light practice bar','Keep forearms still during wrist flexion','Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing up holding a light practice bar with both hands.','Lift both palms slightly at the wrists with forearms still supported.','Return slowly to neutral and put the bar down safely.','Keep a closed grip','Require a comfortable unloaded rehearsal and no swing','Practise without weight','Slow the return'),
  ('wristup','de','Handgelenke strecken mit zwei leichten Kurzhanteln im Sitz','Die Unterarme bei der Streckung ruhig halten','Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und in jeder Hand eine leichte Kurzhantel mit den Handflächen nach unten halten, Handgelenke knapp vor den Knien.','Beide Handrücken aus dem Handgelenk leicht anheben, die Unterarme bleiben liegen.','Langsam in die neutrale Handstellung zurückkehren und die Hanteln sicher ablegen.','Den Griff geschlossen lassen','Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben','Ohne Gewicht bewegen','Die Rückkehr verlangsamen'),
  ('wristup','en','Seated wrist extension with two light dumbbells','Keep forearms still during wrist extension','Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing down holding two light dumbbells, one in each hand.','Lift both backs of the hands slightly at the wrists with forearms still supported.','Return slowly to neutral and put the weights down safely.','Keep a closed grip','Require a comfortable unloaded rehearsal and no swing','Practise without weight','Slow the return'),
  ('wristin','de','Handgelenke beugen mit zwei leichten Kurzhanteln im Sitz','Die Unterarme bei der Beugung ruhig halten','Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und in jeder Hand eine leichte Kurzhantel mit den Handflächen nach oben halten, Handgelenke knapp vor den Knien.','Beide Handflächen aus dem Handgelenk leicht anheben, die Unterarme bleiben liegen.','Langsam in die neutrale Handstellung zurückkehren und die Hanteln sicher ablegen.','Den Griff geschlossen lassen','Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben','Ohne Gewicht bewegen','Die Rückkehr verlangsamen'),
  ('wristin','en','Seated wrist flexion with two light dumbbells','Keep forearms still during wrist flexion','Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing up holding two light dumbbells, one in each hand.','Lift both palms slightly at the wrists with forearms still supported.','Return slowly to neutral and put the weights down safely.','Keep a closed grip','Require a comfortable unloaded rehearsal and no swing','Practise without weight','Slow the return'),
  ('barhinge','de','Rumänisches Kreuzheben mit leichter Übungsstange','Die Stange beim Hüftknick körpernah führen','Auf griffigem Boden mit weichen Knien stehen und die leichte Übungsstange im Obergriff vor den Oberschenkeln halten.','Die Hüfte zurückführen und die Stange dicht an den Beinen bis knapp über die Knie senken.','Die Hüfte strecken und aufrecht mit der Stange an den Oberschenkeln abschließen.','Den Rücken ruhig und lang lassen','Erst nach sicherem Hüftknick und mit geprüfter leichter Stange beginnen','Ohne Stange üben','Die Stange langsamer absenken'),
  ('barhinge','en','Romanian deadlift with a light practice bar','Keep the bar close through a hip hinge','Stand on firm ground with knees soft and a light practice bar in an overhand grip in front of the thighs.','Send hips back and lower the bar close to the legs to just above knee height.','Extend the hips to finish upright with the bar against the thighs.','Keep the back steady and long','Require a steady unloaded hinge and a checked light bar','Rehearse empty-handed','Lower more slowly'),
  ('heelsdip','de','Kurzer Boxdip mit Fersen am Boden','Den Stütz mit längerem Beinhebel kontrollieren','An einer niedrigen fixierten Box die Hände neben die Hüften setzen, die Beine nach vorne strecken und das Gesäß dicht vor die Kante schieben.','Mit beiden Fersen am Boden die Ellenbogen leicht beugen und das Becken nur wenige Zentimeter senken.','Mit beiden Händen hochdrücken und wieder auf der Box Platz nehmen.','Das Becken nahe an der Kante halten','Erst nach sicherem Boxdip mit gebeugten Knien und ohne Schulterdruck beginnen','Die Knie beugen und die Füße aufstellen','Den Rückweg verlangsamen'),
  ('heelsdip','en','Shallow box dip with heels down','Control support with a longer leg lever','Place hands beside hips on a low fixed box, extend legs forward and slide hips just ahead of the edge.','Keep both heels down, bend elbows a little and lower the hips only a few centimetres.','Press through both hands and sit back on the box.','Keep hips close to the edge','Require a steady bent-knee box dip and comfortable shoulders','Bend knees and plant feet','Slow the return'),
  ('boxdip','de','Kleiner Boxdip mit aufgestellten Füßen','Armstreckung mit Unterstützung der Beine üben','Auf einer niedrigen festen Box sitzen, die Hände neben den Hüften auflegen und beide Füße bei gebeugten Knien flach aufstellen.','Das Gesäß knapp vor die Kante schieben und beide Ellenbogen nur leicht beugen.','Mit Händen und Füßen hochdrücken und das Gesäß wieder auf die Box setzen.','Beide Schultern tief halten','Erst nach stabilem Sitzstütz und ohne Schulterbeschwerden starten','Im Sitz in die Box drücken','Den Rückweg verlangsamen'),
  ('boxdip','en','Foot-assisted shallow box dip','Practise elbow extension with leg support','Sit on a fixed low box with hands beside hips, knees bent and both feet flat.','Move hips just ahead of the edge and bend both elbows only slightly.','Press through hands and feet to sit back on the box.','Keep both shoulders down','Require steady seated support and comfortable shoulders','Press down while seated','Slow the return'),
  ('dipstop','de','Boxstütz mit Pause vor der Kante ohne Zusatzlast','Den Stütz halten und ruhig aussteigen','Auf einer niedrigen festen Box ohne Zusatzlast sitzen, die Hände neben den Hüften und die Füße flach auf dem Boden.','Das Becken knapp vor die Kante schieben und bei fast langen Armen und gebeugten Knien kurz halten.','Über beide Füße und Hände das Becken zurück auf die Box führen.','Die Ellenbogen locker lassen','Nur nach sicherem Sitzstütz ohne Zusatzlast und ohne tiefes Absenken üben','Das Gesäß auf der Box lassen','Einen ruhigen Atemzug halten'),
  ('dipstop','en','Unloaded box support hold just beyond the edge','Pause in support and return calmly','Sit on a fixed low box without extra load, hands beside hips and feet flat on the ground.','Move hips just past the edge and pause with arms almost straight and knees bent.','Use both feet and palms to guide hips back onto the box.','Keep elbows soft','Require stable seated support without extra load or a deep dip','Stay seated on the box','Hold for one quiet breath'),
  ('shiftpress','de','Seitlicher Handdruck im Sitz mit beiden Händen','Die Belastung im Sitz zwischen den Armen verlagern','Auf einer niedrigen festen Box mit beiden Füßen am Boden sitzen und beide Hände neben den Hüften auflegen.','Die rechte Hand etwas kräftiger in die Box drücken, linke Hand und Gesäß bleiben auf der Box.','Den Druck ausgleichen und nach einer Pause links beginnen.','Die Schultern auf gleicher Höhe lassen','Beide Hände und das Gesäß bleiben in Kontakt mit der Box','Mit beiden Händen gleich drücken','Den Druckwechsel verlangsamen'),
  ('shiftpress','en','Seated side weight shift with both hands supported','Shift pressure between the arms while seated','Sit on a fixed low box with both feet down and both palms beside the hips.','Press slightly harder through the right palm with the left hand and hips still on the box.','Even out pressure and pause before switching to the left.','Keep shoulders level','Keep both palms and hips in contact with the box','Press evenly with both hands','Slow the pressure shift'),
  ('chestdip','de','Brustdip mit leichter Vorlage','Den Stütz mit leichter Vorlage kontrollieren','An geprüften niedrigen Holmen mit den Füßen knapp über dem Boden stützen, Oberkörper leicht vornehmen.','Beide Ellenbogen ein wenig beugen und die Brust zwischen die Hände senken.','Gleichmäßig hochdrücken und die Füße absetzen.','Den Nacken lang lassen','Erst nach sicherem Stütz starten und vor jeder Schulterdehnung umkehren','Füße aufsetzen','Kurz vor der Umkehr innehalten'),
  ('chestdip','en','Chest dip with slight forward lean','Control support with a slight forward lean','Support yourself on inspected low parallel bars with feet just clear of the ground and lean forward slightly.','Bend both elbows a little and lower the chest between the hands.','Press up evenly and put the feet down.','Keep the neck long','Master the support hold first and reverse before any shoulder stretch','Keep feet down','Pause briefly before reversing'),
  ('footdip','de','Brustdip am Barren mit Bodenhilfe','Die Arme mit den Beinen entlasten','Zwischen niedrigen festen Holmen stehen, Knie beugen und beide Füße flach aufstellen.','Mit leichter Vorlage die Ellenbogen beugen und die Knie etwas weiter beugen.','Mit beiden Beinen mitdrücken und zum Start zurückkehren.','Die Füße gleichmäßig belasten','Beide Sohlen bleiben durchgehend am Boden','Nur im Stand auf die Holme drücken','Etwas langsamer absenken'),
  ('footdip','en','Foot-assisted chest dip','Use the legs to reduce arm loading','Stand between fixed low rails with knees bent and both feet flat.','Lean forward slightly and bend elbows and knees a little more.','Push through both legs to return to the start.','Load both feet evenly','Keep both soles grounded throughout','Just press on the rails while standing','Lower a little slower'),
  ('benddip','de','Kurzer Barrendip mit angewinkelten Beinen','Im aufrechten Stütz die Knie ruhig halten','An geprüften Holmen aufrecht stützen, Knie beugen und die Füße knapp hinter dem Körper halten.','Die Ellenbogen leicht nach hinten beugen, ohne die Beine zu bewegen.','Zum hohen Stütz drücken und kontrolliert absteigen.','Die Knie unter den Hüften lassen','Nur bei stabilem Stütz ohne Pendeln beginnen','Die Fußspitzen aufsetzen','Eine kurze Pause oben einbauen'),
  ('benddip','en','Short parallel bar dip with bent knees','Hold the knees steady in upright support','Support yourself upright on inspected rails with knees bent and feet just behind you.','Bend the elbows slightly backwards without moving the legs.','Press up to tall support and step down with control.','Keep the knees under the hips','Start only with a steady support hold and no swinging','Rest the toes down','Add a brief pause at the top'),
  ('straightdip','de','Barrendip mit langen Beinen und Pause','Den Körper im Stütz senkrecht führen','An geprüften, sicher erreichbaren Holmen aufrecht stützen und die Beine lang knapp über dem Boden halten.','Ellenbogen leicht beugen und kurz mit langen Beinen anhalten.','Ruhig nach oben drücken und beide Füße absetzen.','Die Füße unter der Hüfte halten','Nur bei sicherem freien Stütz und ohne Schwung beginnen','Die Füße mittragen lassen','Die Pause etwas verlängern'),
  ('straightdip','en','Straight-leg parallel bar dip with pause','Maintain vertical alignment during support','Support yourself upright on checked rails within easy reach with legs straight and feet just off the ground.','Bend elbows a little and pause with legs long.','Press up smoothly and set both feet down.','Keep feet under the hips','Start only with a stable unsupported hold and no swing','Let the feet take weight','Extend the pause slightly'),
  ('ringdip','de','Ringdip mit Bodenkontakt','Die Ringe im gestützten Beugen ruhig führen','Geprüfte niedrige Ringe neben den Hüften halten, Knie leicht beugen und Füße aufstellen.','Ellenbogen und Knie wenig beugen, die Ringe eng an den Seiten halten.','Mit den Füßen mitdrücken und zum Start zurückkehren.','Die Gurte senkrecht halten','Erst am festen Barren üben und beide Füße am Boden lassen','An festen Holmen bleiben','Die Ringe oben kurz ruhig halten'),
  ('ringdip','en','Grounded ring dip','Keep the rings steady during assisted bending','Hold inspected low rings beside the hips with knees soft and feet planted.','Bend elbows and knees a little, keeping rings close to the sides.','Push through the feet to return to the start.','Keep straps vertical','Practise on fixed rails first and keep both feet grounded','Stay on fixed rails','Hold the rings still briefly at the top'),
  ('slowdip','de','Langsames Absenken am Barren mit Aufstehhilfe','Den Rückweg mit den Beinen unterstützen','An geprüften niedrigen Holmen aufrecht stützen, Füße knapp über dem Boden.','Über drei Zählzeiten mit kleiner Ellenbogenbeugung absenken, bis die Füße aufsetzen.','Mit Beinkraft zurück in den Stand drücken.','Die Schultern ruhig halten','Nur nach sicherem Stütz ohne Zusatzlast beginnen','Beide Füße durchgehend belasten','Das Tempo ohne Unterbrechung halten'),
  ('slowdip','en','Three-count dip descent with leg-assisted return','Use the legs to assist the return','Hold an upright support on inspected low rails with feet just off the ground.','Lower for three counts with a small elbow bend until the feet touch down.','Push through the legs to stand up.','Keep shoulders steady','Start only after mastering support without added load','Keep both feet loaded throughout','Maintain an even tempo'),
  ('widedip','de','Gestützter Brustdip an etwas breiteren Holmen','Den Druck auf beide Hände verteilen','Zwischen festen, etwas mehr als schulterbreiten Holmen mit beiden Füßen am Boden stehen und leicht vorlehnen.','Knie und Ellenbogen wenig beugen, Hände unter den Ellenbogen halten.','Mit beiden Füßen in den Stand drücken.','Die Unterarme senkrecht lassen','Bei zu breiten Holmen aussetzen und immer Bodenkontakt halten','Schulterbreite Holme wählen','Kurz über dem Umkehrpunkt halten'),
  ('widedip','en','Assisted chest dip on slightly wider rails','Share pressure between both hands','Stand with both feet grounded between fixed rails just wider than shoulder width and lean forward slightly.','Bend knees and elbows a little with hands under the elbows.','Press through both feet to stand.','Keep forearms vertical','Skip overly wide rails and maintain foot contact throughout','Choose shoulder-width rails','Pause just above the turning point'),
  ('kipprep','de','Kleiner Schwung im aktiven Hang','Einen kleinen Pendelweg selbst abbremsen','Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und die Füße im aktiven Hang knapp anheben.','Den Bauch anspannen und beide Füße nur leicht nach vorn führen.','In die Senkrechte zurückkehren, stoppen und auf der Matte absetzen.','Beide Hände fest geschlossen halten','Erst nach sicherem Hang beginnen und weder umgreifen noch umsetzen','Mit Bodenkontakt greifen','In der Mitte ohne Nachpendeln stoppen'),
  ('kipprep','en','Small active hang swing','Brake a small swing under control','Take an overhand grip on a checked reachable bar over a mat and lift the feet slightly into active hang.','Brace and bring both feet just slightly forward.','Return to vertical, stop and set feet down on the mat.','Keep both hands closed around the bar','Master the hang first and avoid any grip change or turnover','Grip with feet down','Stop in the middle without a second swing'),
  ('lowturn','de','Stützwechsel an der niedrigen Stange mit Bodenhilfe','Den Übergang vom Zug zum Stütz mit Beinhilfe üben','Auf einer Matte vor einer geprüften brusthohen Stange beide Füße aufstellen, im Obergriff fassen und die Knie beugen.','Die Brust nah zur Stange ziehen und mit den Beinen hochdrücken, bis beide Schultern leicht über der Stange stehen.','Mit gebeugten Knien kontrolliert in die Ausgangslage zurückkehren.','Beide Ellenbogen gleichzeitig führen','Nur nach sicherem Zug und Stütz üben und beide Sohlen auf der Matte halten','Nur zur Stange ziehen','Den Übergang langsamer führen'),
  ('lowturn','en','Foot-assisted low bar transition','Practise the pull to support transition using the legs','Plant both feet on a mat in front of an inspected chest-high bar, grip overhand and bend the knees.','Pull the chest close and push through the legs until both shoulders are just over the bar.','Bend knees to return to the start with control.','Move both elbows together','Master pulling and support first and keep both soles on the mat','Only pull towards the bar','Slow down the transition'),
  ('underpull','de','Enger Klimmzug im Untergriff ohne Zusatzlast','Den Zug mit engem Untergriff kontrollieren','Eine geprüfte erreichbare Stange über einer Matte knapp innerhalb der Schulterbreite im Untergriff fassen und aktiv hängen.','Die Ellenbogen nach unten ziehen und das Kinn ohne Vorstrecken bis zur Stange führen.','Langsam absenken und die Füße auf der Matte abstellen.','Den Rumpf ruhig halten','Nur mit sicherem Klimmzug ohne Schwung oder Zusatzlast beginnen','Mit Bodenkontakt ziehen','Oben kurz halten'),
  ('underpull','en','Close underhand chin-up without added load','Control a close underhand pull','Take an underhand grip just inside shoulder width on an inspected reachable bar over a mat and hang actively.','Draw elbows down and bring the chin to the bar without craning forward.','Lower slowly and place the feet on the mat.','Keep the trunk still','Master a strict chin-up first and avoid swinging or added load','Pull with feet grounded','Pause briefly at the top'),
  ('highpull','de','Hoher Klimmzug im Obergriff ohne Umsetzen','Die Brust mit einem ruhigen Zug anheben','Über einer Matte eine geprüfte erreichbare Stange im schulterbreiten Obergriff fassen und aktiv hängen.','Die obere Brust ohne Schwung in Richtung Stange ziehen und unter der Stange bleiben.','Langsam absenken und die Füße auf der Matte abstellen.','Die Ellenbogen zu den Rippen ziehen','Erst nach sicheren Klimmzügen beginnen und weder umgreifen noch umsetzen','Nur bis auf Augenhöhe ziehen','Den höchsten sicheren Punkt kurz halten'),
  ('highpull','en','Strict high pull-up without turnover','Lift the chest with a smooth pull','Take a shoulder-width overhand grip on an inspected reachable bar over a mat and hang actively.','Pull the upper chest towards the bar without swinging and stay below it.','Lower slowly and set the feet on the mat.','Draw elbows towards the ribs','Master strict pull-ups first and avoid a grip change or turnover','Pull only to eye level','Pause briefly at the highest controlled point'),
  ('topdown','de','Vom Stütz zum Zug mit Bodenhilfe','Den Rückweg aus dem Stütz an der niedrigen Stange üben','Auf einer Matte an einer geprüften niedrigen Stange stehen und im Obergriff mit beiden Händen leicht von oben aufstützen.','Die Knie beugen und beide Schultern langsam hinter die Stange führen, bis die Brust auf Stangenhöhe ist.','Mit den Beinen zum Stand drücken und die Hände lösen.','Die Brust dicht an der Stange führen','Erst nach sicherem Stütz üben und beide Füße durchgehend auf der Matte lassen','Nur leicht die Knie beugen','Die Rückbewegung langsamer ausführen'),
  ('topdown','en','Grounded support to pull transition','Practise the descent from support on a low bar','Stand on a mat at a checked low bar and lean lightly onto both hands from above with an overhand grip.','Bend the knees and slowly bring both shoulders behind the bar until the chest is level with it.','Press through the legs to stand and release the hands.','Keep the chest close to the bar','Master support first and keep both feet on the mat throughout','Use a small knee bend','Slow down the descent')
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
  CASE WHEN code='bearpause' THEN 'locomotion-transition'
    WHEN regions='forearms-grip' THEN 'grip-hang' WHEN category='grip-rig' THEN 'pull-support'
    WHEN category='carry-lift' THEN 'carry-load' ELSE 'strength-conditioning' END,'primary' FROM import_proposals;
DELETE FROM exercise_equipment WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,IF(p.code IN ('wristup','wristin','bellhinge') AND q.seed_key='external-dumbbell',2,1)
  FROM import_proposals p JOIN equipment q ON list_contains(string_split(p.material,','),q.seed_key);
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,IF(p.code IN ('wristup','wristin','bellhinge') AND q.seed_key='external-dumbbell',2,1)
  FROM import_proposals p JOIN equipment q ON list_contains(string_split(p.material,','),q.seed_key);
UPDATE exercise_environment_reviews v SET review_status='pending',replacement_equipment=p.material,
  reason='Outdoor-Aufbau, Altersgrenze, Material und Kapazität vor Ort prüfen.'
FROM import_proposals p WHERE v.review_status='catalog' AND v.exercise_id=p.id;
INSERT INTO exercise_source_references (exercise_id,provider,title,source_url,source_type,notes)
SELECT id,'OCRCraft','Outdoor · '||title,'/exercises/'||id::VARCHAR||'#outdoor-import','ai_assisted',
  'Vorschlag für eine Fachprüfung. Altersgrenze, Material, Technik und Aufsicht lokal bestätigen.'
FROM import_coaching WHERE locale='de';


-- These drafts show a different setup or action. Never overwrite review notes or approvals.
CREATE TEMP TABLE stale_drafts AS SELECT m.id FROM exercise_media_assets m
JOIN legacy_art a ON m.storage_key=a.file_key AND m.sha256=a.digest
JOIN import_proposals p ON p.original=a.original AND m.exercise_id=p.id
WHERE a.mismatch=1 AND m.review_status='pending' AND m.reviewed_at IS NULL AND m.reviewed_by IS NULL
  AND m.text_match_review='unreviewed';
-- Leave job-linked pending (non-primary) history intact for the reviewer.
DELETE FROM stale_drafts WHERE id IN (SELECT asset_id FROM exercise_image_generation_jobs WHERE asset_id IS NOT NULL);
UPDATE exercise_media_assets SET text_match_review='needs_changes' WHERE id IN (SELECT id FROM stale_drafts);
UPDATE exercise_media_assets SET is_primary=false WHERE is_primary AND id IN (SELECT id FROM stale_drafts);
DROP TABLE stale_drafts;
DROP TABLE legacy_art;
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
  ('named/birch/bearpause-v1.png','b5270faef0ef0ff1094b417748834c50db071537aca08bfde632396292b9bc10',2172,724,'alternating bear crawl','gTGciXz','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4591127f-8e58-4596-8910-9b822273e523

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Crawlen / Crawl

German exercise reference
Name: Bärengang mit Halt nach jedem Schritt
Summary: Diagonal gehen und nach jedem Schritt das Gleichgewicht finden
Purpose: Diagonal gehen und nach jedem Schritt das Gleichgewicht finden
Setup: Auf einer freien weichen Bahn im Vierfüßler starten, Hände unter den Schultern und Knie unter der Hüfte.
Starting position: Auf einer freien weichen Bahn im Vierfüßler starten, Hände unter den Schultern und Knie unter der Hüfte.
Ordered execution: 1. Auf einer freien weichen Bahn im Vierfüßler starten, Hände unter den Schultern und Knie unter der Hüfte.
2. Die Knie wenig anheben, rechte Hand und linken Fuß zusammen kurz vorsetzen und anhalten.
3. Linke Hand und rechten Fuß vorsetzen, kurz stillhalten und beide Knie absetzen.
Finish and reset: Linke Hand und rechten Fuß vorsetzen, kurz stillhalten und beide Knie absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken ruhig halten; Nur mit Abstand auf steinfreier Bahn starten
Quality criteria: Den Rücken ruhig halten. Nur mit Abstand auf steinfreier Bahn starten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken ruhig halten. Mit Knien am Boden krabbeln.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit Abstand auf steinfreier Bahn starten.
Prerequisites: Stoppsignal verstehen. Nur mit Abstand auf steinfreier Bahn starten.
Fallback: Mit Knien am Boden krabbeln
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bear crawl with a stop after each step
Summary: Balance after each diagonal step
Purpose: Balance after each diagonal step
Setup: Start on all fours on a clear soft lane with hands below shoulders and knees below hips.
Starting position: Start on all fours on a clear soft lane with hands below shoulders and knees below hips.
Ordered execution: 1. Start on all fours on a clear soft lane with hands below shoulders and knees below hips.
2. Hover the knees low, advance right hand and left foot a short step together and pause.
3. Advance left hand and right foot, pause and rest both knees down.
Finish and reset: Advance left hand and right foot, pause and rest both knees down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the back steady; Use a clear stone-free lane with space ahead
Quality criteria: Keep the back steady. Use a clear stone-free lane with space ahead.
Common mistakes and corrections: Control is lost. → Keep the back steady. Crawl with knees down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a clear stone-free lane with space ahead.
Prerequisites: Understand the stop signal. Use a clear stone-free lane with space ahead.
Fallback: Crawl with knees down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Side view. Low crawl, no upright walking.'),
  ('named/birch/wallmarch-v2.png','1df1dbcf6c7a2a62642b6b400659b3d2e850fa1aa86b6c99721da66a3bdddbd5',2172,724,'march sit (wall)','0624','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 979275ec-6996-4ffa-aa95-75e59f637f41

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Balancieren / Balance, Kniebeuge / Squat

German exercise reference
Name: Kleine Schritte im hohen Wandsitz
Summary: Im Wandsitz das Gewicht von einem Fuß auf den anderen verlagern
Purpose: Im Wandsitz das Gewicht von einem Fuß auf den anderen verlagern
Setup: Mit dem Rücken an einer festen Wand stehen, die Füße etwas nach vorn setzen und die Knie leicht beugen.
Starting position: Mit dem Rücken an einer festen Wand stehen, die Füße etwas nach vorn setzen und die Knie leicht beugen.
Ordered execution: 1. Mit dem Rücken an einer festen Wand stehen, die Füße etwas nach vorn setzen und die Knie leicht beugen.
2. Bei stetigem Wandkontakt den rechten Fuß knapp anheben und wieder aufsetzen.
3. Den linken Fuß kurz anheben, absetzen und mit beiden Füßen am Boden aufrichten.
Finish and reset: Den linken Fuß kurz anheben, absetzen und mit beiden Füßen am Boden aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken waagerecht halten; Nur nach stabilem Wandsitz auf griffigem Boden beginnen
Quality criteria: Das Becken waagerecht halten. Nur nach stabilem Wandsitz auf griffigem Boden beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken waagerecht halten. Beide Füße am Boden lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach stabilem Wandsitz auf griffigem Boden beginnen.
Prerequisites: Stoppsignal verstehen. Nur nach stabilem Wandsitz auf griffigem Boden beginnen.
Fallback: Beide Füße am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small steps in a high wall sit
Summary: Shift weight from foot to foot against the wall
Purpose: Shift weight from foot to foot against the wall
Setup: Stand with the back against a solid wall, step feet slightly forward and bend knees a little.
Starting position: Stand with the back against a solid wall, step feet slightly forward and bend knees a little.
Ordered execution: 1. Stand with the back against a solid wall, step feet slightly forward and bend knees a little.
2. Keep the back against the wall, lift the right foot just clear and replace it.
3. Briefly lift the left foot, set it down and rise with both feet grounded.
Finish and reset: Briefly lift the left foot, set it down and rise with both feet grounded.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips level; Require a steady wall sit on grippy ground
Quality criteria: Keep hips level. Require a steady wall sit on grippy ground.
Common mistakes and corrections: Control is lost. → Keep hips level. Leave both feet down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady wall sit on grippy ground.
Prerequisites: Understand the stop signal. Require a steady wall sit on grippy ground.
Fallback: Leave both feet down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Show back against a wall at all times. Only a tiny foot lift in centre. Front view. Vertical wall. First view both feet down. Second view shoe on viewer''s LEFT lifted, opposite shoe grounded. Last view shoe on viewer''s RIGHT lifted and opposite shoe grounded. Different knees alternate.'),
  ('named/birch/lowpress-v1.png','e317eee51108a847446b5268bdf06987adaf46cee58688a047ff20b211142f46',1920,819,'scapula dips','3012','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7cee0e1c-57a3-482a-8abc-1f36a9bcf5ca

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Niedriger Barren / Low parallel bars (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schultertiefzug im Stand am niedrigen Barren
Summary: Die Schulterblätter bei langen Armen kontrollieren
Purpose: Die Schulterblätter bei langen Armen kontrollieren
Setup: Aufrecht zwischen zwei geprüften niedrigen Barrenholmen stehen und beide Holme mit langen Armen fassen.
Starting position: Aufrecht zwischen zwei geprüften niedrigen Barrenholmen stehen und beide Holme mit langen Armen fassen.
Ordered execution: 1. Aufrecht zwischen zwei geprüften niedrigen Barrenholmen stehen und beide Holme mit langen Armen fassen.
2. Die Hände leicht nach unten drücken, sodass die Schultern von den Ohren weg wandern und beide Füße am Boden bleiben.
3. Den Druck lösen und nach sicherem Stand die Hände öffnen.
Finish and reset: Den Druck lösen und nach sicherem Stand die Hände öffnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen locker gestreckt lassen; Die Füße durchgehend belasten und nicht frei hängen
Quality criteria: Die Ellenbogen locker gestreckt lassen. Die Füße durchgehend belasten und nicht frei hängen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen locker gestreckt lassen. Die Schultern ohne Holme senken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Füße durchgehend belasten und nicht frei hängen.
Prerequisites: Stoppsignal verstehen. Die Füße durchgehend belasten und nicht frei hängen.
Fallback: Die Schultern ohne Holme senken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing shoulder depression on low parallel bars
Summary: Control shoulder blade movement with long arms
Purpose: Control shoulder blade movement with long arms
Setup: Stand tall between two checked low parallel bars with long arms holding both rails.
Starting position: Stand tall between two checked low parallel bars with long arms holding both rails.
Ordered execution: 1. Stand tall between two checked low parallel bars with long arms holding both rails.
2. Press down gently to move shoulders away from the ears while both feet stay on the ground.
3. Release pressure and let go once standing steadily.
Finish and reset: Release pressure and let go once standing steadily.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbows long but soft; Keep weight on the feet throughout without hanging
Quality criteria: Keep elbows long but soft. Keep weight on the feet throughout without hanging.
Common mistakes and corrections: Control is lost. → Keep elbows long but soft. Lower the shoulders without rails.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep weight on the feet throughout without hanging.
Prerequisites: Understand the stop signal. Keep weight on the feet throughout without hanging.
Fallback: Lower the shoulders without rails
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Show both shoes on floor. Two low support rails beside hips.'),
  ('named/birch/seatpress-v1.png','6e8aadacdc569c5752aff869205a9ebf0b4b2794b40187312cf5d293edf7720f',2172,724,'exercise ball dip','1744','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a354435e-06bf-4040-b376-9426be5b3f74

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Im Sitzen auf die Box drücken
Summary: Armdruck üben und dabei sitzen bleiben
Purpose: Armdruck üben und dabei sitzen bleiben
Setup: Auf einer festen niedrigen Box sitzen, beide Füße flach aufstellen und die Handflächen neben den Hüften ablegen.
Starting position: Auf einer festen niedrigen Box sitzen, beide Füße flach aufstellen und die Handflächen neben den Hüften ablegen.
Ordered execution: 1. Auf einer festen niedrigen Box sitzen, beide Füße flach aufstellen und die Handflächen neben den Hüften ablegen.
2. Sanft in die Box drücken und den Oberkörper aufrichten, das Gesäß bleibt auf der Box.
3. Die Hände entspannen und die Arme locker auf die Oberschenkel legen.
Finish and reset: Die Hände entspannen und die Arme locker auf die Oberschenkel legen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern tief lassen; Nur bei fester Box und vollem Fußkontakt beginnen
Quality criteria: Schultern tief lassen. Nur bei fester Box und vollem Fußkontakt beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern tief lassen. Nur die Handflächen auflegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei fester Box und vollem Fußkontakt beginnen.
Prerequisites: Stoppsignal verstehen. Nur bei fester Box und vollem Fußkontakt beginnen.
Fallback: Nur die Handflächen auflegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated palm press on a box
Summary: Practise pressing down while staying seated
Purpose: Practise pressing down while staying seated
Setup: Sit on a solid low box with feet flat and both palms beside the hips.
Starting position: Sit on a solid low box with feet flat and both palms beside the hips.
Ordered execution: 1. Sit on a solid low box with feet flat and both palms beside the hips.
2. Gently press down into the box and sit taller with hips staying on the box.
3. Relax the hands and rest the arms on the thighs.
Finish and reset: Relax the hands and rest the arms on the thighs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders low; Use a stable box with both feet fully grounded
Quality criteria: Keep shoulders low. Use a stable box with both feet fully grounded.
Common mistakes and corrections: Control is lost. → Keep shoulders low. Simply place the palms down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a stable box with both feet fully grounded.
Prerequisites: Understand the stop signal. Use a stable box with both feet fully grounded.
Fallback: Simply place the palms down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hips stay seated on box in all three views.'),
  ('named/birch/crossreach-v2.png','11fb9734b983f608141d0e91909ba0c85812ab63be8df4397fd31f3bb1771ca1',2172,724,'superman push-up','0803','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 59f41ed7-98bc-49fd-9bca-40f522e0f87b

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Core / Core, secondary: Brust / Chest, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Diagonale Streckung im schrägen Stütz
Summary: Den Rumpf beim diagonalen Entlasten stabil halten
Purpose: Den Rumpf beim diagonalen Entlasten stabil halten
Setup: Beide Hände an einer festen hohen Box aufsetzen und im schrägen Stütz die Füße breit aufstellen.
Starting position: Beide Hände an einer festen hohen Box aufsetzen und im schrägen Stütz die Füße breit aufstellen.
Ordered execution: 1. Beide Hände an einer festen hohen Box aufsetzen und im schrägen Stütz die Füße breit aufstellen.
2. Den rechten Arm nur ein Stück vorschieben und den linken Fuß knapp anheben, die linke Hand bleibt auf der Box.
3. Hand und Fuß wieder aufsetzen und erst nach einer Pause die Seite wechseln.
Finish and reset: Hand und Fuß wieder aufsetzen und erst nach einer Pause die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hüften parallel zum Boden halten; Nur bei sicherem Stütz und ohne gleichzeitigen Liegestütz beginnen
Quality criteria: Die Hüften parallel zum Boden halten. Nur bei sicherem Stütz und ohne gleichzeitigen Liegestütz beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hüften parallel zum Boden halten. Nur den Fuß entlasten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem Stütz und ohne gleichzeitigen Liegestütz beginnen.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem Stütz und ohne gleichzeitigen Liegestütz beginnen.
Fallback: Nur den Fuß entlasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Diagonal reach in an incline plank
Summary: Stabilise the trunk during a diagonal weight shift
Purpose: Stabilise the trunk during a diagonal weight shift
Setup: Plant both hands on a fixed high box and set feet apart in an incline plank.
Starting position: Plant both hands on a fixed high box and set feet apart in an incline plank.
Ordered execution: 1. Plant both hands on a fixed high box and set feet apart in an incline plank.
2. Reach the right arm slightly forward and lift the left foot just clear, keeping the left palm on the box.
3. Replace hand and foot and pause before changing sides.
Finish and reset: Replace hand and foot and pause before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips square to the ground; Require a secure plank and do not lower into a push-up during the reach
Quality criteria: Keep hips square to the ground. Require a secure plank and do not lower into a push-up during the reach.
Common mistakes and corrections: Control is lost. → Keep hips square to the ground. Unweight only the foot.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a secure plank and do not lower into a push-up during the reach.
Prerequisites: Understand the stop signal. Require a secure plank and do not lower into a push-up during the reach.
Fallback: Unweight only the foot
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Long side view, hand elevated on box. Only middle frame lifts opposite arm and leg. Middle frame must visibly have one arm fully extended ahead in air, palm NOT on box, opposite leg lifted straight slightly, other hand planted. Distinct limbs. Camera three-quarter from above.'),
  ('named/birch/clockstep-v1.png','4ccbfd3c6ba18de4bee6a98d45d7c7846214f594892dbd90a8b6379f410c2de4',2172,724,'clock push-up extreme','xOXZJRZ','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e70e32ff-4e84-4506-b4c3-a2fd00e5064c

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Agilität / Richtungswechsel / Agility, Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Seitlicher Handwechsel vor dem Boxliegestütz
Summary: Den Stütz vor dem Beugen sicher neu setzen
Purpose: Den Stütz vor dem Beugen sicher neu setzen
Setup: An der Mitte einer breiten festen Box beide Hände aufsetzen und einen stabilen schrägen Stütz einnehmen.
Starting position: An der Mitte einer breiten festen Box beide Hände aufsetzen und einen stabilen schrägen Stütz einnehmen.
Ordered execution: 1. An der Mitte einer breiten festen Box beide Hände aufsetzen und einen stabilen schrägen Stütz einnehmen.
2. Die rechte Hand etwas nach rechts setzen und erst mit beiden Händen fest auf der Box einen kleinen Liegestütz ausführen.
3. Nach vollständigem Hochdrücken die rechte Hand zur Mitte zurücksetzen und stabilisieren.
Finish and reset: Nach vollständigem Hochdrücken die rechte Hand zur Mitte zurücksetzen und stabilisieren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße bleiben stehen; Nur nach sicherem Boxliegestütz und nie im Absenken eine Hand lösen
Quality criteria: Die Füße bleiben stehen. Nur nach sicherem Boxliegestütz und nie im Absenken eine Hand lösen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße bleiben stehen. Beide Hände an ihrem Platz lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Boxliegestütz und nie im Absenken eine Hand lösen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Boxliegestütz und nie im Absenken eine Hand lösen.
Fallback: Beide Hände an ihrem Platz lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Side hand step before an incline push-up
Summary: Reset the support before bending the elbows
Purpose: Reset the support before bending the elbows
Setup: Plant both hands near the middle of a wide fixed box and establish a stable incline plank.
Starting position: Plant both hands near the middle of a wide fixed box and establish a stable incline plank.
Ordered execution: 1. Plant both hands near the middle of a wide fixed box and establish a stable incline plank.
2. Step the right hand slightly right and perform a shallow push-up only once both palms are firmly planted.
3. Press all the way up before bringing the right hand back to centre and steadying the body.
Finish and reset: Press all the way up before bringing the right hand back to centre and steadying the body.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep feet planted; Require a stable incline push-up and never release a hand while lowering
Quality criteria: Keep feet planted. Require a stable incline push-up and never release a hand while lowering.
Common mistakes and corrections: Control is lost. → Keep feet planted. Keep both hands in place.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a stable incline push-up and never release a hand while lowering.
Prerequisites: Understand the stop signal. Require a stable incline push-up and never release a hand while lowering.
Fallback: Keep both hands in place
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hands on top of wide box, feet on ground, both hands stay on the box while lowering.'),
  ('named/birch/decline-v1.png','aa8988ecc5353862ee763328ea2d80e11ed61f5e14b29578cd625eadc4938a04',2172,724,'decline push-up','0279','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 77a30ecb-aa88-4639-a1ca-00e55b96a84d

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Liegestütz mit Füßen auf niedriger Box
Summary: Den Körper bei erhöhten Füßen in einer Linie halten
Purpose: Den Körper bei erhöhten Füßen in einer Linie halten
Setup: Hände auf griffigen Boden setzen und die Fußspitzen einzeln auf eine niedrige fixierte Box stellen.
Starting position: Hände auf griffigen Boden setzen und die Fußspitzen einzeln auf eine niedrige fixierte Box stellen.
Ordered execution: 1. Hände auf griffigen Boden setzen und die Fußspitzen einzeln auf eine niedrige fixierte Box stellen.
2. Mit den Füßen auf der Box die Brust ein kleines Stück zum Boden senken.
3. Als Einheit hochdrücken und die Füße nacheinander sicher absetzen.
Finish and reset: Als Einheit hochdrücken und die Füße nacheinander sicher absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Kopf in Rückenverlängerung halten; Erst nach sicherem Bodenliegestütz und mit geprüfter Box beginnen
Quality criteria: Den Kopf in Rückenverlängerung halten. Erst nach sicherem Bodenliegestütz und mit geprüfter Box beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Kopf in Rückenverlängerung halten. Füße am Boden lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Bodenliegestütz und mit geprüfter Box beginnen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Bodenliegestütz und mit geprüfter Box beginnen.
Fallback: Füße am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Push-up with feet on a low box
Summary: Hold a straight body line with feet raised
Purpose: Hold a straight body line with feet raised
Setup: Place hands on grippy ground and set the toes one foot at a time on a fixed low box.
Starting position: Place hands on grippy ground and set the toes one foot at a time on a fixed low box.
Ordered execution: 1. Place hands on grippy ground and set the toes one foot at a time on a fixed low box.
2. With feet on the box lower the chest a short way towards the ground.
3. Press up as a unit and step the feet down one at a time.
Finish and reset: Press up as a unit and step the feet down one at a time.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the head in line with the back; Require a stable floor push-up and a checked box
Quality criteria: Keep the head in line with the back. Require a stable floor push-up and a checked box.
Common mistakes and corrections: Control is lost. → Keep the head in line with the back. Keep feet on the ground.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a stable floor push-up and a checked box.
Prerequisites: Understand the stop signal. Require a stable floor push-up and a checked box.
Fallback: Keep feet on the ground
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Only toes on low box, hands flat on ground. Finish by stepping down.'),
  ('named/birch/diamond-v1.png','82e15a62a0f213a304cd2566db9c99b0437dd71bd1d4ee5a9633660cb385b5e2',2172,724,'diamond push-up','0283','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c5a35b12-005a-4dc6-b3b6-c1d3b89114cf

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Diamantliegestütz mit kurzer Abwärtsbewegung
Summary: Die Ellenbogen bei eng gesetzten Händen strecken
Purpose: Die Ellenbogen bei eng gesetzten Händen strecken
Setup: Im hohen Stütz die Hände unter der Brust nahe zusammenstellen, Daumen und Zeigefinger bilden eine kleine Raute.
Starting position: Im hohen Stütz die Hände unter der Brust nahe zusammenstellen, Daumen und Zeigefinger bilden eine kleine Raute.
Ordered execution: 1. Im hohen Stütz die Hände unter der Brust nahe zusammenstellen, Daumen und Zeigefinger bilden eine kleine Raute.
2. Bei ruhigem Rumpf die Ellenbogen eng beugen und die Brust ein Stück zur Raute senken.
3. Gleichmäßig hochdrücken und beide Knie zum Abschluss absetzen.
Finish and reset: Gleichmäßig hochdrücken und beide Knie zum Abschluss absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rumpf in einer Linie halten; Erst nach sicherem engem Liegestütz und ohne Druckschmerz im Handgelenk beginnen
Quality criteria: Den Rumpf in einer Linie halten. Erst nach sicherem engem Liegestütz und ohne Druckschmerz im Handgelenk beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rumpf in einer Linie halten. Hände etwas weiter auseinander setzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem engem Liegestütz und ohne Druckschmerz im Handgelenk beginnen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem engem Liegestütz und ohne Druckschmerz im Handgelenk beginnen.
Fallback: Hände etwas weiter auseinander setzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short-range diamond push-up
Summary: Extend the elbows with closely placed hands
Purpose: Extend the elbows with closely placed hands
Setup: In high plank place hands close together beneath the chest with thumbs and index fingers forming a small diamond.
Starting position: In high plank place hands close together beneath the chest with thumbs and index fingers forming a small diamond.
Ordered execution: 1. In high plank place hands close together beneath the chest with thumbs and index fingers forming a small diamond.
2. Keep the trunk steady, bend elbows close to the sides and lower the chest slightly towards the diamond.
3. Press evenly back up and finish by resting both knees down.
Finish and reset: Press evenly back up and finish by resting both knees down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Hold a straight body line; Require a steady narrow push-up and comfortable wrists
Quality criteria: Hold a straight body line. Require a steady narrow push-up and comfortable wrists.
Common mistakes and corrections: Control is lost. → Hold a straight body line. Space hands a little farther apart.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady narrow push-up and comfortable wrists.
Prerequisites: Understand the stop signal. Require a steady narrow push-up and comfortable wrists.
Fallback: Space hands a little farther apart
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Close palms under chest, elbows tucked.'),
  ('named/birch/bikeband-v2.png','610ec6b124b6e5d5281fcbefbbea606ce1f63a8eceb98d417bd65549ab0cdd72',2172,724,'band bicycle crunch','0972','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3470a286-5475-4249-8f61-d658c35da493

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Fahrradcrunch mit leichtem Miniband
Summary: Den Rumpf bei wechselndem Beindruck drehen
Purpose: Den Rumpf bei wechselndem Beindruck drehen
Setup: In Rückenlage auf der Matte mit geprüftem Miniband um beide Mittelfüße die Knie anwinkeln, Fingerspitzen an die Schläfen legen.
Starting position: In Rückenlage auf der Matte mit geprüftem Miniband um beide Mittelfüße die Knie anwinkeln, Fingerspitzen an die Schläfen legen.
Ordered execution: 1. In Rückenlage auf der Matte mit geprüftem Miniband um beide Mittelfüße die Knie anwinkeln, Fingerspitzen an die Schläfen legen.
2. Die rechte Schulter leicht zum linken Knie drehen und das rechte Bein schräg nach oben strecken.
3. Über die Mitte zurückkehren, beide Füße absetzen und das Band vor dem Seitenwechsel prüfen.
Finish and reset: Über die Mitte zurückkehren, beide Füße absetzen und das Band vor dem Seitenwechsel prüfen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Hände ziehen nicht am Kopf; Nur nach sicherem Fahrradcrunch mit rutschfestem Band auf festen Schuhen üben
Quality criteria: Die Hände ziehen nicht am Kopf. Nur nach sicherem Fahrradcrunch mit rutschfestem Band auf festen Schuhen üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Hände ziehen nicht am Kopf. Das Band weglassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Fahrradcrunch mit rutschfestem Band auf festen Schuhen üben.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Fahrradcrunch mit rutschfestem Band auf festen Schuhen üben.
Fallback: Das Band weglassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bicycle crunch with a light mini band
Summary: Rotate the trunk while alternating leg pressure
Purpose: Rotate the trunk while alternating leg pressure
Setup: Lie on a mat with a checked mini band around both midfeet, knees bent and fingertips at temples.
Starting position: Lie on a mat with a checked mini band around both midfeet, knees bent and fingertips at temples.
Ordered execution: 1. Lie on a mat with a checked mini band around both midfeet, knees bent and fingertips at temples.
2. Turn the right shoulder slightly towards the left knee and extend the right leg diagonally upwards.
3. Return through centre, set feet down and check the band before swapping sides.
Finish and reset: Return through centre, set feet down and check the band before swapping sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Do not pull the head; Require a steady bicycle crunch with a secure band on closed shoes
Quality criteria: Do not pull the head. Require a steady bicycle crunch with a secure band on closed shoes.
Common mistakes and corrections: Control is lost. → Do not pull the head. Remove the band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady bicycle crunch with a secure band on closed shoes.
Prerequisites: Understand the stop signal. Require a steady bicycle crunch with a secure band on closed shoes.
Fallback: Remove the band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Small loop around both SHOES, never around thighs, no pedalling machine. Essential item, always visible: a thick bright orange elastic resistance loop stretched from the sole of one shoe to the sole of the other shoe in every frame. In frame two both feet are in the air with band stretched diagonally and bent knee close to chest.'),
  ('named/birch/bandopen-v1.png','c0648a9ab264cacfc03253e94d6d4029cd670acf0001827c1c0ce224bc9e2aa2',2172,724,'band reverse fly','0993','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2028f56d-700c-48c3-afaf-69dc6fb5df4b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Widerstandsband vor der Brust auseinanderziehen
Summary: Den oberen Rücken beim Öffnen der Arme ansteuern
Purpose: Den oberen Rücken beim Öffnen der Arme ansteuern
Setup: Aufrecht stehen und ein geprüftes leichtes Widerstandsband mit beiden Händen vor der Brust halten.
Starting position: Aufrecht stehen und ein geprüftes leichtes Widerstandsband mit beiden Händen vor der Brust halten.
Ordered execution: 1. Aufrecht stehen und ein geprüftes leichtes Widerstandsband mit beiden Händen vor der Brust halten.
2. Die Hände auf Brusthöhe gleichmäßig auseinanderführen und die Ellenbogen locker gestreckt lassen.
3. Die Hände langsam wieder annähern, bis das Band entspannt ist.
Finish and reset: Die Hände langsam wieder annähern, bis das Band entspannt ist.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern tief lassen; Band vorab auf Schäden prüfen und unter Gesichtshöhe führen
Quality criteria: Schultern tief lassen. Band vorab auf Schäden prüfen und unter Gesichtshöhe führen.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern tief lassen. Ohne Band öffnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Band vorab auf Schäden prüfen und unter Gesichtshöhe führen.
Prerequisites: Stoppsignal verstehen. Band vorab auf Schäden prüfen und unter Gesichtshöhe führen.
Fallback: Ohne Band öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Chest-height band pull-apart
Summary: Engage the upper back as the arms open
Purpose: Engage the upper back as the arms open
Setup: Stand tall holding a checked light resistance band in both hands in front of the chest.
Starting position: Stand tall holding a checked light resistance band in both hands in front of the chest.
Ordered execution: 1. Stand tall holding a checked light resistance band in both hands in front of the chest.
2. Separate hands evenly at chest height with the elbows long and soft.
3. Bring hands back together slowly until the band is slack.
Finish and reset: Bring hands back together slowly until the band is slack.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders down; Inspect the band and keep it below face height
Quality criteria: Keep shoulders down. Inspect the band and keep it below face height.
Common mistakes and corrections: Control is lost. → Keep shoulders down. Open arms without a band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Inspect the band and keep it below face height.
Prerequisites: Understand the stop signal. Inspect the band and keep it below face height.
Fallback: Open arms without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One horizontal resistance band held by both hands in front of chest.'),
  ('named/birch/sidebag-v1.png','bca8527d568275783838f39de846483a206b8d34c6739ccd139eef2513882e2f',2172,724,'barbell lateral lunge','1410','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 219caf49-6101-4445-86fa-e91498d5c820

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Adduktoren / Adductors, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace, Ausfallschritt / Lunge

German exercise reference
Name: Seitlicher Ausfallschritt mit leichtem Sandsack
Summary: Seitlich abbremsen und den Rumpf aufrecht halten
Purpose: Seitlich abbremsen und den Rumpf aufrecht halten
Setup: Hüftbreit stehen und einen leichten geschlossenen Sandsack mit beiden Armen vor die Brust nehmen.
Starting position: Hüftbreit stehen und einen leichten geschlossenen Sandsack mit beiden Armen vor die Brust nehmen.
Ordered execution: 1. Hüftbreit stehen und einen leichten geschlossenen Sandsack mit beiden Armen vor die Brust nehmen.
2. Nach rechts treten, die rechte Hüfte nach hinten führen und das rechte Knie beugen, beide Sohlen bleiben unten.
3. Über den rechten Fuß zurück in den Stand drücken und erst dann die Richtung wechseln.
Finish and reset: Über den rechten Fuß zurück in den Stand drücken und erst dann die Richtung wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das gebeugte Knie zeigt zur Fußspitze; Erst nach sicherem Seitenausfallschritt ohne Last und mit freiem Seitenraum üben
Quality criteria: Das gebeugte Knie zeigt zur Fußspitze. Erst nach sicherem Seitenausfallschritt ohne Last und mit freiem Seitenraum üben.
Common mistakes and corrections: Kontrolle geht verloren. → Das gebeugte Knie zeigt zur Fußspitze. Den Sandsack weglassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Seitenausfallschritt ohne Last und mit freiem Seitenraum üben.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Seitenausfallschritt ohne Last und mit freiem Seitenraum üben.
Fallback: Den Sandsack weglassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Lateral lunge with a light sandbag
Summary: Brake a sideways step with a tall torso
Purpose: Brake a sideways step with a tall torso
Setup: Stand hip-width and hug a light sealed sandbag against the chest with both arms.
Starting position: Stand hip-width and hug a light sealed sandbag against the chest with both arms.
Ordered execution: 1. Stand hip-width and hug a light sealed sandbag against the chest with both arms.
2. Step right, sit the right hip back and bend the right knee with both soles down.
3. Push through the right foot to return to standing before changing direction.
Finish and reset: Push through the right foot to return to standing before changing direction.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track the bent knee over the toes; Require a steady unloaded lateral lunge and clear space to each side
Quality criteria: Track the bent knee over the toes. Require a steady unloaded lateral lunge and clear space to each side.
Common mistakes and corrections: Control is lost. → Track the bent knee over the toes. Omit the sandbag.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady unloaded lateral lunge and clear space to each side.
Prerequisites: Understand the stop signal. Require a steady unloaded lateral lunge and clear space to each side.
Fallback: Omit the sandbag
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One soft sandbag, never a metal bar.'),
  ('named/birch/bellhinge-v1.png','ac4003fddba073b4570bd40db6e54b95ee60366eafe2eb72c6b37196f36465c1',2172,724,'dumbbell romanian deadlift','1459','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f78dea7e-040a-46f5-a496-fb92d5cf3874

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Rumänisches Kreuzheben mit zwei leichten Kurzhanteln
Summary: Die Hüfte bei ruhigem Rücken beugen und strecken
Purpose: Die Hüfte bei ruhigem Rücken beugen und strecken
Setup: Aufrecht stehen, die Knie leicht beugen und vor jedem Oberschenkel eine leichte Kurzhantel halten.
Starting position: Aufrecht stehen, die Knie leicht beugen und vor jedem Oberschenkel eine leichte Kurzhantel halten.
Ordered execution: 1. Aufrecht stehen, die Knie leicht beugen und vor jedem Oberschenkel eine leichte Kurzhantel halten.
2. Die Hüfte zurückschieben und beide Hanteln dicht an den Beinen bis knapp über die Knie führen.
3. Aus der Hüfte wieder aufrichten und beide Hanteln ruhig vor den Oberschenkeln halten.
Finish and reset: Aus der Hüfte wieder aufrichten und beide Hanteln ruhig vor den Oberschenkeln halten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken lang lassen; Erst nach sicherem Hüftknick ohne Gewicht und unter direkter Aufsicht belasten
Quality criteria: Den Rücken lang lassen. Erst nach sicherem Hüftknick ohne Gewicht und unter direkter Aufsicht belasten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken lang lassen. Ohne Hanteln üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Hüftknick ohne Gewicht und unter direkter Aufsicht belasten.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Hüftknick ohne Gewicht und unter direkter Aufsicht belasten.
Fallback: Ohne Hanteln üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Romanian deadlift with two light dumbbells
Summary: Hinge at the hips with a steady back
Purpose: Hinge at the hips with a steady back
Setup: Stand tall with knees soft and one light dumbbell in front of each thigh.
Starting position: Stand tall with knees soft and one light dumbbell in front of each thigh.
Ordered execution: 1. Stand tall with knees soft and one light dumbbell in front of each thigh.
2. Send hips back and keep both weights close to the legs until just above the knees.
3. Extend the hips to stand tall with both dumbbells still in front of the thighs.
Finish and reset: Extend the hips to stand tall with both dumbbells still in front of the thighs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the back long; Require a steady unloaded hinge and direct supervision before adding weight
Quality criteria: Keep the back long. Require a steady unloaded hinge and direct supervision before adding weight.
Common mistakes and corrections: Control is lost. → Keep the back long. Rehearse empty-handed.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady unloaded hinge and direct supervision before adding weight.
Prerequisites: Understand the stop signal. Require a steady unloaded hinge and direct supervision before adding weight.
Fallback: Rehearse empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One small dumbbell per hand, knees almost straight.'),
  ('named/birch/highcarry-v1.png','a44b6d5bdffa9d648b2a580b94b104eff998717744a658dbd1a2dfc36d3ac0db',1920,819,'dumbbell single arm overhead carry','3548','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0e0075a3-de48-412a-8b65-ac521b6b8849

Category and type: carry-lift; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kurzhantel / Dumbbell (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Seitlicher Core / Obliques, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Tragen / Carry, Gehen / Walk

German exercise reference
Name: Kurze Strecke mit einer leichten Kurzhantel über Kopf
Summary: Das Gewicht beim Gehen über der Schulter stabilisieren
Purpose: Das Gewicht beim Gehen über der Schulter stabilisieren
Setup: Nach geprüfter Überkopfposition auf freier Bahn eine leichte Kurzhantel rechts auf Schulterhöhe halten.
Starting position: Nach geprüfter Überkopfposition auf freier Bahn eine leichte Kurzhantel rechts auf Schulterhöhe halten.
Ordered execution: 1. Nach geprüfter Überkopfposition auf freier Bahn eine leichte Kurzhantel rechts auf Schulterhöhe halten.
2. Die Hantel kontrolliert über die Schulter drücken und bei ruhigem Rumpf zwei kleine Schritte gehen.
3. Stehen bleiben und die Hantel erst zur Schulter und dann mit beiden Händen nach unten führen.
Finish and reset: Stehen bleiben und die Hantel erst zur Schulter und dann mit beiden Händen nach unten führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberkörper aufrecht halten; Nur nach stabilem Halten über Kopf mit freiem Weg und direkter Aufsicht starten
Quality criteria: Den Oberkörper aufrecht halten. Nur nach stabilem Halten über Kopf mit freiem Weg und direkter Aufsicht starten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberkörper aufrecht halten. Die Hantel auf Schulterhöhe lassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach stabilem Halten über Kopf mit freiem Weg und direkter Aufsicht starten.
Prerequisites: Stoppsignal verstehen. Nur nach stabilem Halten über Kopf mit freiem Weg und direkter Aufsicht starten.
Fallback: Die Hantel auf Schulterhöhe lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short single-dumbbell overhead carry
Summary: Steady a load over the shoulder while walking
Purpose: Steady a load over the shoulder while walking
Setup: After checking overhead control hold a light dumbbell at the right shoulder in a clear lane.
Starting position: After checking overhead control hold a light dumbbell at the right shoulder in a clear lane.
Ordered execution: 1. After checking overhead control hold a light dumbbell at the right shoulder in a clear lane.
2. Press it steadily above the shoulder and take two short steps with the trunk still.
3. Stop walking, lower the weight to the shoulder and then bring it down using both hands.
Finish and reset: Stop walking, lower the weight to the shoulder and then bring it down using both hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stay upright; Require a steady overhead hold, a clear path and direct supervision
Quality criteria: Stay upright. Require a steady overhead hold, a clear path and direct supervision.
Common mistakes and corrections: Control is lost. → Stay upright. Keep the weight at the shoulder.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady overhead hold, a clear path and direct supervision.
Prerequisites: Understand the stop signal. Require a steady overhead hold, a clear path and direct supervision.
Fallback: Keep the weight at the shoulder
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One small dumbbell only, right arm overhead only in middle.'),
  ('named/birch/flutter-v1.png','2c1a5c1004c56e2afa84611ba7050d4ca35057f0243640e95612297f2ebcb0cb',2172,724,'flutter kicks','0459','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2b1793b5-eb3a-4473-b117-13de0db9aa66

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kleine Wechselschläge in Rückenlage
Summary: Beim Beinwechsel den Rücken auf der Matte stabilisieren
Purpose: Beim Beinwechsel den Rücken auf der Matte stabilisieren
Setup: Auf der Matte in Rückenlage den Kopf ablegen, die Arme neben den Körper legen und beide Beine nacheinander schräg anheben.
Starting position: Auf der Matte in Rückenlage den Kopf ablegen, die Arme neben den Körper legen und beide Beine nacheinander schräg anheben.
Ordered execution: 1. Auf der Matte in Rückenlage den Kopf ablegen, die Arme neben den Körper legen und beide Beine nacheinander schräg anheben.
2. Ein langes Bein etwas höher und das andere etwas tiefer führen und langsam wechseln.
3. Beide Knie beugen und die Füße nacheinander abstellen.
Finish and reset: Beide Knie beugen und die Füße nacheinander abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Ruhig weiteratmen; Nur bei stabilem Rücken beginnen und vor dem Hohlkreuz stoppen
Quality criteria: Ruhig weiteratmen. Nur bei stabilem Rücken beginnen und vor dem Hohlkreuz stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Ruhig weiteratmen. Die Knie stärker beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei stabilem Rücken beginnen und vor dem Hohlkreuz stoppen.
Prerequisites: Stoppsignal verstehen. Nur bei stabilem Rücken beginnen und vor dem Hohlkreuz stoppen.
Fallback: Die Knie stärker beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small supine flutter kicks
Summary: Keep the back steady as the legs alternate
Purpose: Keep the back steady as the legs alternate
Setup: Lie on a mat with head resting, arms alongside and legs lifted diagonally one at a time.
Starting position: Lie on a mat with head resting, arms alongside and legs lifted diagonally one at a time.
Ordered execution: 1. Lie on a mat with head resting, arms alongside and legs lifted diagonally one at a time.
2. Raise one long leg slightly and lower the other a little, then slowly alternate.
3. Bend both knees and set the feet down one at a time.
Finish and reset: Bend both knees and set the feet down one at a time.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep breathing freely; Require a stable back and stop before it arches
Quality criteria: Keep breathing freely. Require a stable back and stop before it arches.
Common mistakes and corrections: Control is lost. → Keep breathing freely. Bend the knees more.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a stable back and stop before it arches.
Prerequisites: Understand the stop signal. Require a stable back and stop before it arches.
Fallback: Bend the knees more
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Head RESTING on mat throughout, legs separated at different heights like scissors.'),
  ('named/birch/slam-v1.png','4201db360793f1e14ae7c9bdc729e20b59771239ec098ed47ef9d42a4e7b4cf2',2172,724,'medicine ball overhead slam','1354','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0712f4fb-0121-4db5-8463-247be8aff6a0

Category and type: throw; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Medizinball / Medicine Ball (quantity 1)

Primary and secondary body regions: primary: Core / Core, secondary: Gesäß / Glutes, secondary: Latissimus / Lats, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Werfen / Throw

German exercise reference
Name: Beidarmiger Bodenwurf mit rückprallarmem Ball
Summary: Rumpf und Arme beim Abwurf koordinieren
Purpose: Rumpf und Arme beim Abwurf koordinieren
Setup: Auf freier Wurffläche breit stehen und einen leichten für Bodenwürfe zugelassenen Medizinball ohne Rücksprung mit beiden Händen über den Kopf führen.
Starting position: Auf freier Wurffläche breit stehen und einen leichten für Bodenwürfe zugelassenen Medizinball ohne Rücksprung mit beiden Händen über den Kopf führen.
Ordered execution: 1. Auf freier Wurffläche breit stehen und einen leichten für Bodenwürfe zugelassenen Medizinball ohne Rücksprung mit beiden Händen über den Kopf führen.
2. Die Hüften leicht beugen und den Ball vor den Füßen kontrolliert auf die freie Fläche werfen.
3. Den Ball vollständig zur Ruhe kommen lassen und erst auf Signal mit gebeugten Knien aufnehmen.
Finish and reset: Den Ball vollständig zur Ruhe kommen lassen und erst auf Signal mit gebeugten Knien aufnehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße bleiben stehen; Nur einzeln mit geprüftem Ball ohne Rücksprung und freier Wurfzone üben
Quality criteria: Die Füße bleiben stehen. Nur einzeln mit geprüftem Ball ohne Rücksprung und freier Wurfzone üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße bleiben stehen. Aus Brusthöhe fallen lassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit geprüftem Ball ohne Rücksprung und freier Wurfzone üben.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit geprüftem Ball ohne Rücksprung und freier Wurfzone üben.
Fallback: Aus Brusthöhe fallen lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-hand overhead slam with a dead ball
Summary: Coordinate trunk and arms at release
Purpose: Coordinate trunk and arms at release
Setup: Stand wide in an empty throwing zone and raise a light non-bouncing medicine ball rated for slams overhead with both hands.
Starting position: Stand wide in an empty throwing zone and raise a light non-bouncing medicine ball rated for slams overhead with both hands.
Ordered execution: 1. Stand wide in an empty throwing zone and raise a light non-bouncing medicine ball rated for slams overhead with both hands.
2. Hinge slightly and send the ball down under control into clear ground ahead of the feet.
3. Wait until it stops and bend the knees to collect it only on the signal.
Finish and reset: Wait until it stops and bend the knees to collect it only on the signal.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep feet planted; Work alone in a clear zone with a checked non-bouncing ball
Quality criteria: Keep feet planted. Work alone in a clear zone with a checked non-bouncing ball.
Common mistakes and corrections: Control is lost. → Keep feet planted. Drop from chest height.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Work alone in a clear zone with a checked non-bouncing ball.
Prerequisites: Understand the stop signal. Work alone in a clear zone with a checked non-bouncing ball.
Fallback: Drop from chest height
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Single ball per frame, seen mid-flight in middle.'),
  ('named/birch/oneslam-v1.png','549b8d6ca222f2750ed306e75cd5f31ca31007ff66b4233b51392307e939c2fe',2149,732,'one arm slam (with medicine ball)','0640','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e5c5787e-2d39-44d5-8025-56ea1f2f4e4c

Category and type: throw; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Medizinball / Medicine Ball (quantity 1)

Primary and secondary body regions: primary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes, secondary: Latissimus / Lats, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders

Movement patterns: Hüftbeuge / Hinge, Werfen / Throw

German exercise reference
Name: Einarmiger Bodenwurf aus Schulterhöhe
Summary: Die Wurfrichtung mit einer Hand steuern
Purpose: Die Wurfrichtung mit einer Hand steuern
Setup: Auf freier Wurffläche einen kleinen leichten Medizinball ohne Rücksprung mit beiden Händen an die rechte Schulter führen.
Starting position: Auf freier Wurffläche einen kleinen leichten Medizinball ohne Rücksprung mit beiden Händen an die rechte Schulter führen.
Ordered execution: 1. Auf freier Wurffläche einen kleinen leichten Medizinball ohne Rücksprung mit beiden Händen an die rechte Schulter führen.
2. Den griffsicheren Ball mit der rechten Hand vor dem rechten Fuß kontrolliert nach unten werfen.
3. Nach Stillstand und auf Signal den Ball mit beiden Händen aufnehmen und die Seite wechseln.
Finish and reset: Nach Stillstand und auf Signal den Ball mit beiden Händen aufnehmen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberkörper nach vorn ausrichten; Nur mit sicherem Einhandgriff und freier Wurfzone ohne Rücksprung starten
Quality criteria: Den Oberkörper nach vorn ausrichten. Nur mit sicherem Einhandgriff und freier Wurfzone ohne Rücksprung starten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberkörper nach vorn ausrichten. Mit beiden Händen aus Brusthöhe ablegen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit sicherem Einhandgriff und freier Wurfzone ohne Rücksprung starten.
Prerequisites: Stoppsignal verstehen. Nur mit sicherem Einhandgriff und freier Wurfzone ohne Rücksprung starten.
Fallback: Mit beiden Händen aus Brusthöhe ablegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: One-hand downward throw from shoulder height
Summary: Guide the release with one hand
Purpose: Guide the release with one hand
Setup: In an empty throwing area bring a small light non-bouncing medicine ball to the right shoulder with both hands.
Starting position: In an empty throwing area bring a small light non-bouncing medicine ball to the right shoulder with both hands.
Ordered execution: 1. In an empty throwing area bring a small light non-bouncing medicine ball to the right shoulder with both hands.
2. Hold it securely in the right hand and throw it down under control ahead of the right foot.
3. After it stops and on the signal retrieve it with both hands and switch sides.
Finish and reset: After it stops and on the signal retrieve it with both hands and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Face forward; Require a secure one-hand grip, a clear zone and no rebound
Quality criteria: Face forward. Require a secure one-hand grip, a clear zone and no rebound.
Common mistakes and corrections: Control is lost. → Face forward. Lower it with both hands from chest height.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a secure one-hand grip, a clear zone and no rebound.
Prerequisites: Understand the stop signal. Require a secure one-hand grip, a clear zone and no rebound.
Fallback: Lower it with both hands from chest height
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Small ball thrown by one hand in centre.'),
  ('named/birch/seatchest-v1.png','0d4e4d7751a0f50b52ee3a86f99855fc836209955a18e8d3d6d9b8378c1dd9ed',2149,732,'resistance band seated chest press','3124','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5aaa8302-a8e1-4f19-998c-7e7bfbd5a4f0

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Brustdrücken im Sitz mit Band um den Rücken
Summary: Im aufrechten Sitz beide Arme nach vorn drücken
Purpose: Im aufrechten Sitz beide Arme nach vorn drücken
Setup: Auf einer festen Box die Füße aufstellen, ein geprüftes breites Band unter den Achseln um den oberen Rücken legen und die Enden auf Brusthöhe halten.
Starting position: Auf einer festen Box die Füße aufstellen, ein geprüftes breites Band unter den Achseln um den oberen Rücken legen und die Enden auf Brusthöhe halten.
Ordered execution: 1. Auf einer festen Box die Füße aufstellen, ein geprüftes breites Band unter den Achseln um den oberen Rücken legen und die Enden auf Brusthöhe halten.
2. Beide Hände gleichzeitig vor die Brust drücken und den Oberkörper aufrecht halten.
3. Die Hände langsam zur Brust zurückführen und das Band ganz entspannen.
Finish and reset: Die Hände langsam zur Brust zurückführen und das Band ganz entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern tief halten; Das Band bleibt unter den Achseln und fern vom Hals
Quality criteria: Die Schultern tief halten. Das Band bleibt unter den Achseln und fern vom Hals.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern tief halten. Ohne Band nach vorn drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Das Band bleibt unter den Achseln und fern vom Hals.
Prerequisites: Stoppsignal verstehen. Das Band bleibt unter den Achseln und fern vom Hals.
Fallback: Ohne Band nach vorn drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated chest press with band around the back
Summary: Press forward evenly while sitting tall
Purpose: Press forward evenly while sitting tall
Setup: Sit on a solid box with feet planted and a checked broad band around the upper back below the armpits, ends held at chest height.
Starting position: Sit on a solid box with feet planted and a checked broad band around the upper back below the armpits, ends held at chest height.
Ordered execution: 1. Sit on a solid box with feet planted and a checked broad band around the upper back below the armpits, ends held at chest height.
2. Press both hands forward at chest height with the trunk upright.
3. Bring hands back slowly to the chest and release band tension fully.
Finish and reset: Bring hands back slowly to the chest and release band tension fully.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders low; Keep the band below the armpits and away from the neck
Quality criteria: Keep shoulders low. Keep the band below the armpits and away from the neck.
Common mistakes and corrections: Control is lost. → Keep shoulders low. Press without a band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep the band below the armpits and away from the neck.
Prerequisites: Understand the stop signal. Keep the band below the armpits and away from the neck.
Fallback: Press without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Band passes behind back and emerges under arms, no external anchor.'),
  ('named/birch/seatshoulder-v1.png','f60383d6e3e3f8de26e3e76050ed8977e3913ed54d46bd29b055a78d53548149',2172,724,'resistance band seated shoulder press','3122','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7bfa6743-4407-4957-a121-2d30fe29d07a

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schulterdrücken im Sitz mit Band unter beiden Füßen
Summary: Die Arme bei ruhigem Rumpf nach oben führen
Purpose: Die Arme bei ruhigem Rumpf nach oben führen
Setup: Auf einer festen niedrigen Box sitzen, ein geprüftes langes Band unter beiden ganzen Sohlen sichern und die Enden auf Schulterhöhe halten.
Starting position: Auf einer festen niedrigen Box sitzen, ein geprüftes langes Band unter beiden ganzen Sohlen sichern und die Enden auf Schulterhöhe halten.
Ordered execution: 1. Auf einer festen niedrigen Box sitzen, ein geprüftes langes Band unter beiden ganzen Sohlen sichern und die Enden auf Schulterhöhe halten.
2. Die Hände langsam über die Schultern drücken, beide Füße bleiben flach auf dem Boden.
3. Die Hände kontrolliert zu den Schultern zurückführen und das Band vor dem Aufstehen entspannen.
Finish and reset: Die Hände kontrolliert zu den Schultern zurückführen und das Band vor dem Aufstehen entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen unten halten; Nur mit sicherem Band unter beiden Schuhen und freiem Raum über Kopf starten
Quality criteria: Die Rippen unten halten. Nur mit sicherem Band unter beiden Schuhen und freiem Raum über Kopf starten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen unten halten. Ohne Band üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit sicherem Band unter beiden Schuhen und freiem Raum über Kopf starten.
Prerequisites: Stoppsignal verstehen. Nur mit sicherem Band unter beiden Schuhen und freiem Raum über Kopf starten.
Fallback: Ohne Band üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated overhead press with band under both feet
Summary: Lift both arms with a steady trunk
Purpose: Lift both arms with a steady trunk
Setup: Sit on a solid low box, secure a checked long band beneath both full soles and hold its ends at shoulder level.
Starting position: Sit on a solid low box, secure a checked long band beneath both full soles and hold its ends at shoulder level.
Ordered execution: 1. Sit on a solid low box, secure a checked long band beneath both full soles and hold its ends at shoulder level.
2. Press hands slowly above shoulders with both feet flat on the ground.
3. Lower hands to shoulders under control and slacken the band before standing.
Finish and reset: Lower hands to shoulders under control and slacken the band before standing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs down; Require a secure band under both shoes and clear overhead space
Quality criteria: Keep ribs down. Require a secure band under both shoes and clear overhead space.
Common mistakes and corrections: Control is lost. → Keep ribs down. Practise without a band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a secure band under both shoes and clear overhead space.
Prerequisites: Understand the stop signal. Require a secure band under both shoes and clear overhead space.
Fallback: Practise without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Band passes UNDER both shoes, rising from feet to hands.'),
  ('named/birch/barwristup-v1.png','86789481e50a079b48e62166ad44da864f09f498cc0d66292239172ab5dd55d1',2172,724,'barbell reverse wrist curl - prone variation','YA2HKGz','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: eccf8c2d-90dc-4f60-80e5-5b9abe6164a9

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Handgelenke strecken mit leichter Übungsstange im Sitz
Summary: Die Unterarme bei der Streckung ruhig halten
Purpose: Die Unterarme bei der Streckung ruhig halten
Setup: Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und eine leichte Übungsstange mit beiden Händen mit den Handflächen nach unten halten, Handgelenke knapp vor den Knien.
Starting position: Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und eine leichte Übungsstange mit beiden Händen mit den Handflächen nach unten halten, Handgelenke knapp vor den Knien.
Ordered execution: 1. Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und eine leichte Übungsstange mit beiden Händen mit den Handflächen nach unten halten, Handgelenke knapp vor den Knien.
2. Beide Handrücken aus dem Handgelenk leicht anheben, die Unterarme bleiben liegen.
3. Langsam in die neutrale Handstellung zurückkehren und die Stange sicher ablegen.
Finish and reset: Langsam in die neutrale Handstellung zurückkehren und die Stange sicher ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Griff geschlossen lassen; Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben
Quality criteria: Den Griff geschlossen lassen. Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Griff geschlossen lassen. Ohne Gewicht bewegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben.
Prerequisites: Stoppsignal verstehen. Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben.
Fallback: Ohne Gewicht bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated wrist extension with a light practice bar
Summary: Keep forearms still during wrist extension
Purpose: Keep forearms still during wrist extension
Setup: Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing down holding a light practice bar with both hands.
Starting position: Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing down holding a light practice bar with both hands.
Ordered execution: 1. Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing down holding a light practice bar with both hands.
2. Lift both backs of the hands slightly at the wrists with forearms still supported.
3. Return slowly to neutral and put the bar down safely.
Finish and reset: Return slowly to neutral and put the bar down safely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep a closed grip; Require a comfortable unloaded rehearsal and no swing
Quality criteria: Keep a closed grip. Require a comfortable unloaded rehearsal and no swing.
Common mistakes and corrections: Control is lost. → Keep a closed grip. Practise without weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a comfortable unloaded rehearsal and no swing.
Prerequisites: Understand the stop signal. Require a comfortable unloaded rehearsal and no swing.
Fallback: Practise without weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Backs of hands up, palms down. Empty thin straight bar, no plates.'),
  ('named/birch/barwristin-v1.png','a99626c88ac8a3f568957de8faf151a5add15661da29bf5144982eb509e9720a',2172,724,'barbell wrist curl','0079','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1e823030-a17d-435a-94d6-e4a7dbd84573

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Handgelenke beugen mit leichter Übungsstange im Sitz
Summary: Die Unterarme bei der Beugung ruhig halten
Purpose: Die Unterarme bei der Beugung ruhig halten
Setup: Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und eine leichte Übungsstange mit beiden Händen mit den Handflächen nach oben halten, Handgelenke knapp vor den Knien.
Starting position: Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und eine leichte Übungsstange mit beiden Händen mit den Handflächen nach oben halten, Handgelenke knapp vor den Knien.
Ordered execution: 1. Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und eine leichte Übungsstange mit beiden Händen mit den Handflächen nach oben halten, Handgelenke knapp vor den Knien.
2. Beide Handflächen aus dem Handgelenk leicht anheben, die Unterarme bleiben liegen.
3. Langsam in die neutrale Handstellung zurückkehren und die Stange sicher ablegen.
Finish and reset: Langsam in die neutrale Handstellung zurückkehren und die Stange sicher ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Griff geschlossen lassen; Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben
Quality criteria: Den Griff geschlossen lassen. Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Griff geschlossen lassen. Ohne Gewicht bewegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben.
Prerequisites: Stoppsignal verstehen. Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben.
Fallback: Ohne Gewicht bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated wrist flexion with a light practice bar
Summary: Keep forearms still during wrist flexion
Purpose: Keep forearms still during wrist flexion
Setup: Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing up holding a light practice bar with both hands.
Starting position: Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing up holding a light practice bar with both hands.
Ordered execution: 1. Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing up holding a light practice bar with both hands.
2. Lift both palms slightly at the wrists with forearms still supported.
3. Return slowly to neutral and put the bar down safely.
Finish and reset: Return slowly to neutral and put the bar down safely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep a closed grip; Require a comfortable unloaded rehearsal and no swing
Quality criteria: Keep a closed grip. Require a comfortable unloaded rehearsal and no swing.
Common mistakes and corrections: Control is lost. → Keep a closed grip. Practise without weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a comfortable unloaded rehearsal and no swing.
Prerequisites: Understand the stop signal. Require a comfortable unloaded rehearsal and no swing.
Fallback: Practise without weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Palms up, facing ceiling. Empty thin straight bar, no plates.'),
  ('named/birch/wristup-v1.png','780b8af334f3d0e2a378ee49a250eaa3fd69b83aaadcf2f2d8a529c1478597ae',2172,724,'dumbbell reverse wrist curl','0385','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9f47712e-ad08-4c51-af0f-186c01c06bcd

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Handgelenke strecken mit zwei leichten Kurzhanteln im Sitz
Summary: Die Unterarme bei der Streckung ruhig halten
Purpose: Die Unterarme bei der Streckung ruhig halten
Setup: Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und in jeder Hand eine leichte Kurzhantel mit den Handflächen nach unten halten, Handgelenke knapp vor den Knien.
Starting position: Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und in jeder Hand eine leichte Kurzhantel mit den Handflächen nach unten halten, Handgelenke knapp vor den Knien.
Ordered execution: 1. Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und in jeder Hand eine leichte Kurzhantel mit den Handflächen nach unten halten, Handgelenke knapp vor den Knien.
2. Beide Handrücken aus dem Handgelenk leicht anheben, die Unterarme bleiben liegen.
3. Langsam in die neutrale Handstellung zurückkehren und die Hanteln sicher ablegen.
Finish and reset: Langsam in die neutrale Handstellung zurückkehren und die Hanteln sicher ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Griff geschlossen lassen; Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben
Quality criteria: Den Griff geschlossen lassen. Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Griff geschlossen lassen. Ohne Gewicht bewegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben.
Prerequisites: Stoppsignal verstehen. Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben.
Fallback: Ohne Gewicht bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated wrist extension with two light dumbbells
Summary: Keep forearms still during wrist extension
Purpose: Keep forearms still during wrist extension
Setup: Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing down holding two light dumbbells, one in each hand.
Starting position: Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing down holding two light dumbbells, one in each hand.
Ordered execution: 1. Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing down holding two light dumbbells, one in each hand.
2. Lift both backs of the hands slightly at the wrists with forearms still supported.
3. Return slowly to neutral and put the weights down safely.
Finish and reset: Return slowly to neutral and put the weights down safely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep a closed grip; Require a comfortable unloaded rehearsal and no swing
Quality criteria: Keep a closed grip. Require a comfortable unloaded rehearsal and no swing.
Common mistakes and corrections: Control is lost. → Keep a closed grip. Practise without weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a comfortable unloaded rehearsal and no swing.
Prerequisites: Understand the stop signal. Require a comfortable unloaded rehearsal and no swing.
Fallback: Practise without weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Palms down, backs of hands on top. Two small dumbbells.'),
  ('named/birch/wristin-v1.png','8ddac216ec49490cc8e1536f45c44402a465882b6e3ca15b9744b7346d97d745',2172,724,'dumbbell seated palms up wrist curl','0401','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d0058d97-5ae8-40d9-9dcf-e48d77e0835e

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kurzhantel / Dumbbell (quantity 2)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Handgelenke beugen mit zwei leichten Kurzhanteln im Sitz
Summary: Die Unterarme bei der Beugung ruhig halten
Purpose: Die Unterarme bei der Beugung ruhig halten
Setup: Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und in jeder Hand eine leichte Kurzhantel mit den Handflächen nach oben halten, Handgelenke knapp vor den Knien.
Starting position: Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und in jeder Hand eine leichte Kurzhantel mit den Handflächen nach oben halten, Handgelenke knapp vor den Knien.
Ordered execution: 1. Auf einer festen Box sitzen, beide Unterarme auf den Oberschenkeln ablegen und in jeder Hand eine leichte Kurzhantel mit den Handflächen nach oben halten, Handgelenke knapp vor den Knien.
2. Beide Handflächen aus dem Handgelenk leicht anheben, die Unterarme bleiben liegen.
3. Langsam in die neutrale Handstellung zurückkehren und die Hanteln sicher ablegen.
Finish and reset: Langsam in die neutrale Handstellung zurückkehren und die Hanteln sicher ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Griff geschlossen lassen; Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben
Quality criteria: Den Griff geschlossen lassen. Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben.
Common mistakes and corrections: Kontrolle geht verloren. → Den Griff geschlossen lassen. Ohne Gewicht bewegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben.
Prerequisites: Stoppsignal verstehen. Nur nach schmerzfreier Probe ohne Gewicht und ohne Schwung üben.
Fallback: Ohne Gewicht bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated wrist flexion with two light dumbbells
Summary: Keep forearms still during wrist flexion
Purpose: Keep forearms still during wrist flexion
Setup: Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing up holding two light dumbbells, one in each hand.
Starting position: Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing up holding two light dumbbells, one in each hand.
Ordered execution: 1. Sit on a stable box with both forearms resting on thighs, wrists just beyond knees and palms facing up holding two light dumbbells, one in each hand.
2. Lift both palms slightly at the wrists with forearms still supported.
3. Return slowly to neutral and put the weights down safely.
Finish and reset: Return slowly to neutral and put the weights down safely.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep a closed grip; Require a comfortable unloaded rehearsal and no swing
Quality criteria: Keep a closed grip. Require a comfortable unloaded rehearsal and no swing.
Common mistakes and corrections: Control is lost. → Keep a closed grip. Practise without weight.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a comfortable unloaded rehearsal and no swing.
Prerequisites: Understand the stop signal. Require a comfortable unloaded rehearsal and no swing.
Fallback: Practise without weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Palms up, two small dumbbells.'),
  ('named/birch/barhinge-v1.png','2781d98d2f077b7f75b204444bbad94d6cd9be4365917337868ee043ccbb4863',2172,724,'traditional barbell romanian deadlift','0085','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 28a68f5e-f74d-4886-aac4-7f262ac57dba

Category and type: strength; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Langhantel / Barbell (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Rumänisches Kreuzheben mit leichter Übungsstange
Summary: Die Stange beim Hüftknick körpernah führen
Purpose: Die Stange beim Hüftknick körpernah führen
Setup: Auf griffigem Boden mit weichen Knien stehen und die leichte Übungsstange im Obergriff vor den Oberschenkeln halten.
Starting position: Auf griffigem Boden mit weichen Knien stehen und die leichte Übungsstange im Obergriff vor den Oberschenkeln halten.
Ordered execution: 1. Auf griffigem Boden mit weichen Knien stehen und die leichte Übungsstange im Obergriff vor den Oberschenkeln halten.
2. Die Hüfte zurückführen und die Stange dicht an den Beinen bis knapp über die Knie senken.
3. Die Hüfte strecken und aufrecht mit der Stange an den Oberschenkeln abschließen.
Finish and reset: Die Hüfte strecken und aufrecht mit der Stange an den Oberschenkeln abschließen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rücken ruhig und lang lassen; Erst nach sicherem Hüftknick und mit geprüfter leichter Stange beginnen
Quality criteria: Den Rücken ruhig und lang lassen. Erst nach sicherem Hüftknick und mit geprüfter leichter Stange beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rücken ruhig und lang lassen. Ohne Stange üben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Hüftknick und mit geprüfter leichter Stange beginnen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Hüftknick und mit geprüfter leichter Stange beginnen.
Fallback: Ohne Stange üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Romanian deadlift with a light practice bar
Summary: Keep the bar close through a hip hinge
Purpose: Keep the bar close through a hip hinge
Setup: Stand on firm ground with knees soft and a light practice bar in an overhand grip in front of the thighs.
Starting position: Stand on firm ground with knees soft and a light practice bar in an overhand grip in front of the thighs.
Ordered execution: 1. Stand on firm ground with knees soft and a light practice bar in an overhand grip in front of the thighs.
2. Send hips back and lower the bar close to the legs to just above knee height.
3. Extend the hips to finish upright with the bar against the thighs.
Finish and reset: Extend the hips to finish upright with the bar against the thighs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the back steady and long; Require a steady unloaded hinge and a checked light bar
Quality criteria: Keep the back steady and long. Require a steady unloaded hinge and a checked light bar.
Common mistakes and corrections: Control is lost. → Keep the back steady and long. Rehearse empty-handed.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady unloaded hinge and a checked light bar.
Prerequisites: Understand the stop signal. Require a steady unloaded hinge and a checked light bar.
Fallback: Rehearse empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. One empty straight bar, no plates.'),
  ('named/birch/heelsdip-v1.png','aebfa80cdfedbc0dd5de12cb6e78c30bc54065ca38237263633352cd18bac1cf',2172,724,'bench dip (knees bent)','0129','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0a73552a-80e5-417d-a881-5ac72faef9ea

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Kurzer Boxdip mit Fersen am Boden
Summary: Den Stütz mit längerem Beinhebel kontrollieren
Purpose: Den Stütz mit längerem Beinhebel kontrollieren
Setup: An einer niedrigen fixierten Box die Hände neben die Hüften setzen, die Beine nach vorne strecken und das Gesäß dicht vor die Kante schieben.
Starting position: An einer niedrigen fixierten Box die Hände neben die Hüften setzen, die Beine nach vorne strecken und das Gesäß dicht vor die Kante schieben.
Ordered execution: 1. An einer niedrigen fixierten Box die Hände neben die Hüften setzen, die Beine nach vorne strecken und das Gesäß dicht vor die Kante schieben.
2. Mit beiden Fersen am Boden die Ellenbogen leicht beugen und das Becken nur wenige Zentimeter senken.
3. Mit beiden Händen hochdrücken und wieder auf der Box Platz nehmen.
Finish and reset: Mit beiden Händen hochdrücken und wieder auf der Box Platz nehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Das Becken nahe an der Kante halten; Erst nach sicherem Boxdip mit gebeugten Knien und ohne Schulterdruck beginnen
Quality criteria: Das Becken nahe an der Kante halten. Erst nach sicherem Boxdip mit gebeugten Knien und ohne Schulterdruck beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Das Becken nahe an der Kante halten. Die Knie beugen und die Füße aufstellen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Boxdip mit gebeugten Knien und ohne Schulterdruck beginnen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Boxdip mit gebeugten Knien und ohne Schulterdruck beginnen.
Fallback: Die Knie beugen und die Füße aufstellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow box dip with heels down
Summary: Control support with a longer leg lever
Purpose: Control support with a longer leg lever
Setup: Place hands beside hips on a low fixed box, extend legs forward and slide hips just ahead of the edge.
Starting position: Place hands beside hips on a low fixed box, extend legs forward and slide hips just ahead of the edge.
Ordered execution: 1. Place hands beside hips on a low fixed box, extend legs forward and slide hips just ahead of the edge.
2. Keep both heels down, bend elbows a little and lower the hips only a few centimetres.
3. Press through both hands and sit back on the box.
Finish and reset: Press through both hands and sit back on the box.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips close to the edge; Require a steady bent-knee box dip and comfortable shoulders
Quality criteria: Keep hips close to the edge. Require a steady bent-knee box dip and comfortable shoulders.
Common mistakes and corrections: Control is lost. → Keep hips close to the edge. Bend knees and plant feet.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady bent-knee box dip and comfortable shoulders.
Prerequisites: Understand the stop signal. Require a steady bent-knee box dip and comfortable shoulders.
Fallback: Bend knees and plant feet
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Both heels on ground, legs extended, one box behind hips.'),
  ('named/birch/boxdip-v1.png','92ca38ba29f804b8d83de18affe4ce7c79871040fff42873f43bdaf87fd9dc7b',2172,724,'triceps dip','0814','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 069ea0a2-d8e6-4b8d-8749-6567564e0249

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Kleiner Boxdip mit aufgestellten Füßen
Summary: Armstreckung mit Unterstützung der Beine üben
Purpose: Armstreckung mit Unterstützung der Beine üben
Setup: Auf einer niedrigen festen Box sitzen, die Hände neben den Hüften auflegen und beide Füße bei gebeugten Knien flach aufstellen.
Starting position: Auf einer niedrigen festen Box sitzen, die Hände neben den Hüften auflegen und beide Füße bei gebeugten Knien flach aufstellen.
Ordered execution: 1. Auf einer niedrigen festen Box sitzen, die Hände neben den Hüften auflegen und beide Füße bei gebeugten Knien flach aufstellen.
2. Das Gesäß knapp vor die Kante schieben und beide Ellenbogen nur leicht beugen.
3. Mit Händen und Füßen hochdrücken und das Gesäß wieder auf die Box setzen.
Finish and reset: Mit Händen und Füßen hochdrücken und das Gesäß wieder auf die Box setzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Schultern tief halten; Erst nach stabilem Sitzstütz und ohne Schulterbeschwerden starten
Quality criteria: Beide Schultern tief halten. Erst nach stabilem Sitzstütz und ohne Schulterbeschwerden starten.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Schultern tief halten. Im Sitz in die Box drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach stabilem Sitzstütz und ohne Schulterbeschwerden starten.
Prerequisites: Stoppsignal verstehen. Erst nach stabilem Sitzstütz und ohne Schulterbeschwerden starten.
Fallback: Im Sitz in die Box drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Foot-assisted shallow box dip
Summary: Practise elbow extension with leg support
Purpose: Practise elbow extension with leg support
Setup: Sit on a fixed low box with hands beside hips, knees bent and both feet flat.
Starting position: Sit on a fixed low box with hands beside hips, knees bent and both feet flat.
Ordered execution: 1. Sit on a fixed low box with hands beside hips, knees bent and both feet flat.
2. Move hips just ahead of the edge and bend both elbows only slightly.
3. Press through hands and feet to sit back on the box.
Finish and reset: Press through hands and feet to sit back on the box.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both shoulders down; Require steady seated support and comfortable shoulders
Quality criteria: Keep both shoulders down. Require steady seated support and comfortable shoulders.
Common mistakes and corrections: Control is lost. → Keep both shoulders down. Press down while seated.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require steady seated support and comfortable shoulders.
Prerequisites: Understand the stop signal. Require steady seated support and comfortable shoulders.
Fallback: Press down while seated
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Knees bent, feet flat, hands on edge of box behind hips.'),
  ('named/birch/dipstop-v1.png','dbab2568f91d199579c1be647e2f9a49e9c43d24cb9b3f629dd5cda1a9ba2f0d',2172,724,'weighted tricep dips','1755','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6044f6f6-abd3-4a38-a279-ed248d844255

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Boxstütz mit Pause vor der Kante ohne Zusatzlast
Summary: Den Stütz halten und ruhig aussteigen
Purpose: Den Stütz halten und ruhig aussteigen
Setup: Auf einer niedrigen festen Box ohne Zusatzlast sitzen, die Hände neben den Hüften und die Füße flach auf dem Boden.
Starting position: Auf einer niedrigen festen Box ohne Zusatzlast sitzen, die Hände neben den Hüften und die Füße flach auf dem Boden.
Ordered execution: 1. Auf einer niedrigen festen Box ohne Zusatzlast sitzen, die Hände neben den Hüften und die Füße flach auf dem Boden.
2. Das Becken knapp vor die Kante schieben und bei fast langen Armen und gebeugten Knien kurz halten.
3. Über beide Füße und Hände das Becken zurück auf die Box führen.
Finish and reset: Über beide Füße und Hände das Becken zurück auf die Box führen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen locker lassen; Nur nach sicherem Sitzstütz ohne Zusatzlast und ohne tiefes Absenken üben
Quality criteria: Die Ellenbogen locker lassen. Nur nach sicherem Sitzstütz ohne Zusatzlast und ohne tiefes Absenken üben.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen locker lassen. Das Gesäß auf der Box lassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Sitzstütz ohne Zusatzlast und ohne tiefes Absenken üben.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Sitzstütz ohne Zusatzlast und ohne tiefes Absenken üben.
Fallback: Das Gesäß auf der Box lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Unloaded box support hold just beyond the edge
Summary: Pause in support and return calmly
Purpose: Pause in support and return calmly
Setup: Sit on a fixed low box without extra load, hands beside hips and feet flat on the ground.
Starting position: Sit on a fixed low box without extra load, hands beside hips and feet flat on the ground.
Ordered execution: 1. Sit on a fixed low box without extra load, hands beside hips and feet flat on the ground.
2. Move hips just past the edge and pause with arms almost straight and knees bent.
3. Use both feet and palms to guide hips back onto the box.
Finish and reset: Use both feet and palms to guide hips back onto the box.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbows soft; Require stable seated support without extra load or a deep dip
Quality criteria: Keep elbows soft. Require stable seated support without extra load or a deep dip.
Common mistakes and corrections: Control is lost. → Keep elbows soft. Stay seated on the box.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require stable seated support without extra load or a deep dip.
Prerequisites: Understand the stop signal. Require stable seated support without extra load or a deep dip.
Fallback: Stay seated on the box
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Straight arms, bent knees, feet flat, no weights.'),
  ('named/birch/shiftpress-v1.png','7a77e47880c5a615b5e179fa58d4709c5fb6da9cea50a1303193469e7ae0a79d',2172,724,'one arm dip','0639','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7ab2f338-d616-43b5-a237-42e4df5a6be2

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Seitlicher Handdruck im Sitz mit beiden Händen
Summary: Die Belastung im Sitz zwischen den Armen verlagern
Purpose: Die Belastung im Sitz zwischen den Armen verlagern
Setup: Auf einer niedrigen festen Box mit beiden Füßen am Boden sitzen und beide Hände neben den Hüften auflegen.
Starting position: Auf einer niedrigen festen Box mit beiden Füßen am Boden sitzen und beide Hände neben den Hüften auflegen.
Ordered execution: 1. Auf einer niedrigen festen Box mit beiden Füßen am Boden sitzen und beide Hände neben den Hüften auflegen.
2. Die rechte Hand etwas kräftiger in die Box drücken, linke Hand und Gesäß bleiben auf der Box.
3. Den Druck ausgleichen und nach einer Pause links beginnen.
Finish and reset: Den Druck ausgleichen und nach einer Pause links beginnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern auf gleicher Höhe lassen; Beide Hände und das Gesäß bleiben in Kontakt mit der Box
Quality criteria: Die Schultern auf gleicher Höhe lassen. Beide Hände und das Gesäß bleiben in Kontakt mit der Box.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern auf gleicher Höhe lassen. Mit beiden Händen gleich drücken.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Hände und das Gesäß bleiben in Kontakt mit der Box.
Prerequisites: Stoppsignal verstehen. Beide Hände und das Gesäß bleiben in Kontakt mit der Box.
Fallback: Mit beiden Händen gleich drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated side weight shift with both hands supported
Summary: Shift pressure between the arms while seated
Purpose: Shift pressure between the arms while seated
Setup: Sit on a fixed low box with both feet down and both palms beside the hips.
Starting position: Sit on a fixed low box with both feet down and both palms beside the hips.
Ordered execution: 1. Sit on a fixed low box with both feet down and both palms beside the hips.
2. Press slightly harder through the right palm with the left hand and hips still on the box.
3. Even out pressure and pause before switching to the left.
Finish and reset: Even out pressure and pause before switching to the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders level; Keep both palms and hips in contact with the box
Quality criteria: Keep shoulders level. Keep both palms and hips in contact with the box.
Common mistakes and corrections: Control is lost. → Keep shoulders level. Press evenly with both hands.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both palms and hips in contact with the box.
Prerequisites: Understand the stop signal. Keep both palms and hips in contact with the box.
Fallback: Press evenly with both hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hips seated and both palms remain on box, no lifting.'),
  ('named/birch/chestdip-v2.png','bbc4557957d94685cb21e2a184e2e98437832804adeb4d4c9b29d47be6e0138f',2172,724,'chest dip','0251','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0814f803-bf7c-4c7a-a53f-de9a957c30fb

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Niedriger Barren / Low parallel bars (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Brustdip mit leichter Vorlage
Summary: Den Stütz mit leichter Vorlage kontrollieren
Purpose: Den Stütz mit leichter Vorlage kontrollieren
Setup: An geprüften niedrigen Holmen mit den Füßen knapp über dem Boden stützen, Oberkörper leicht vornehmen.
Starting position: An geprüften niedrigen Holmen mit den Füßen knapp über dem Boden stützen, Oberkörper leicht vornehmen.
Ordered execution: 1. An geprüften niedrigen Holmen mit den Füßen knapp über dem Boden stützen, Oberkörper leicht vornehmen.
2. Beide Ellenbogen ein wenig beugen und die Brust zwischen die Hände senken.
3. Gleichmäßig hochdrücken und die Füße absetzen.
Finish and reset: Gleichmäßig hochdrücken und die Füße absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Nacken lang lassen; Erst nach sicherem Stütz starten und vor jeder Schulterdehnung umkehren
Quality criteria: Den Nacken lang lassen. Erst nach sicherem Stütz starten und vor jeder Schulterdehnung umkehren.
Common mistakes and corrections: Kontrolle geht verloren. → Den Nacken lang lassen. Füße aufsetzen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Stütz starten und vor jeder Schulterdehnung umkehren.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Stütz starten und vor jeder Schulterdehnung umkehren.
Fallback: Füße aufsetzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Chest dip with slight forward lean
Summary: Control support with a slight forward lean
Purpose: Control support with a slight forward lean
Setup: Support yourself on inspected low parallel bars with feet just clear of the ground and lean forward slightly.
Starting position: Support yourself on inspected low parallel bars with feet just clear of the ground and lean forward slightly.
Ordered execution: 1. Support yourself on inspected low parallel bars with feet just clear of the ground and lean forward slightly.
2. Bend both elbows a little and lower the chest between the hands.
3. Press up evenly and put the feet down.
Finish and reset: Press up evenly and put the feet down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the neck long; Master the support hold first and reverse before any shoulder stretch
Quality criteria: Keep the neck long. Master the support hold first and reverse before any shoulder stretch.
Common mistakes and corrections: Control is lost. → Keep the neck long. Keep feet down.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master the support hold first and reverse before any shoulder stretch.
Prerequisites: Understand the stop signal. Master the support hold first and reverse before any shoulder stretch.
Fallback: Keep feet down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Pair of waist-level support rails, shoulders forward of hands. Three-quarter FRONT camera looking between the rails. Two SEPARATE parallel support rails pointing towards the viewer on left and right sides of the body with four separate vertical posts; no transverse crossbar across the front of the athlete. Small elbow bend only, shoulders always well above elbows.'),
  ('named/birch/footdip-v1.png','262910df8fdc94d662150a14a796bc2cca30abc0004b6bfa0d04e1b098a2a397',2172,724,'chest dip (on dip-pull-up cage)','1430','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4b75027a-b9bd-4f6f-bf32-7a2c75916663

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Niedriger Barren / Low parallel bars (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Brustdip am Barren mit Bodenhilfe
Summary: Die Arme mit den Beinen entlasten
Purpose: Die Arme mit den Beinen entlasten
Setup: Zwischen niedrigen festen Holmen stehen, Knie beugen und beide Füße flach aufstellen.
Starting position: Zwischen niedrigen festen Holmen stehen, Knie beugen und beide Füße flach aufstellen.
Ordered execution: 1. Zwischen niedrigen festen Holmen stehen, Knie beugen und beide Füße flach aufstellen.
2. Mit leichter Vorlage die Ellenbogen beugen und die Knie etwas weiter beugen.
3. Mit beiden Beinen mitdrücken und zum Start zurückkehren.
Finish and reset: Mit beiden Beinen mitdrücken und zum Start zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße gleichmäßig belasten; Beide Sohlen bleiben durchgehend am Boden
Quality criteria: Die Füße gleichmäßig belasten. Beide Sohlen bleiben durchgehend am Boden.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße gleichmäßig belasten. Nur im Stand auf die Holme drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Sohlen bleiben durchgehend am Boden.
Prerequisites: Stoppsignal verstehen. Beide Sohlen bleiben durchgehend am Boden.
Fallback: Nur im Stand auf die Holme drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Foot-assisted chest dip
Summary: Use the legs to reduce arm loading
Purpose: Use the legs to reduce arm loading
Setup: Stand between fixed low rails with knees bent and both feet flat.
Starting position: Stand between fixed low rails with knees bent and both feet flat.
Ordered execution: 1. Stand between fixed low rails with knees bent and both feet flat.
2. Lean forward slightly and bend elbows and knees a little more.
3. Push through both legs to return to the start.
Finish and reset: Push through both legs to return to the start.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Load both feet evenly; Keep both soles grounded throughout
Quality criteria: Load both feet evenly. Keep both soles grounded throughout.
Common mistakes and corrections: Control is lost. → Load both feet evenly. Just press on the rails while standing.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both soles grounded throughout.
Prerequisites: Understand the stop signal. Keep both soles grounded throughout.
Fallback: Just press on the rails while standing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Pair of low rails, shoes on ground throughout.'),
  ('named/birch/benddip-v2.png','d61be6a5f6c94821eb904684d710ee560108ad1687e7971340635959446d6815',2172,724,'impossible dips','05Cf2v8','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6ad27e83-112e-4f7d-85f3-417a34efe228

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Niedriger Barren / Low parallel bars (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Kurzer Barrendip mit angewinkelten Beinen
Summary: Im aufrechten Stütz die Knie ruhig halten
Purpose: Im aufrechten Stütz die Knie ruhig halten
Setup: An geprüften Holmen aufrecht stützen, Knie beugen und die Füße knapp hinter dem Körper halten.
Starting position: An geprüften Holmen aufrecht stützen, Knie beugen und die Füße knapp hinter dem Körper halten.
Ordered execution: 1. An geprüften Holmen aufrecht stützen, Knie beugen und die Füße knapp hinter dem Körper halten.
2. Die Ellenbogen leicht nach hinten beugen, ohne die Beine zu bewegen.
3. Zum hohen Stütz drücken und kontrolliert absteigen.
Finish and reset: Zum hohen Stütz drücken und kontrolliert absteigen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Knie unter den Hüften lassen; Nur bei stabilem Stütz ohne Pendeln beginnen
Quality criteria: Die Knie unter den Hüften lassen. Nur bei stabilem Stütz ohne Pendeln beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Knie unter den Hüften lassen. Die Fußspitzen aufsetzen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei stabilem Stütz ohne Pendeln beginnen.
Prerequisites: Stoppsignal verstehen. Nur bei stabilem Stütz ohne Pendeln beginnen.
Fallback: Die Fußspitzen aufsetzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short parallel bar dip with bent knees
Summary: Hold the knees steady in upright support
Purpose: Hold the knees steady in upright support
Setup: Support yourself upright on inspected rails with knees bent and feet just behind you.
Starting position: Support yourself upright on inspected rails with knees bent and feet just behind you.
Ordered execution: 1. Support yourself upright on inspected rails with knees bent and feet just behind you.
2. Bend the elbows slightly backwards without moving the legs.
3. Press up to tall support and step down with control.
Finish and reset: Press up to tall support and step down with control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knees under the hips; Start only with a steady support hold and no swinging
Quality criteria: Keep the knees under the hips. Start only with a steady support hold and no swinging.
Common mistakes and corrections: Control is lost. → Keep the knees under the hips. Rest the toes down.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Start only with a steady support hold and no swinging.
Prerequisites: Understand the stop signal. Start only with a steady support hold and no swinging.
Fallback: Rest the toes down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Bent knees and feet behind body, two fixed bars. View from directly in FRONT of athlete, looking down the middle aisle between two separate parallel rails either side of the athlete. Each hand on its own independent rail, no transverse bar in front of body. First two frames knees bent, both feet touch ground in last frame.'),
  ('named/birch/straightdip-v1.png','2b855a4eb3392386c28cb979e4413f87709200df4b25430dbb1e96132efbc800',2172,724,'reverse dip','0672','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 763b9bfa-e9f3-4b73-962c-36916e549503

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Niedriger Barren / Low parallel bars (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Barrendip mit langen Beinen und Pause
Summary: Den Körper im Stütz senkrecht führen
Purpose: Den Körper im Stütz senkrecht führen
Setup: An geprüften, sicher erreichbaren Holmen aufrecht stützen und die Beine lang knapp über dem Boden halten.
Starting position: An geprüften, sicher erreichbaren Holmen aufrecht stützen und die Beine lang knapp über dem Boden halten.
Ordered execution: 1. An geprüften, sicher erreichbaren Holmen aufrecht stützen und die Beine lang knapp über dem Boden halten.
2. Ellenbogen leicht beugen und kurz mit langen Beinen anhalten.
3. Ruhig nach oben drücken und beide Füße absetzen.
Finish and reset: Ruhig nach oben drücken und beide Füße absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Füße unter der Hüfte halten; Nur bei sicherem freien Stütz und ohne Schwung beginnen
Quality criteria: Die Füße unter der Hüfte halten. Nur bei sicherem freien Stütz und ohne Schwung beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Füße unter der Hüfte halten. Die Füße mittragen lassen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem freien Stütz und ohne Schwung beginnen.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem freien Stütz und ohne Schwung beginnen.
Fallback: Die Füße mittragen lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Straight-leg parallel bar dip with pause
Summary: Maintain vertical alignment during support
Purpose: Maintain vertical alignment during support
Setup: Support yourself upright on checked rails within easy reach with legs straight and feet just off the ground.
Starting position: Support yourself upright on checked rails within easy reach with legs straight and feet just off the ground.
Ordered execution: 1. Support yourself upright on checked rails within easy reach with legs straight and feet just off the ground.
2. Bend elbows a little and pause with legs long.
3. Press up smoothly and set both feet down.
Finish and reset: Press up smoothly and set both feet down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep feet under the hips; Start only with a stable unsupported hold and no swing
Quality criteria: Keep feet under the hips. Start only with a stable unsupported hold and no swing.
Common mistakes and corrections: Control is lost. → Keep feet under the hips. Let the feet take weight.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Start only with a stable unsupported hold and no swing.
Prerequisites: Understand the stop signal. Start only with a stable unsupported hold and no swing.
Fallback: Let the feet take weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Legs straight below body just clear of floor.'),
  ('named/birch/ringdip-v1.png','bd28485de22812e74e862129d63b73f3ee2a4b197ef1277be2c5692d6f8dd9dd',1920,819,'ring dips','0677','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b1cd7bba-8d03-40ad-8526-f86d71142fa9

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Ringdip mit Bodenkontakt
Summary: Die Ringe im gestützten Beugen ruhig führen
Purpose: Die Ringe im gestützten Beugen ruhig führen
Setup: Geprüfte niedrige Ringe neben den Hüften halten, Knie leicht beugen und Füße aufstellen.
Starting position: Geprüfte niedrige Ringe neben den Hüften halten, Knie leicht beugen und Füße aufstellen.
Ordered execution: 1. Geprüfte niedrige Ringe neben den Hüften halten, Knie leicht beugen und Füße aufstellen.
2. Ellenbogen und Knie wenig beugen, die Ringe eng an den Seiten halten.
3. Mit den Füßen mitdrücken und zum Start zurückkehren.
Finish and reset: Mit den Füßen mitdrücken und zum Start zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Gurte senkrecht halten; Erst am festen Barren üben und beide Füße am Boden lassen
Quality criteria: Die Gurte senkrecht halten. Erst am festen Barren üben und beide Füße am Boden lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Gurte senkrecht halten. An festen Holmen bleiben.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst am festen Barren üben und beide Füße am Boden lassen.
Prerequisites: Stoppsignal verstehen. Erst am festen Barren üben und beide Füße am Boden lassen.
Fallback: An festen Holmen bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Grounded ring dip
Summary: Keep the rings steady during assisted bending
Purpose: Keep the rings steady during assisted bending
Setup: Hold inspected low rings beside the hips with knees soft and feet planted.
Starting position: Hold inspected low rings beside the hips with knees soft and feet planted.
Ordered execution: 1. Hold inspected low rings beside the hips with knees soft and feet planted.
2. Bend elbows and knees a little, keeping rings close to the sides.
3. Push through the feet to return to the start.
Finish and reset: Push through the feet to return to the start.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep straps vertical; Practise on fixed rails first and keep both feet grounded
Quality criteria: Keep straps vertical. Practise on fixed rails first and keep both feet grounded.
Common mistakes and corrections: Control is lost. → Keep straps vertical. Stay on fixed rails.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Practise on fixed rails first and keep both feet grounded.
Prerequisites: Understand the stop signal. Practise on fixed rails first and keep both feet grounded.
Fallback: Stay on fixed rails
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two rings on vertical straps beside hips. Both feet grounded.'),
  ('named/birch/slowdip-v1.png','1d617d9cc1ff288e5ee1d57e18e45a2b4aeb21941d45fc63064298e1ddcd2afb',2172,724,'weighted triceps dip on high parallel bars','1767','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: abbcc5b1-ae2a-40e2-8642-bda2e0be652a

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Niedriger Barren / Low parallel bars (quantity 1)

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Langsames Absenken am Barren mit Aufstehhilfe
Summary: Den Rückweg mit den Beinen unterstützen
Purpose: Den Rückweg mit den Beinen unterstützen
Setup: An geprüften niedrigen Holmen aufrecht stützen, Füße knapp über dem Boden.
Starting position: An geprüften niedrigen Holmen aufrecht stützen, Füße knapp über dem Boden.
Ordered execution: 1. An geprüften niedrigen Holmen aufrecht stützen, Füße knapp über dem Boden.
2. Über drei Zählzeiten mit kleiner Ellenbogenbeugung absenken, bis die Füße aufsetzen.
3. Mit Beinkraft zurück in den Stand drücken.
Finish and reset: Mit Beinkraft zurück in den Stand drücken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern ruhig halten; Nur nach sicherem Stütz ohne Zusatzlast beginnen
Quality criteria: Die Schultern ruhig halten. Nur nach sicherem Stütz ohne Zusatzlast beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern ruhig halten. Beide Füße durchgehend belasten.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Stütz ohne Zusatzlast beginnen.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Stütz ohne Zusatzlast beginnen.
Fallback: Beide Füße durchgehend belasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Three-count dip descent with leg-assisted return
Summary: Use the legs to assist the return
Purpose: Use the legs to assist the return
Setup: Hold an upright support on inspected low rails with feet just off the ground.
Starting position: Hold an upright support on inspected low rails with feet just off the ground.
Ordered execution: 1. Hold an upright support on inspected low rails with feet just off the ground.
2. Lower for three counts with a small elbow bend until the feet touch down.
3. Push through the legs to stand up.
Finish and reset: Push through the legs to stand up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders steady; Start only after mastering support without added load
Quality criteria: Keep shoulders steady. Start only after mastering support without added load.
Common mistakes and corrections: Control is lost. → Keep shoulders steady. Keep both feet loaded throughout.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Start only after mastering support without added load.
Prerequisites: Understand the stop signal. Start only after mastering support without added load.
Fallback: Keep both feet loaded throughout
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two fixed rails, no weights, feet meet ground at second frame.'),
  ('named/birch/widedip-v1.png','b42fc5ad75e40608e62737e63cd5e496d3742429222b2ad4d99b5a07ea1d7484',2172,724,'wide-grip chest dip on high parallel bars - low variation','2363','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3c9d9d37-1e03-411b-8633-23326366a804

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Niedriger Barren / Low parallel bars (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Gestützter Brustdip an etwas breiteren Holmen
Summary: Den Druck auf beide Hände verteilen
Purpose: Den Druck auf beide Hände verteilen
Setup: Zwischen festen, etwas mehr als schulterbreiten Holmen mit beiden Füßen am Boden stehen und leicht vorlehnen.
Starting position: Zwischen festen, etwas mehr als schulterbreiten Holmen mit beiden Füßen am Boden stehen und leicht vorlehnen.
Ordered execution: 1. Zwischen festen, etwas mehr als schulterbreiten Holmen mit beiden Füßen am Boden stehen und leicht vorlehnen.
2. Knie und Ellenbogen wenig beugen, Hände unter den Ellenbogen halten.
3. Mit beiden Füßen in den Stand drücken.
Finish and reset: Mit beiden Füßen in den Stand drücken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Unterarme senkrecht lassen; Bei zu breiten Holmen aussetzen und immer Bodenkontakt halten
Quality criteria: Die Unterarme senkrecht lassen. Bei zu breiten Holmen aussetzen und immer Bodenkontakt halten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Unterarme senkrecht lassen. Schulterbreite Holme wählen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Bei zu breiten Holmen aussetzen und immer Bodenkontakt halten.
Prerequisites: Stoppsignal verstehen. Bei zu breiten Holmen aussetzen und immer Bodenkontakt halten.
Fallback: Schulterbreite Holme wählen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Assisted chest dip on slightly wider rails
Summary: Share pressure between both hands
Purpose: Share pressure between both hands
Setup: Stand with both feet grounded between fixed rails just wider than shoulder width and lean forward slightly.
Starting position: Stand with both feet grounded between fixed rails just wider than shoulder width and lean forward slightly.
Ordered execution: 1. Stand with both feet grounded between fixed rails just wider than shoulder width and lean forward slightly.
2. Bend knees and elbows a little with hands under the elbows.
3. Press through both feet to stand.
Finish and reset: Press through both feet to stand.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep forearms vertical; Skip overly wide rails and maintain foot contact throughout
Quality criteria: Keep forearms vertical. Skip overly wide rails and maintain foot contact throughout.
Common mistakes and corrections: Control is lost. → Keep forearms vertical. Choose shoulder-width rails.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Skip overly wide rails and maintain foot contact throughout.
Prerequisites: Understand the stop signal. Skip overly wide rails and maintain foot contact throughout.
Fallback: Choose shoulder-width rails
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Two low parallel bars just wider than shoulders. Both feet grounded.'),
  ('named/birch/kipprep-v2.png','e8469570c538724c012859cba179c1df227e6d83170df3188ea680c2d6558bc7',2172,724,'kipping muscle up with triple','znf7t8E','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7d4b770d-ab87-4e75-9df2-735a97c036d0

Category and type: grip-rig; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Hängen / Hang, Ziehen / Pull, Schwingen / Swing

German exercise reference
Name: Kleiner Schwung im aktiven Hang
Summary: Einen kleinen Pendelweg selbst abbremsen
Purpose: Einen kleinen Pendelweg selbst abbremsen
Setup: Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und die Füße im aktiven Hang knapp anheben.
Starting position: Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und die Füße im aktiven Hang knapp anheben.
Ordered execution: 1. Eine geprüfte erreichbare Stange über einer Matte im Obergriff fassen und die Füße im aktiven Hang knapp anheben.
2. Den Bauch anspannen und beide Füße nur leicht nach vorn führen.
3. In die Senkrechte zurückkehren, stoppen und auf der Matte absetzen.
Finish and reset: In die Senkrechte zurückkehren, stoppen und auf der Matte absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Hände fest geschlossen halten; Erst nach sicherem Hang beginnen und weder umgreifen noch umsetzen
Quality criteria: Beide Hände fest geschlossen halten. Erst nach sicherem Hang beginnen und weder umgreifen noch umsetzen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Hände fest geschlossen halten. Mit Bodenkontakt greifen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Hang beginnen und weder umgreifen noch umsetzen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Hang beginnen und weder umgreifen noch umsetzen.
Fallback: Mit Bodenkontakt greifen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small active hang swing
Summary: Brake a small swing under control
Purpose: Brake a small swing under control
Setup: Take an overhand grip on a checked reachable bar over a mat and lift the feet slightly into active hang.
Starting position: Take an overhand grip on a checked reachable bar over a mat and lift the feet slightly into active hang.
Ordered execution: 1. Take an overhand grip on a checked reachable bar over a mat and lift the feet slightly into active hang.
2. Brace and bring both feet just slightly forward.
3. Return to vertical, stop and set feet down on the mat.
Finish and reset: Return to vertical, stop and set feet down on the mat.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both hands closed around the bar; Master the hang first and avoid any grip change or turnover
Quality criteria: Keep both hands closed around the bar. Master the hang first and avoid any grip change or turnover.
Common mistakes and corrections: Control is lost. → Keep both hands closed around the bar. Grip with feet down.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master the hang first and avoid any grip change or turnover.
Prerequisites: Understand the stop signal. Master the hang first and avoid any grip change or turnover.
Fallback: Grip with feet down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Hands on bar above head. Feet only a few cm above mat. No turnover. Strict profile view from the side with athlete facing right. Both shoes pointing to viewer''s right. Torso remains upright, legs lift slightly forward towards toes in frame two, never sideways. No frontal view.'),
  ('named/birch/lowturn-v1.png','17e12c8e5300985b097b64b6686b6f1ada1cdc2f704699a66f820a9a6bf79a9e',2172,724,'muscle up','0631','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 273e8559-9549-4d4a-9844-b0f7ac99a085

Category and type: grip-rig; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Brust / Chest, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull, Drücken / Push

German exercise reference
Name: Stützwechsel an der niedrigen Stange mit Bodenhilfe
Summary: Den Übergang vom Zug zum Stütz mit Beinhilfe üben
Purpose: Den Übergang vom Zug zum Stütz mit Beinhilfe üben
Setup: Auf einer Matte vor einer geprüften brusthohen Stange beide Füße aufstellen, im Obergriff fassen und die Knie beugen.
Starting position: Auf einer Matte vor einer geprüften brusthohen Stange beide Füße aufstellen, im Obergriff fassen und die Knie beugen.
Ordered execution: 1. Auf einer Matte vor einer geprüften brusthohen Stange beide Füße aufstellen, im Obergriff fassen und die Knie beugen.
2. Die Brust nah zur Stange ziehen und mit den Beinen hochdrücken, bis beide Schultern leicht über der Stange stehen.
3. Mit gebeugten Knien kontrolliert in die Ausgangslage zurückkehren.
Finish and reset: Mit gebeugten Knien kontrolliert in die Ausgangslage zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Ellenbogen gleichzeitig führen; Nur nach sicherem Zug und Stütz üben und beide Sohlen auf der Matte halten
Quality criteria: Beide Ellenbogen gleichzeitig führen. Nur nach sicherem Zug und Stütz üben und beide Sohlen auf der Matte halten.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Ellenbogen gleichzeitig führen. Nur zur Stange ziehen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur nach sicherem Zug und Stütz üben und beide Sohlen auf der Matte halten.
Prerequisites: Stoppsignal verstehen. Nur nach sicherem Zug und Stütz üben und beide Sohlen auf der Matte halten.
Fallback: Nur zur Stange ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Foot-assisted low bar transition
Summary: Practise the pull to support transition using the legs
Purpose: Practise the pull to support transition using the legs
Setup: Plant both feet on a mat in front of an inspected chest-high bar, grip overhand and bend the knees.
Starting position: Plant both feet on a mat in front of an inspected chest-high bar, grip overhand and bend the knees.
Ordered execution: 1. Plant both feet on a mat in front of an inspected chest-high bar, grip overhand and bend the knees.
2. Pull the chest close and push through the legs until both shoulders are just over the bar.
3. Bend knees to return to the start with control.
Finish and reset: Bend knees to return to the start with control.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Move both elbows together; Master pulling and support first and keep both soles on the mat
Quality criteria: Move both elbows together. Master pulling and support first and keep both soles on the mat.
Common mistakes and corrections: Control is lost. → Move both elbows together. Only pull towards the bar.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master pulling and support first and keep both soles on the mat.
Prerequisites: Understand the stop signal. Master pulling and support first and keep both soles on the mat.
Fallback: Only pull towards the bar
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Low horizontal bar in front of chest, both feet on mat at ALL times.'),
  ('named/birch/underpull-v1.png','13793ba83df7ab85f786df9058ea5a6b49b10be35db1975ee9aa4846852ca004',2172,724,'weighted close grip chin-up on dip cage','2987','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4d178291-fc78-4df1-9920-fc07623f0fc2

Category and type: grip-rig; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Enger Klimmzug im Untergriff ohne Zusatzlast
Summary: Den Zug mit engem Untergriff kontrollieren
Purpose: Den Zug mit engem Untergriff kontrollieren
Setup: Eine geprüfte erreichbare Stange über einer Matte knapp innerhalb der Schulterbreite im Untergriff fassen und aktiv hängen.
Starting position: Eine geprüfte erreichbare Stange über einer Matte knapp innerhalb der Schulterbreite im Untergriff fassen und aktiv hängen.
Ordered execution: 1. Eine geprüfte erreichbare Stange über einer Matte knapp innerhalb der Schulterbreite im Untergriff fassen und aktiv hängen.
2. Die Ellenbogen nach unten ziehen und das Kinn ohne Vorstrecken bis zur Stange führen.
3. Langsam absenken und die Füße auf der Matte abstellen.
Finish and reset: Langsam absenken und die Füße auf der Matte abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Rumpf ruhig halten; Nur mit sicherem Klimmzug ohne Schwung oder Zusatzlast beginnen
Quality criteria: Den Rumpf ruhig halten. Nur mit sicherem Klimmzug ohne Schwung oder Zusatzlast beginnen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Rumpf ruhig halten. Mit Bodenkontakt ziehen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit sicherem Klimmzug ohne Schwung oder Zusatzlast beginnen.
Prerequisites: Stoppsignal verstehen. Nur mit sicherem Klimmzug ohne Schwung oder Zusatzlast beginnen.
Fallback: Mit Bodenkontakt ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close underhand chin-up without added load
Summary: Control a close underhand pull
Purpose: Control a close underhand pull
Setup: Take an underhand grip just inside shoulder width on an inspected reachable bar over a mat and hang actively.
Starting position: Take an underhand grip just inside shoulder width on an inspected reachable bar over a mat and hang actively.
Ordered execution: 1. Take an underhand grip just inside shoulder width on an inspected reachable bar over a mat and hang actively.
2. Draw elbows down and bring the chin to the bar without craning forward.
3. Lower slowly and place the feet on the mat.
Finish and reset: Lower slowly and place the feet on the mat.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the trunk still; Master a strict chin-up first and avoid swinging or added load
Quality criteria: Keep the trunk still. Master a strict chin-up first and avoid swinging or added load.
Common mistakes and corrections: Control is lost. → Keep the trunk still. Pull with feet grounded.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master a strict chin-up first and avoid swinging or added load.
Prerequisites: Understand the stop signal. Master a strict chin-up first and avoid swinging or added load.
Fallback: Pull with feet grounded
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Palms face athlete, no added weights.'),
  ('named/birch/highpull-v1.png','2439c4a9d519bc3f96cd54394827a0aebd13b479b9ed8600ab730d0f6d658fc2',2172,724,'weighted muscle up','3286','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f60651f5-dae1-4a2f-ad53-a5a1855834eb

Category and type: grip-rig; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Hoher Klimmzug im Obergriff ohne Umsetzen
Summary: Die Brust mit einem ruhigen Zug anheben
Purpose: Die Brust mit einem ruhigen Zug anheben
Setup: Über einer Matte eine geprüfte erreichbare Stange im schulterbreiten Obergriff fassen und aktiv hängen.
Starting position: Über einer Matte eine geprüfte erreichbare Stange im schulterbreiten Obergriff fassen und aktiv hängen.
Ordered execution: 1. Über einer Matte eine geprüfte erreichbare Stange im schulterbreiten Obergriff fassen und aktiv hängen.
2. Die obere Brust ohne Schwung in Richtung Stange ziehen und unter der Stange bleiben.
3. Langsam absenken und die Füße auf der Matte abstellen.
Finish and reset: Langsam absenken und die Füße auf der Matte abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Ellenbogen zu den Rippen ziehen; Erst nach sicheren Klimmzügen beginnen und weder umgreifen noch umsetzen
Quality criteria: Die Ellenbogen zu den Rippen ziehen. Erst nach sicheren Klimmzügen beginnen und weder umgreifen noch umsetzen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Ellenbogen zu den Rippen ziehen. Nur bis auf Augenhöhe ziehen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicheren Klimmzügen beginnen und weder umgreifen noch umsetzen.
Prerequisites: Stoppsignal verstehen. Erst nach sicheren Klimmzügen beginnen und weder umgreifen noch umsetzen.
Fallback: Nur bis auf Augenhöhe ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Strict high pull-up without turnover
Summary: Lift the chest with a smooth pull
Purpose: Lift the chest with a smooth pull
Setup: Take a shoulder-width overhand grip on an inspected reachable bar over a mat and hang actively.
Starting position: Take a shoulder-width overhand grip on an inspected reachable bar over a mat and hang actively.
Ordered execution: 1. Take a shoulder-width overhand grip on an inspected reachable bar over a mat and hang actively.
2. Pull the upper chest towards the bar without swinging and stay below it.
3. Lower slowly and set the feet on the mat.
Finish and reset: Lower slowly and set the feet on the mat.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Draw elbows towards the ribs; Master strict pull-ups first and avoid a grip change or turnover
Quality criteria: Draw elbows towards the ribs. Master strict pull-ups first and avoid a grip change or turnover.
Common mistakes and corrections: Control is lost. → Draw elbows towards the ribs. Pull only to eye level.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master strict pull-ups first and avoid a grip change or turnover.
Prerequisites: Understand the stop signal. Master strict pull-ups first and avoid a grip change or turnover.
Fallback: Pull only to eye level
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Palms face away, shoulders stay below bar, no turnover or added load.'),
  ('named/birch/topdown-v1.png','794086cb6191db49d586c476b09a0f11e6b64a3e325e107e740a2b5fa122d1c1',2172,724,'weighted muscle up (on bar)','3312','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6ab15467-33ca-4c0f-9337-991ca8e38c40

Category and type: grip-rig; skill

Difficulty and safety context: advanced; risk high; minimum age 18; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Brust / Chest, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull, Drücken / Push

German exercise reference
Name: Vom Stütz zum Zug mit Bodenhilfe
Summary: Den Rückweg aus dem Stütz an der niedrigen Stange üben
Purpose: Den Rückweg aus dem Stütz an der niedrigen Stange üben
Setup: Auf einer Matte an einer geprüften niedrigen Stange stehen und im Obergriff mit beiden Händen leicht von oben aufstützen.
Starting position: Auf einer Matte an einer geprüften niedrigen Stange stehen und im Obergriff mit beiden Händen leicht von oben aufstützen.
Ordered execution: 1. Auf einer Matte an einer geprüften niedrigen Stange stehen und im Obergriff mit beiden Händen leicht von oben aufstützen.
2. Die Knie beugen und beide Schultern langsam hinter die Stange führen, bis die Brust auf Stangenhöhe ist.
3. Mit den Beinen zum Stand drücken und die Hände lösen.
Finish and reset: Mit den Beinen zum Stand drücken und die Hände lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Brust dicht an der Stange führen; Erst nach sicherem Stütz üben und beide Füße durchgehend auf der Matte lassen
Quality criteria: Die Brust dicht an der Stange führen. Erst nach sicherem Stütz üben und beide Füße durchgehend auf der Matte lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Brust dicht an der Stange führen. Nur leicht die Knie beugen.
Safety notes: Nur für Erwachsene. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Erst nach sicherem Stütz üben und beide Füße durchgehend auf der Matte lassen.
Prerequisites: Stoppsignal verstehen. Erst nach sicherem Stütz üben und beide Füße durchgehend auf der Matte lassen.
Fallback: Nur leicht die Knie beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Grounded support to pull transition
Summary: Practise the descent from support on a low bar
Purpose: Practise the descent from support on a low bar
Setup: Stand on a mat at a checked low bar and lean lightly onto both hands from above with an overhand grip.
Starting position: Stand on a mat at a checked low bar and lean lightly onto both hands from above with an overhand grip.
Ordered execution: 1. Stand on a mat at a checked low bar and lean lightly onto both hands from above with an overhand grip.
2. Bend the knees and slowly bring both shoulders behind the bar until the chest is level with it.
3. Press through the legs to stand and release the hands.
Finish and reset: Press through the legs to stand and release the hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest close to the bar; Master support first and keep both feet on the mat throughout
Quality criteria: Keep the chest close to the bar. Master support first and keep both feet on the mat throughout.
Common mistakes and corrections: Control is lost. → Keep the chest close to the bar. Use a small knee bend.
Safety notes: Adults only. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Master support first and keep both feet on the mat throughout.
Prerequisites: Understand the stop signal. Master support first and keep both feet on the mat throughout.
Fallback: Use a small knee bend
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide composition, three equally sized full-body views in one row. Low horizontal bar. BOTH feet planted throughout.')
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
CREATE INDEX IF NOT EXISTS exercise_media_assets_primary_idx ON exercise_media_assets(exercise_id, is_primary);
INSERT INTO schema_migrations(version,name) VALUES (116,'illustrated_imports');
