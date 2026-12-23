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
  ('run (equipment)','fa65d2c2207ba9548f33a6ac59fc41f8f0c97e89b9144499e6de8bbb9bf9cedc','run','22ef3845c027373537df35aaeda8accfba4f5f9cc6792dc0275d51667cdbf7f2'),
  ('all fours squad stretch','eaf3117b1e60fa690a030e807b281eb383708f2da72f2d07ac904b929f139253','all fours squad stretch - elevated variation','af69c6bd9b7a9b629ad299e33ed2276bcf30ffb426193e3cef0bf48223709ba5'),
  ('iron cross stretch','d1e7871e2bd91a487adfd61fa0745362f493da13b4897b51076093923516b3c2','iron cross stretch - deep variation','215af64a6516641dbc3af516bc59e6db4fc324f78e27f5063a6dbe765f1cae8f'),
  ('lying leg-hip raise','87b8d81d1dab6873c58f7b45bcdb1387366896b99bc09f54a854b9495d2bc06c','lying leg-hip raise - contracted variation','cd727434dbe417f1881ac0fed172e652f2d1bd2f6dc5ec3a2873b7175fedfe4a'),
  ('one leg squat','a3fe761ebb1f52ccf356012bcb952610e331a64b0c8013be51b650c65f8fa3bf','one leg squat - expanded variation','231d6a9525da186ab2f69aed0d0be5c401ba2398f664a34d85fce6a25e32b421'),
  ('hanging leg raise','06f3474c29fb99e48da756b3c7726edfd1d5dc812a736032eb2321ab437285f6','hanging straight leg raise with elevated','1e82c086e5a104afbc88d11d9656128192606fc0735257c95ed40ecd9d51080d')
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
DELETE FROM raw_imports WHERE id IN (SELECT loser FROM consolidation);
DROP TABLE consolidation;
DROP TABLE matching_imports;

-- Proposed club thresholds, never a content release. Bind by original source,
-- canonical name and both original translations. Skip edited and archived rows.
CREATE TEMP TABLE import_proposals AS
SELECT e.id,p.*,IF(p.risk='medium','direct','increased') AS supervision,
  IF(p.risk='medium','intermediate','beginner') AS difficulty,
  IF(p.laterality='locomotion' OR p.risk='medium','large','medium') AS space_requirement,
  IF(p.material='',30,60) AS setup_seconds
FROM (VALUES
  ('seatcalf','1390','seated calf stretch (male)','f92fc904bd3e6705cd49066f2cea8a7b313090a33fcc83fab6b64a62cef96956',6,'cooldown','mobility','cooldown','mobility,recovery','stretch','calves,ankles-feet','alternating','sagittal',1,'box','low','low'),
  ('seatback','0690','seated lower back stretch','b037b1face863f623659607c0db883b9f56b6e13d9e74bca2b48e389387fa81e',6,'cooldown','mobility','cooldown','mobility,recovery','mobility','lower-back,upper-back,hips','bilateral','sagittal',1,'box','low','low'),
  ('seatturn','2567','seated piriformis stretch','5f40a65ecf94093ea45713a9c6a17f7cc74c8f66832a93f93b97037e22cb2cff',9,'cooldown','mobility','cooldown','mobility,recovery','stretch,rotate','glutes,hips,obliques','alternating','transverse',4,'','low','low'),
  ('wallsoleus','1398','standing calves calf stretch','91dbc7f93900d870277d16f3287cf0fc74bdd2838b1fd4275643ee9bdf10ef1e',6,'cooldown','mobility','cooldown','mobility,recovery','stretch','calves,ankles-feet','alternating','sagittal',1,'wall','low','low'),
  ('wallsitbend','0691','seated side crunch (wall)','2832394157fb64206da4f83dbef557ee908bdd70fc5e37e855e8f2f57244d389',9,'main','strength','core','strength_endurance,coordination','brace','obliques,core','alternating','frontal',1,'wall','low','low'),
  ('frogrock','2571','rocking frog stretch','c7cf160094f1ea0e42569b42f7c91ce39cb2e4fd94469359667cf13faca44e72',6,'warmup','mobility','mobility','mobility,coordination','mobility,hinge','adductors,hips,glutes','bilateral','sagittal',1,'mat','low','low'),
  ('flutter','3433','swimmer kicks v. 2 (male)','48fc99463c9ffd7431b3c01c1c1f61de0dbffaad264dbd44f3bb3116a3b4964e',8,'main','strength','core','strength_endurance,coordination','brace','glutes,hamstrings,lower-back,core','alternating','sagittal',1,'mat','low','low'),
  ('shadow','2271','left hook. boxing','6d57a3a71efe688b813671e84291d3305fa1573e768dc53eb0c384d2ab55e6f7',9,'warmup','skill','balance-agility','coordination,balance','rotate,balance','obliques,shoulders,hips,core','unilateral','transverse',2,'','low','low'),
  ('curtsy','3769','curtsey squat','f6bf854522ccf452844a0ccc41dd62f6571f79319d1f439138ae0e87c166f80b',12,'main','skill','balance-agility','balance,coordination','lunge,balance','glutes,quadriceps,core','alternating','multiplanar',3,'','low','medium'),
  ('wallsquat','3132','potty squat with support','6c82c3ed1027f0f0981feaef6ea43c52e6217c0b151e338ec146822c472dd8e7',6,'main','strength','strength','strength,coordination','squat','quadriceps,glutes,core','bilateral','sagittal',1,'wall','low','low'),
  ('crab','1468','crab twist toe touch','14f095bfe11350e1c1f7fc8e9c9bcd95405ef2625aa21be4ebffc4697ff852a2',12,'main','skill','core','coordination,strength_endurance','brace,rotate','core,obliques,glutes,shoulders','alternating','multiplanar',3,'','low','medium'),
  ('backleg','3663','reverse plank with leg lift','780ffa91ee99006886de071fa89eef1ae0901b52fa349db0e4c0ba8ddf6dc731',14,'main','strength','core','strength_endurance,balance','brace,balance','glutes,hamstrings,core,shoulders','alternating','sagittal',3,'','low','medium'),
  ('kneereach','3640','knee touch crunch','e2fb9b4ea312e0be0e95a6978c5dcb19d4bf24de7789470d1480212af0f64976',9,'main','strength','core','strength_endurance,coordination','brace,rotate','obliques,abs,core','alternating','transverse',1,'mat','low','low'),
  ('sitrotate','0687','russian twist','403bf7e98c3e1f29f4518b5dd7fcade762405b5970b1866367c220913f9dc78e',10,'main','strength','core','strength_endurance,coordination','rotate,brace','obliques,core,abs','alternating','transverse',4,'','low','low'),
  ('curlband','0968','band alternating biceps curl','5e33c1c471f212ac6c8f03493d7694744757f1149a49200eb5b26ae372d71bfd',12,'main','strength','strength','strength,coordination','pull','biceps,forearms-grip,upper-arms','alternating','sagittal',1,'resistance-band','low','medium'),
  ('bandfront','0978','band front raise','3874745e2a532bfb79f62236c66658db77b28d99556cf6c1b29c346bad2192b4',12,'main','strength','strength','strength,coordination','brace','shoulders,upper-back,core','bilateral','sagittal',1,'resistance-band','low','medium'),
  ('bandshrug','1018','band shrug','06d7dc001c016170f44dc4b0dae2283eaafe9db30fdfc0854949ac6c28ccff19',12,'main','strength','strength','strength_endurance','pull','upper-back,shoulders,forearms-grip','bilateral','frontal',1,'resistance-band','low','medium'),
  ('wristup','1016','band wrist curl','e992b3c21f3382c4299d34fe0d022b1f27b95f2ff768d91631761e20943bb96c',12,'main','strength','grip-rig','grip,strength_endurance','pull','forearms-grip','bilateral','sagittal',1,'resistance-band','low','medium'),
  ('wristdown','0994','band reverse wrist curl','37497be493e4a3b022e0c9c2e7337c0af38e4e783fd00033d614273ec7323b81',12,'main','strength','grip-rig','grip,strength_endurance','pull','forearms-grip','bilateral','sagittal',1,'resistance-band','low','medium'),
  ('bandpress','0997','band shoulder press','f42b0bd278354ef13372a63f8faa0b2a4c5a2a69499dd6a081e81958bc5cc86c',14,'main','strength','strength','strength,coordination','push,brace','shoulders,triceps,core','bilateral','sagittal',1,'resistance-band','low','medium')
) p(code,source_id,original,digest,age,phase,kind,category,goals,patterns,regions,laterality,plane,capacity,material,impact,risk)
JOIN raw_imports e ON p.original=e.canonical_name
JOIN exercise_environment_reviews env ON env.exercise_id=e.id AND ((env.review_status='catalog' AND env.reviewed_by IS NULL) OR (p.material='resistance-band' AND env.review_status='approved'))
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||instructions,'' ORDER BY locale)) AS digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=e.id AND t.digest=p.digest
WHERE EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
  AND r.source_url='https://github.com/hasaneyldrm/exercises-dataset#'||p.source_id)
  AND (p.code NOT IN ('wristup','wristdown') OR EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key='box' AND NOT eq.archived))
  AND (p.material='' OR EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key=p.material AND NOT eq.archived))
  AND NOT EXISTS (SELECT 1 FROM exercise_equipment m JOIN equipment q ON q.id=m.equipment_id
    WHERE m.exercise_id=e.id AND q.seed_key NOT IN ('external-body-weight',p.material))
  AND NOT EXISTS (SELECT 1 FROM exercise_outdoor_variant_equipment m JOIN equipment q ON q.id=m.equipment_id
    WHERE m.exercise_id=e.id AND q.seed_key NOT IN ('external-body-weight',p.material))
QUALIFY count(*) OVER (PARTITION BY p.code)=1;

CREATE TEMP TABLE import_coaching AS
SELECT p.*,t.* EXCLUDE(code),
  IF(locale='de','Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. ',
    'Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. ')||cue2||'.' AS safety,
  IF(locale='de','Kurze Versuche im eigenen Tempo. Vor dem Wechsel vollständig erholen.',
    'Use short attempts at your own pace. Recover fully before rotating.') AS rest
FROM import_proposals p JOIN (VALUES
  ('seatcalf','de','Fußspitze im Sitz heranziehen','Die Wade im Sitz sanft dehnen','Auf einer niedrigen standfesten Box sitzen, beide Füße am Boden.','Rechte Ferse nach vorne schieben und die Zehen langsam zum Schienbein ziehen.','Fuß entspannen, zurückstellen und die Seite wechseln.','Oberkörper aufrecht halten','Ferse am Boden lassen','Im Sitz die Zehen beider Füße leicht anheben','Einmal ruhig ausatmen und lösen'),
  ('seatcalf','en','Seated toe pull on a low box','Gently stretch the calf while seated','Sit upright on a low stable box with both feet on the ground.','Slide the right heel forward and gently draw the toes towards the shin.','Relax the foot, bring it back and switch sides.','Keep the torso upright','Keep the heel grounded','Lift both forefeet slightly while seated','Hold for one easy exhalation'),
  ('seatback','de','Kleine Rückenrunde im Sitz','Den Rücken im Sitzen sanft bewegen','Mittig auf einer niedrigen stabilen Box sitzen, Füße aufstellen und Hände auf die Oberschenkel legen.','Beim Ausatmen den Rücken leicht runden und die Hände ein Stück zu den Knien gleiten lassen.','Langsam aufrichten und die Hände zurückführen.','Füße fest aufstellen','Nur leicht runden und nicht nach unten ziehen','Nur das Becken leicht kippen','Mit einem ruhigen Atemzug aufrichten'),
  ('seatback','en','Gentle seated back rounding','Move the back gently while seated','Sit in the middle of a low stable box with feet planted and hands on the thighs.','Exhale, round the back slightly and slide the hands partway towards the knees.','Slowly sit tall again and slide the hands back.','Keep both feet planted','Round gently without pulling down','Use a small pelvic tilt','Rise over one relaxed breath'),
  ('seatturn','de','Gesäßdehnung im Langsitz mit Drehung','Hüfte und Rumpf sanft bewegen','Aufrecht am Boden sitzen, Beine nach vorn, Hände neben der Hüfte.','Rechten Fuß außen neben das linke Knie stellen, rechtes Knie locker mit der linken Hand umfassen und Brustkorb etwas nach rechts drehen.','Zur Mitte zurückdrehen, Bein lösen und Seite wechseln.','Beide Sitzbeinhöcker am Boden lassen','Keinen Hebeldruck auf das Knie ausüben','Fuß neben der eigenen Hüfte aufstellen, ohne Drehung','Eine ruhige Ausatmung halten'),
  ('seatturn','en','Seated glute stretch with gentle turn','Move the hip and trunk gently','Sit tall on the ground with legs forward and hands beside the hips.','Plant the right foot just outside the left knee. Lightly cradle the right knee with the left hand and turn the chest slightly right.','Turn back to centre, uncross and switch sides.','Keep both sitting bones down','Do not lever against the knee','Keep the foot on its own side without turning','Hold for one relaxed exhalation'),
  ('wallsoleus','de','Wade an der Wand mit gebeugtem Knie','Die Wade bei gebeugtem Knie dehnen','Beide Hände an eine feste Wand legen und den rechten Fuß einen kleinen Schritt zurücksetzen.','Beide Knie leicht beugen und die rechte Ferse am Boden lassen.','Beine strecken, Füße zusammenführen und wechseln.','Füße zur Wand ausrichten','Nur bis zu einem leichten Zug gehen','Schritt verkürzen','Die Position einen Atemzug halten'),
  ('wallsoleus','en','Bent-knee calf stretch at a wall','Stretch the calf with the knee bent','Rest both palms against a solid wall and take a short step back with the right foot.','Bend both knees slightly while keeping the rear heel grounded.','Straighten up, step together and switch sides.','Point both feet towards the wall','Stop at a gentle stretch','Take a shorter step','Hold for one breath'),
  ('wallsitbend','de','Seitneigung im Sitz an der Wand','Den Rumpf seitlich kontrollieren','Mit dem Rücken an einer glatten Wand am Boden sitzen, Knie anwinkeln, Füße aufstellen und Hände neben die Hüften legen.','Rechte Hand langsam zur rechten Ferse schieben und den Oberkörper leicht seitlich neigen.','Zur Mitte aufrichten und links wiederholen.','Brust nach vorne ausrichten','Nur einen kleinen Weg nutzen','Im aufrechten Sitz nur eine Hand verschieben','Vor dem Aufrichten kurz innehalten'),
  ('wallsitbend','en','Seated side bend against a wall','Control lateral trunk movement','Sit on the ground against a smooth wall, knees bent, feet flat and hands beside hips.','Slide the right hand towards the right heel and bend the torso slightly to the side.','Return upright and repeat on the left.','Face forwards','Use a small range','Slide one hand while staying upright','Pause briefly before returning'),
  ('frogrock','de','Froschwippe auf der Matte','Die Hüfte im Vierfüßlerstand mobilisieren','Auf einer rutschfesten Matte in den Vierfüßlerstand kommen, Knie etwas weiter als hüftbreit.','Mit langen Armen das Becken ein kleines Stück nach hinten schieben.','Langsam zum Vierfüßlerstand zurückkehren.','Hände fest aufstützen','Knie nur bequem öffnen','Knie hüftbreit lassen','Ruhig hin und zurück bewegen'),
  ('frogrock','en','Frog rock on a mat','Mobilise the hips on all fours','Start on hands and knees on a non-slip mat with knees slightly wider than hips.','With long arms, shift the hips a short way back towards the heels.','Slowly return to hands and knees.','Press hands firmly into the mat','Only widen the knees comfortably','Keep knees hip-width apart','Rock back and forth slowly'),
  ('flutter','de','Kleine Schwimmbeinschläge in Bauchlage','Beine abwechselnd bewegen und Becken stabil halten','Auf der Matte in Bauchlage die Stirn auf die übereinandergelegten Hände legen.','Rechtes Bein lang lassen und den Fuß nur wenige Zentimeter anheben.','Rechts ablegen und den linken Fuß leicht anheben, dann beide Beine entspannen.','Becken aufliegen lassen','Kein Hohlkreuz machen','Jeweils nur das Bein lang schieben','Langsam im Wechsel bewegen'),
  ('flutter','en','Small prone flutter kicks','Alternate legs with a steady pelvis','Lie face down on a mat with the forehead resting on stacked hands.','Keep the right leg long and lift its foot just a few centimetres.','Lower the right foot and lift the left slightly, then rest both legs.','Keep the pelvis grounded','Avoid arching the lower back','Slide each leg long without lifting','Alternate at a slow steady pace'),
  ('shadow','de','Linker Haken als Schattenbewegung','Drehung und Rückkehr in den Stand koordinieren','Allein mit viel Abstand stehen, linker Fuß leicht vorn, Knie locker, Hände vor dem Kinn.','Linke Ferse mitdrehen, Brustkorb etwas nach rechts drehen und den gebeugten linken Arm langsam in einem kurzen Bogen durch die Luft führen.','Linke Hand zum Kinn zurückholen und wieder stabil stehen.','Ohne Ziel und ohne Kontakt üben','Fuß und Knie gemeinsam drehen','Nur Fuß und Brustkorb drehen','Vor jeder Wiederholung den Stand prüfen'),
  ('shadow','en','Slow left hook in the air','Coordinate a turn and return to stance','Stand alone in a clear space, left foot slightly forward, knees soft, hands by the chin.','Pivot the left heel, turn the chest slightly right and slowly move the bent left arm in a short arc through empty air.','Return the left hand to the chin and settle into stance.','Use no target or contact','Turn the foot and knee together','Practise only the foot and chest turn','Check balance before repeating'),
  ('curtsy','de','Kleiner diagonaler Rückwärtsschritt','Das Gleichgewicht im diagonalen Schritt halten','Hüftbreit stehen und beide Hände an die Hüften legen.','Rechten Fuß etwas schräg hinter den linken setzen und das vordere Knie nur leicht beugen.','Über den linken Fuß aufrichten und zur Ausgangsstellung zurückkehren. Dann wechseln.','Becken nach vorne ausrichten','Vorderes Knie über dem Fuß halten','Gerade nach hinten tippen','Vor der Rückkehr kurz stabilisieren'),
  ('curtsy','en','Shallow curtsy step','Balance during a short diagonal step','Stand with feet hip-width apart and hands on hips.','Step the right foot a little diagonally behind the left and bend the front knee slightly.','Press through the left foot to stand and return to the start, then switch sides.','Keep hips facing forward','Track the front knee over the foot','Tap straight back instead','Pause briefly before returning'),
  ('wallsquat','de','Kniebeuge mit Wandkontakt','Das Hinsetzen mit leichter Stütze üben','Mit Blick zur festen Wand stehen, Füße schulterbreit und Fingerspitzen an der Wand.','Hüfte etwas nach hinten und unten bewegen, Hände an der Wand entlang nach unten gleiten lassen.','Über beide Füße aufrichten und Hände wieder hochführen.','Beide Fersen am Boden halten','Knie in Richtung der Zehen führen','Knie nur leicht beugen','Unten einen Moment innehalten'),
  ('wallsquat','en','Squat with fingertip wall support','Practise sitting back with light support','Face a solid wall with feet shoulder-width apart and fingertips touching it.','Move the hips a little back and down while sliding the hands down the wall.','Stand through both feet and slide the hands back up.','Keep both heels down','Keep knees aligned with toes','Use a very small knee bend','Pause briefly at the bottom'),
  ('crab','de','Krabbenstütz mit diagonalem Fußtippen','Diagonal im Rückstütz balancieren','Am Boden sitzen, Knie beugen, Füße aufstellen und Hände hinter der Hüfte abstützen.','Becken wenig anheben und mit der rechten Hand zum angehobenen linken Fuß greifen.','Hand und Fuß wieder aufsetzen, Becken ablegen und Seite wechseln.','Langsam Gewicht verlagern','Schultern stabil halten und nicht in die Handgelenke sinken','Im Sitzen das gegenüberliegende Knie antippen','Die Rückkehr verlangsamen'),
  ('crab','en','Crab support with opposite foot reach','Balance diagonally in reverse support','Sit with bent knees, feet flat and hands planted behind the hips.','Lift hips slightly and reach the right hand towards the raised left foot.','Replace hand and foot, lower hips and switch sides.','Transfer weight slowly','Keep shoulders stable without sinking into wrists','Tap the opposite knee while seated','Slow the return'),
  ('backleg','de','Rückstütz mit kleinem Beinheben','Das Becken im Rückstütz stabilisieren','Mit langen Beinen sitzen, Hände hinter den Hüften aufstellen und zum Rückstütz anheben.','Bei ruhigem Becken die rechte Ferse wenige Zentimeter vom Boden lösen.','Ferse zurücksetzen und das Becken kontrolliert ablegen. Dann wechseln.','Schultern über den Händen halten','Becken nicht verdrehen','Rückstütz mit gebeugten Knien und beiden Füßen am Boden','Vor dem Absetzen kurz halten'),
  ('backleg','en','Reverse plank with a low leg lift','Keep hips steady in reverse support','Sit with legs straight, plant hands behind hips and raise hips into reverse plank.','Keep the pelvis steady and lift the right heel a few centimetres.','Replace the heel and lower the hips under control. Then switch sides.','Stack shoulders above hands','Do not twist the pelvis','Use bent knees and both feet planted','Pause briefly before lowering'),
  ('kneereach','de','Diagonales Knietippen in Rückenlage','Den Rumpf mit kleiner Drehung anheben','Auf einer Matte auf dem Rücken liegen, Füße aufstellen, Arme neben dem Körper.','Rechte Schulter leicht anheben und die rechte Hand zum linken Knie führen.','Schulter langsam ablegen und mit der anderen Seite wiederholen.','Füße aufgestellt lassen','Den Kopf in Verlängerung des Rückens halten','Beide Hände gleichzeitig zu den Oberschenkeln führen','Langsam absenken'),
  ('kneereach','en','Diagonal knee reach on the back','Lift the trunk with a small turn','Lie on the back on a mat, feet flat, arms beside the body.','Lift the right shoulder slightly and reach the right hand towards the left knee.','Lower the shoulder slowly and repeat on the other side.','Keep feet planted','Keep head aligned with spine','Reach both hands towards thighs together','Slow the descent'),
  ('sitrotate','de','Rumpfdrehung im Sitz mit festen Füßen','Eine kleine Drehung im Sitz kontrollieren','Mit gebeugten Knien am Boden sitzen, Füße aufstellen, Hände vor der Brust zusammenführen.','Mit langem Rücken leicht zurücklehnen und den Brustkorb etwas nach rechts drehen.','Langsam durch die Mitte nach links drehen und anschließend aufrichten.','Hände vor dem Brustbein lassen','Beide Füße am Boden halten','Aufrecht bleiben und nur wenig drehen','Kurz in der Mitte stoppen'),
  ('sitrotate','en','Seated twist with planted feet','Control a small turn while seated','Sit on the ground, knees bent, feet flat, hands together in front of the chest.','With a long back, lean back slightly and turn the chest a little to the right.','Turn slowly through centre to the left, then sit tall.','Keep hands in front of breastbone','Keep both feet down','Sit upright and use a smaller turn','Pause briefly at centre'),
  ('curlband','de','Bizepscurl im Wechsel mit Band','Die Ellbogen im Wechsel kontrolliert beugen','Mit beiden Schuhen mittig auf einem geprüften leichten langen Band stehen. Enden mit Handflächen nach vorne halten.','Rechten Ellbogen beugen und die rechte Hand zur Schulter führen. Links bleibt der Arm lang.','Rechte Hand langsam absenken, dann links beugen. Am Ende Band vollständig entspannen.','Oberarme am Rumpf lassen','Band mittig unter den Schuhen sichern','Ohne Band beugen','Das Absenken verlängern'),
  ('curlband','en','Alternating resistance band curl','Bend one elbow at a time with control','Stand with both shoes on the middle of a checked light long band. Hold ends palms forward.','Bend the right elbow to bring the hand towards the shoulder while keeping the left arm long.','Lower the right hand slowly, then curl the left. Release tension fully after the set.','Keep upper arms by the torso','Secure the band under both midfeet','Curl without the band','Slow the lowering phase'),
  ('bandfront','de','Frontheben mit leichtem Band','Arme ohne Schwung nach vorne anheben','Mit beiden Schuhen auf der Mitte eines geprüften leichten langen Bands stehen. Enden vor den Oberschenkeln halten.','Beide Arme mit leicht gebeugten Ellbogen nach vorne bis höchstens Schulterhöhe heben.','Hände langsam zu den Oberschenkeln zurückführen und das Band entspannen.','Rumpf ruhig halten','Band unter beiden Mittelfüßen sichern','Arme ohne Band anheben','Langsamer absenken'),
  ('bandfront','en','Front raise with a light band','Raise the arms forward without swinging','Stand on the middle of a checked light long band with both shoes. Hold the ends in front of the thighs.','Raise both arms forward no higher than shoulder level, keeping elbows soft.','Slowly return hands to thighs and release band tension.','Keep torso still','Secure band under both midfeet','Raise arms without a band','Slow the descent'),
  ('bandshrug','de','Schulterheben mit leichtem Band','Schulterblätter kontrolliert heben und senken','Mit beiden Schuhen auf der Mitte eines geprüften leichten langen Bands stehen, Enden seitlich halten.','Beide Schultern bei langen Armen leicht nach oben ziehen.','Schultern langsam absenken und das Band entspannen.','Kopf ruhig halten und Schultern nicht kreisen','Band unter beiden Mittelfüßen sichern','Schultern ohne Band heben','Oben kurz innehalten'),
  ('bandshrug','en','Light band shoulder shrug','Control shoulder elevation and lowering','Stand with both shoes on the middle of a checked light long band and hold the ends at the sides.','Keeping arms straight, raise both shoulders slightly towards the ears.','Lower the shoulders slowly and release tension.','Keep head still and avoid rolling shoulders','Secure the band under both midfeet','Shrug without a band','Pause briefly at the top'),
  ('wristup','de','Handgelenke mit Band beugen','Unterarmbeuger für den Griff kräftigen','Auf einer stabilen niedrigen Box sitzen, geprüftes leichtes langes Band unter beiden Schuhen. Unterarme auf den Oberschenkeln, Hände frei vor den Knien, Handflächen nach oben.','Bandenden halten und die Handflächen nur im Handgelenk leicht anheben.','Hände langsam in die neutrale Position zurückführen und das Band entspannen.','Unterarme aufliegen lassen','Band unter beiden Mittelfüßen sichern','Handgelenke ohne Band bewegen','Langsamer zurückführen'),
  ('wristup','en','Seated band wrist flexion','Strengthen wrist flexors for grip','Sit on a stable low box with a checked light long band under both shoes. Rest forearms on thighs with hands beyond knees, palms up.','Hold the ends and curl the palms slightly upward using only the wrists.','Return hands slowly to neutral and relax the band.','Rest forearms on thighs','Secure band under both midfeet','Move wrists without a band','Return more slowly'),
  ('wristdown','de','Handgelenke mit Band strecken','Unterarmstrecker für die Griffkontrolle kräftigen','Auf einer stabilen niedrigen Box sitzen, geprüftes leichtes langes Band unter beiden Schuhen. Unterarme auf den Oberschenkeln, Hände frei vor den Knien, Handflächen nach unten.','Bandenden halten und die Handrücken nur im Handgelenk leicht anheben.','Hände langsam in die neutrale Position zurückführen und das Band entspannen.','Unterarme aufliegen lassen','Band unter beiden Mittelfüßen sichern','Handrücken ohne Band anheben','Langsamer zurückführen'),
  ('wristdown','en','Seated band wrist extension','Strengthen wrist extensors for grip control','Sit on a stable low box with a checked light long band under both shoes. Rest forearms on thighs with hands beyond knees, palms down.','Hold the ends and lift the backs of the hands slightly using only the wrists.','Return hands slowly to neutral and relax the band.','Rest forearms on thighs','Secure band under both midfeet','Lift backs of hands without a band','Return more slowly'),
  ('bandpress','de','Schulterdrücken im Stand mit leichtem Band','Eine Überkopfbewegung kontrolliert ausführen','Auf der Mitte eines geprüften leichten langen Bands stehen. Beide Enden außen neben den Schultern halten, Handflächen nach vorn.','Beide Hände über die Schultern drücken, ohne den Rücken zu überstrecken.','Langsam zu den Schultern senken und zum Schluss die Spannung vollständig lösen.','Band seitlich außerhalb des Gesichts führen','Band unter beiden Mittelfüßen sichern','Ohne Band nach oben greifen','Langsamer absenken'),
  ('bandpress','en','Standing shoulder press with light band','Control an overhead press','Stand on the middle of a checked light long band. Hold the ends just outside the shoulders with palms forward.','Press both hands above the shoulders without arching the back.','Lower slowly to shoulder level, then release all tension at the end.','Keep the band outside the face','Secure band under both midfeet','Reach overhead without a band','Slow the descent')
) t(code,locale,title,aim,start_pose,action_text,finish,cue1,cue2,easy,challenge) USING(code);

-- The original canonical ID, source records, media and session references stay intact.
UPDATE exercises e SET category=p.category,default_phase=p.phase,min_age=p.age,
  risk_level=p.risk,exercise_type=p.kind,difficulty=p.difficulty,impact_level=p.impact,
  coordination_complexity=IF(p.risk='medium','complex','moderate'),progression_required=true,
  laterality=p.laterality,movement_plane=p.plane,supervision=p.supervision,
  space_requirement=p.space_requirement,setup_seconds=p.setup_seconds,transition_seconds=30,
  station_capacity=p.capacity,max_simultaneous_participants=p.capacity,
  supports_reps=true,supports_seconds=true,supports_minutes=true,supports_rounds=true,
  supports_metres=false,default_duration_seconds=60,
  suitable_for_kids=p.age<=9,suitable_for_youth=true,suitable_for_adults=true,
  surface_requirements='Ebene trockene Fläche und sichere Abstände prüfen.',
  weather_terrain='Bei Nässe, schlechter Sicht oder Gegenverkehr aussetzen.',
  updated_at=current_timestamp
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
  child_youth_variant=IF(c.locale='de','Erst ab der Altersgrenze unter Aufsicht. ','Only from the age threshold under supervision. ')||c.easy,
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
INSERT OR IGNORE INTO exercise_ocr_skills SELECT id,
  CASE WHEN code='crab' THEN 'locomotion-transition'
    WHEN kind='mobility' THEN 'mobility-coordination' WHEN kind='skill' THEN 'balance-precision'
    ELSE 'strength-conditioning' END,'primary' FROM import_proposals;
-- Body weight is not a piece of equipment. Apply the same stock check indoors and outdoors.
DELETE FROM exercise_equipment WHERE exercise_id IN (SELECT id FROM import_proposals)
  AND equipment_id IN (SELECT id FROM equipment WHERE seed_key='external-body-weight');
INSERT OR IGNORE INTO exercise_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1 FROM import_proposals p JOIN equipment q ON q.seed_key=p.material OR (p.code IN ('wristup','wristdown') AND q.seed_key='box');
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals)
  AND equipment_id IN (SELECT id FROM equipment WHERE seed_key='external-body-weight');
INSERT OR IGNORE INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1 FROM import_proposals p JOIN equipment q ON q.seed_key=p.material OR (p.code IN ('wristup','wristdown') AND q.seed_key='box');
UPDATE exercise_environment_reviews SET review_status='pending',reason='Outdoor-Aufbau und Kapazität vor Ort prüfen.'
  WHERE review_status='catalog' AND exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_source_references (exercise_id,provider,title,source_url,source_type,notes)
SELECT id,'OCRCraft','Outdoor · '||title,'/exercises/'||id::VARCHAR||'#outdoor-import','ai_assisted',
  'Vorschlag für eine Fachprüfung. Altersgrenze, Material, Technik und Aufsicht lokal bestätigen.'
FROM import_coaching WHERE locale='de';

-- Retain all existing work and review decisions. Source-linked imports are optional.
INSERT INTO exercise_media_assets (
  exercise_id,media_type,source_type,provider,model,style_profile,generation_prompt,
  generated_at,review_status,generation_status,storage_provider,storage_key,storage_uri,
  content_type,width,height,sha256,illustration_format,license_label,source_reference,
  usage_note,rights_status,biomechanics_review,text_match_review,is_primary,figure_presentation,sequence_step_count
)
SELECT e.id,'illustration','ai_generated','openai','Codex imagegen','ocrcraft-exercise-illustration-v2',
  m.prompt,current_timestamp,'pending','generated','filesystem',m.file_name,'/generated/exercises/'||m.file_name,
  'image/png',m.w,m.h,m.digest,'exercise_sequence','OCRCraft','hasaneyldrm/exercises-dataset#'||m.source_id,
  'Bewegung und Aufbau vor Freigabe prüfen. Verify movement and setup before release.',
  'unreviewed','unreviewed','unreviewed',false,m.figure,3
FROM (VALUES
  ('named/control/curlband-v1.png','b00a149853dbcd15f84f47d5cb7c86a05bf9f3812fe8d4dff9dcf39852c3743b',2172,724,'band alternating biceps curl','0968','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6c4d8066-3051-4cf7-8d6c-e17c98dccf2c

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberarme / Upper Arms

Movement patterns: Ziehen / Pull

German exercise reference
Name: Bizepscurl im Wechsel mit Band
Summary: Die Ellbogen im Wechsel kontrolliert beugen
Purpose: Die Ellbogen im Wechsel kontrolliert beugen
Setup: Mit beiden Schuhen mittig auf einem geprüften leichten langen Band stehen. Enden mit Handflächen nach vorne halten.
Starting position: Mit beiden Schuhen mittig auf einem geprüften leichten langen Band stehen. Enden mit Handflächen nach vorne halten.
Ordered execution: 1. Mit beiden Schuhen mittig auf einem geprüften leichten langen Band stehen. Enden mit Handflächen nach vorne halten.
2. Rechten Ellbogen beugen und die rechte Hand zur Schulter führen. Links bleibt der Arm lang.
3. Rechte Hand langsam absenken, dann links beugen. Am Ende Band vollständig entspannen.
Finish and reset: Rechte Hand langsam absenken, dann links beugen. Am Ende Band vollständig entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Oberarme am Rumpf lassen; Band mittig unter den Schuhen sichern
Quality criteria: Oberarme am Rumpf lassen. Band mittig unter den Schuhen sichern.
Common mistakes and corrections: Kontrolle geht verloren. → Oberarme am Rumpf lassen. Ohne Band beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Band mittig unter den Schuhen sichern.
Prerequisites: Stoppsignal verstehen. Band mittig unter den Schuhen sichern.
Fallback: Ohne Band beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating resistance band curl
Summary: Bend one elbow at a time with control
Purpose: Bend one elbow at a time with control
Setup: Stand with both shoes on the middle of a checked light long band. Hold ends palms forward.
Starting position: Stand with both shoes on the middle of a checked light long band. Hold ends palms forward.
Ordered execution: 1. Stand with both shoes on the middle of a checked light long band. Hold ends palms forward.
2. Bend the right elbow to bring the hand towards the shoulder while keeping the left arm long.
3. Lower the right hand slowly, then curl the left. Release tension fully after the set.
Finish and reset: Lower the right hand slowly, then curl the left. Release tension fully after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep upper arms by the torso; Secure the band under both midfeet
Quality criteria: Keep upper arms by the torso. Secure the band under both midfeet.
Common mistakes and corrections: Control is lost. → Keep upper arms by the torso. Curl without the band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Secure the band under both midfeet.
Prerequisites: Understand the stop signal. Secure the band under both midfeet.
Fallback: Curl without the band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/control/bandfront-v1.png','c24ae09c9c90dd43db0b3b9dd4b575612a4a25a9963906d8b00836a9b1271dea',2172,724,'band front raise','0978','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b332742e-6489-487d-b417-54d74e42b44e

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Frontheben mit leichtem Band
Summary: Arme ohne Schwung nach vorne anheben
Purpose: Arme ohne Schwung nach vorne anheben
Setup: Mit beiden Schuhen auf der Mitte eines geprüften leichten langen Bands stehen. Enden vor den Oberschenkeln halten.
Starting position: Mit beiden Schuhen auf der Mitte eines geprüften leichten langen Bands stehen. Enden vor den Oberschenkeln halten.
Ordered execution: 1. Mit beiden Schuhen auf der Mitte eines geprüften leichten langen Bands stehen. Enden vor den Oberschenkeln halten.
2. Beide Arme mit leicht gebeugten Ellbogen nach vorne bis höchstens Schulterhöhe heben.
3. Hände langsam zu den Oberschenkeln zurückführen und das Band entspannen.
Finish and reset: Hände langsam zu den Oberschenkeln zurückführen und das Band entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Rumpf ruhig halten; Band unter beiden Mittelfüßen sichern
Quality criteria: Rumpf ruhig halten. Band unter beiden Mittelfüßen sichern.
Common mistakes and corrections: Kontrolle geht verloren. → Rumpf ruhig halten. Arme ohne Band anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Band unter beiden Mittelfüßen sichern.
Prerequisites: Stoppsignal verstehen. Band unter beiden Mittelfüßen sichern.
Fallback: Arme ohne Band anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Front raise with a light band
Summary: Raise the arms forward without swinging
Purpose: Raise the arms forward without swinging
Setup: Stand on the middle of a checked light long band with both shoes. Hold the ends in front of the thighs.
Starting position: Stand on the middle of a checked light long band with both shoes. Hold the ends in front of the thighs.
Ordered execution: 1. Stand on the middle of a checked light long band with both shoes. Hold the ends in front of the thighs.
2. Raise both arms forward no higher than shoulder level, keeping elbows soft.
3. Slowly return hands to thighs and release band tension.
Finish and reset: Slowly return hands to thighs and release band tension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep torso still; Secure band under both midfeet
Quality criteria: Keep torso still. Secure band under both midfeet.
Common mistakes and corrections: Control is lost. → Keep torso still. Raise arms without a band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Secure band under both midfeet.
Prerequisites: Understand the stop signal. Secure band under both midfeet.
Fallback: Raise arms without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/control/wristdown-v1.png','86ca8cc826aeaff8bbda4dfece2453562e3ea03fb4af4a1b99d85b721f8cbb5c',2146,732,'band reverse wrist curl','0994','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a4452e03-ba6d-466b-93af-0160b9ed77f1

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Handgelenke mit Band strecken
Summary: Unterarmstrecker für die Griffkontrolle kräftigen
Purpose: Unterarmstrecker für die Griffkontrolle kräftigen
Setup: Auf einer stabilen niedrigen Box sitzen, geprüftes leichtes langes Band unter beiden Schuhen. Unterarme auf den Oberschenkeln, Hände frei vor den Knien, Handflächen nach unten.
Starting position: Auf einer stabilen niedrigen Box sitzen, geprüftes leichtes langes Band unter beiden Schuhen. Unterarme auf den Oberschenkeln, Hände frei vor den Knien, Handflächen nach unten.
Ordered execution: 1. Auf einer stabilen niedrigen Box sitzen, geprüftes leichtes langes Band unter beiden Schuhen. Unterarme auf den Oberschenkeln, Hände frei vor den Knien, Handflächen nach unten.
2. Bandenden halten und die Handrücken nur im Handgelenk leicht anheben.
3. Hände langsam in die neutrale Position zurückführen und das Band entspannen.
Finish and reset: Hände langsam in die neutrale Position zurückführen und das Band entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Unterarme aufliegen lassen; Band unter beiden Mittelfüßen sichern
Quality criteria: Unterarme aufliegen lassen. Band unter beiden Mittelfüßen sichern.
Common mistakes and corrections: Kontrolle geht verloren. → Unterarme aufliegen lassen. Handrücken ohne Band anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Band unter beiden Mittelfüßen sichern.
Prerequisites: Stoppsignal verstehen. Band unter beiden Mittelfüßen sichern.
Fallback: Handrücken ohne Band anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated band wrist extension
Summary: Strengthen wrist extensors for grip control
Purpose: Strengthen wrist extensors for grip control
Setup: Sit on a stable low box with a checked light long band under both shoes. Rest forearms on thighs with hands beyond knees, palms down.
Starting position: Sit on a stable low box with a checked light long band under both shoes. Rest forearms on thighs with hands beyond knees, palms down.
Ordered execution: 1. Sit on a stable low box with a checked light long band under both shoes. Rest forearms on thighs with hands beyond knees, palms down.
2. Hold the ends and lift the backs of the hands slightly using only the wrists.
3. Return hands slowly to neutral and relax the band.
Finish and reset: Return hands slowly to neutral and relax the band.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest forearms on thighs; Secure band under both midfeet
Quality criteria: Rest forearms on thighs. Secure band under both midfeet.
Common mistakes and corrections: Control is lost. → Rest forearms on thighs. Lift backs of hands without a band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Secure band under both midfeet.
Prerequisites: Understand the stop signal. Secure band under both midfeet.
Fallback: Lift backs of hands without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/control/bandpress-v1.png','d38765f888c85a01e1536d510fc0d4a2d96ee83dbfd8d39119368233ba7073d8',2172,724,'band shoulder press','0997','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5268063e-190a-4f82-94b4-09597e63deec

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schulterdrücken im Stand mit leichtem Band
Summary: Eine Überkopfbewegung kontrolliert ausführen
Purpose: Eine Überkopfbewegung kontrolliert ausführen
Setup: Auf der Mitte eines geprüften leichten langen Bands stehen. Beide Enden außen neben den Schultern halten, Handflächen nach vorn.
Starting position: Auf der Mitte eines geprüften leichten langen Bands stehen. Beide Enden außen neben den Schultern halten, Handflächen nach vorn.
Ordered execution: 1. Auf der Mitte eines geprüften leichten langen Bands stehen. Beide Enden außen neben den Schultern halten, Handflächen nach vorn.
2. Beide Hände über die Schultern drücken, ohne den Rücken zu überstrecken.
3. Langsam zu den Schultern senken und zum Schluss die Spannung vollständig lösen.
Finish and reset: Langsam zu den Schultern senken und zum Schluss die Spannung vollständig lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Band seitlich außerhalb des Gesichts führen; Band unter beiden Mittelfüßen sichern
Quality criteria: Band seitlich außerhalb des Gesichts führen. Band unter beiden Mittelfüßen sichern.
Common mistakes and corrections: Kontrolle geht verloren. → Band seitlich außerhalb des Gesichts führen. Ohne Band nach oben greifen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Band unter beiden Mittelfüßen sichern.
Prerequisites: Stoppsignal verstehen. Band unter beiden Mittelfüßen sichern.
Fallback: Ohne Band nach oben greifen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing shoulder press with light band
Summary: Control an overhead press
Purpose: Control an overhead press
Setup: Stand on the middle of a checked light long band. Hold the ends just outside the shoulders with palms forward.
Starting position: Stand on the middle of a checked light long band. Hold the ends just outside the shoulders with palms forward.
Ordered execution: 1. Stand on the middle of a checked light long band. Hold the ends just outside the shoulders with palms forward.
2. Press both hands above the shoulders without arching the back.
3. Lower slowly to shoulder level, then release all tension at the end.
Finish and reset: Lower slowly to shoulder level, then release all tension at the end.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the band outside the face; Secure band under both midfeet
Quality criteria: Keep the band outside the face. Secure band under both midfeet.
Common mistakes and corrections: Control is lost. → Keep the band outside the face. Reach overhead without a band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Secure band under both midfeet.
Prerequisites: Understand the stop signal. Secure band under both midfeet.
Fallback: Reach overhead without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: One single open-ended band only, middle pinned under shoes. Two tight straight red strands must be clearly visible from the outside edge of each planted foot to the corresponding closed fist. No strand across shoulders, no strand connecting hands. Same band path from hands to shoes in all panels.'),
  ('named/control/bandshrug-v1.png','ec15dae20a3902ab6293df90f20703c9bec61da72900be9d0f96512a25aaeddf',2062,763,'band shrug','1018','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7e7643cd-a680-4ca9-ba77-43772f56880b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Ziehen / Pull

German exercise reference
Name: Schulterheben mit leichtem Band
Summary: Schulterblätter kontrolliert heben und senken
Purpose: Schulterblätter kontrolliert heben und senken
Setup: Mit beiden Schuhen auf der Mitte eines geprüften leichten langen Bands stehen, Enden seitlich halten.
Starting position: Mit beiden Schuhen auf der Mitte eines geprüften leichten langen Bands stehen, Enden seitlich halten.
Ordered execution: 1. Mit beiden Schuhen auf der Mitte eines geprüften leichten langen Bands stehen, Enden seitlich halten.
2. Beide Schultern bei langen Armen leicht nach oben ziehen.
3. Schultern langsam absenken und das Band entspannen.
Finish and reset: Schultern langsam absenken und das Band entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kopf ruhig halten und Schultern nicht kreisen; Band unter beiden Mittelfüßen sichern
Quality criteria: Kopf ruhig halten und Schultern nicht kreisen. Band unter beiden Mittelfüßen sichern.
Common mistakes and corrections: Kontrolle geht verloren. → Kopf ruhig halten und Schultern nicht kreisen. Schultern ohne Band heben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Band unter beiden Mittelfüßen sichern.
Prerequisites: Stoppsignal verstehen. Band unter beiden Mittelfüßen sichern.
Fallback: Schultern ohne Band heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Light band shoulder shrug
Summary: Control shoulder elevation and lowering
Purpose: Control shoulder elevation and lowering
Setup: Stand with both shoes on the middle of a checked light long band and hold the ends at the sides.
Starting position: Stand with both shoes on the middle of a checked light long band and hold the ends at the sides.
Ordered execution: 1. Stand with both shoes on the middle of a checked light long band and hold the ends at the sides.
2. Keeping arms straight, raise both shoulders slightly towards the ears.
3. Lower the shoulders slowly and release tension.
Finish and reset: Lower the shoulders slowly and release tension.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep head still and avoid rolling shoulders; Secure the band under both midfeet
Quality criteria: Keep head still and avoid rolling shoulders. Secure the band under both midfeet.
Common mistakes and corrections: Control is lost. → Keep head still and avoid rolling shoulders. Shrug without a band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Secure the band under both midfeet.
Prerequisites: Understand the stop signal. Secure the band under both midfeet.
Fallback: Shrug without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/control/wristup-v1.png','2d260b7b5171944150ad5610f275f80a0383e8655b5fde1f5aac2bfdd9a747ad',2149,732,'band wrist curl','1016','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f7bf2ddf-f41a-4b1b-9559-67ffe2be68e0

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Handgelenke mit Band beugen
Summary: Unterarmbeuger für den Griff kräftigen
Purpose: Unterarmbeuger für den Griff kräftigen
Setup: Auf einer stabilen niedrigen Box sitzen, geprüftes leichtes langes Band unter beiden Schuhen. Unterarme auf den Oberschenkeln, Hände frei vor den Knien, Handflächen nach oben.
Starting position: Auf einer stabilen niedrigen Box sitzen, geprüftes leichtes langes Band unter beiden Schuhen. Unterarme auf den Oberschenkeln, Hände frei vor den Knien, Handflächen nach oben.
Ordered execution: 1. Auf einer stabilen niedrigen Box sitzen, geprüftes leichtes langes Band unter beiden Schuhen. Unterarme auf den Oberschenkeln, Hände frei vor den Knien, Handflächen nach oben.
2. Bandenden halten und die Handflächen nur im Handgelenk leicht anheben.
3. Hände langsam in die neutrale Position zurückführen und das Band entspannen.
Finish and reset: Hände langsam in die neutrale Position zurückführen und das Band entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Unterarme aufliegen lassen; Band unter beiden Mittelfüßen sichern
Quality criteria: Unterarme aufliegen lassen. Band unter beiden Mittelfüßen sichern.
Common mistakes and corrections: Kontrolle geht verloren. → Unterarme aufliegen lassen. Handgelenke ohne Band bewegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Band unter beiden Mittelfüßen sichern.
Prerequisites: Stoppsignal verstehen. Band unter beiden Mittelfüßen sichern.
Fallback: Handgelenke ohne Band bewegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated band wrist flexion
Summary: Strengthen wrist flexors for grip
Purpose: Strengthen wrist flexors for grip
Setup: Sit on a stable low box with a checked light long band under both shoes. Rest forearms on thighs with hands beyond knees, palms up.
Starting position: Sit on a stable low box with a checked light long band under both shoes. Rest forearms on thighs with hands beyond knees, palms up.
Ordered execution: 1. Sit on a stable low box with a checked light long band under both shoes. Rest forearms on thighs with hands beyond knees, palms up.
2. Hold the ends and curl the palms slightly upward using only the wrists.
3. Return hands slowly to neutral and relax the band.
Finish and reset: Return hands slowly to neutral and relax the band.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest forearms on thighs; Secure band under both midfeet
Quality criteria: Rest forearms on thighs. Secure band under both midfeet.
Common mistakes and corrections: Control is lost. → Rest forearms on thighs. Move wrists without a band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Secure band under both midfeet.
Prerequisites: Understand the stop signal. Secure band under both midfeet.
Fallback: Move wrists without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: Both hands CLOSED around the two ends of the band. BOTH palms face UP in ALL three frames. Fingers curl around band from underneath. Keep forearms flat on thighs throughout. Show a small wrist flexion in second frame, then return to neutral, palms up. Never rotate forearms.'),
  ('named/control/crab-v1.png','dfe666eef35601148b385e554f7959dded8c903a3dc443e667eeb91ad48db6b5',2172,724,'crab twist toe touch','1468','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1da24a60-160c-43d6-bf92-fbe79ebff76d

Category and type: core; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Core / Core, secondary: Gesäß / Glutes, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Krabbenstütz mit diagonalem Fußtippen
Summary: Diagonal im Rückstütz balancieren
Purpose: Diagonal im Rückstütz balancieren
Setup: Am Boden sitzen, Knie beugen, Füße aufstellen und Hände hinter der Hüfte abstützen.
Starting position: Am Boden sitzen, Knie beugen, Füße aufstellen und Hände hinter der Hüfte abstützen.
Ordered execution: 1. Am Boden sitzen, Knie beugen, Füße aufstellen und Hände hinter der Hüfte abstützen.
2. Becken wenig anheben und mit der rechten Hand zum angehobenen linken Fuß greifen.
3. Hand und Fuß wieder aufsetzen, Becken ablegen und Seite wechseln.
Finish and reset: Hand und Fuß wieder aufsetzen, Becken ablegen und Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Langsam Gewicht verlagern; Schultern stabil halten und nicht in die Handgelenke sinken
Quality criteria: Langsam Gewicht verlagern. Schultern stabil halten und nicht in die Handgelenke sinken.
Common mistakes and corrections: Kontrolle geht verloren. → Langsam Gewicht verlagern. Im Sitzen das gegenüberliegende Knie antippen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Schultern stabil halten und nicht in die Handgelenke sinken.
Prerequisites: Stoppsignal verstehen. Schultern stabil halten und nicht in die Handgelenke sinken.
Fallback: Im Sitzen das gegenüberliegende Knie antippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Crab support with opposite foot reach
Summary: Balance diagonally in reverse support
Purpose: Balance diagonally in reverse support
Setup: Sit with bent knees, feet flat and hands planted behind the hips.
Starting position: Sit with bent knees, feet flat and hands planted behind the hips.
Ordered execution: 1. Sit with bent knees, feet flat and hands planted behind the hips.
2. Lift hips slightly and reach the right hand towards the raised left foot.
3. Replace hand and foot, lower hips and switch sides.
Finish and reset: Replace hand and foot, lower hips and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Transfer weight slowly; Keep shoulders stable without sinking into wrists
Quality criteria: Transfer weight slowly. Keep shoulders stable without sinking into wrists.
Common mistakes and corrections: Control is lost. → Transfer weight slowly. Tap the opposite knee while seated.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep shoulders stable without sinking into wrists.
Prerequisites: Understand the stop signal. Keep shoulders stable without sinking into wrists.
Fallback: Tap the opposite knee while seated
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: Front three-quarter view. Frame 2 the LEFT leg (right side of image) lifts while RIGHT hand (left side of image) reaches across the torso for the raised shoe. Torso rotated slightly. RIGHT foot and LEFT hand planted only. Show opposite hand and foot, not the same side.'),
  ('named/control/curtsy-v1.png','7f6c46c176bfe994bde6dc8249c392575fd9ed627e89a812ab07d781b7174337',2172,724,'curtsey squat','3769','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5200baa9-d5cd-41fe-b945-0462b4614cc4

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Kleiner diagonaler Rückwärtsschritt
Summary: Das Gleichgewicht im diagonalen Schritt halten
Purpose: Das Gleichgewicht im diagonalen Schritt halten
Setup: Hüftbreit stehen und beide Hände an die Hüften legen.
Starting position: Hüftbreit stehen und beide Hände an die Hüften legen.
Ordered execution: 1. Hüftbreit stehen und beide Hände an die Hüften legen.
2. Rechten Fuß etwas schräg hinter den linken setzen und das vordere Knie nur leicht beugen.
3. Über den linken Fuß aufrichten und zur Ausgangsstellung zurückkehren. Dann wechseln.
Finish and reset: Über den linken Fuß aufrichten und zur Ausgangsstellung zurückkehren. Dann wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Becken nach vorne ausrichten; Vorderes Knie über dem Fuß halten
Quality criteria: Becken nach vorne ausrichten. Vorderes Knie über dem Fuß halten.
Common mistakes and corrections: Kontrolle geht verloren. → Becken nach vorne ausrichten. Gerade nach hinten tippen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Vorderes Knie über dem Fuß halten.
Prerequisites: Stoppsignal verstehen. Vorderes Knie über dem Fuß halten.
Fallback: Gerade nach hinten tippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow curtsy step
Summary: Balance during a short diagonal step
Purpose: Balance during a short diagonal step
Setup: Stand with feet hip-width apart and hands on hips.
Starting position: Stand with feet hip-width apart and hands on hips.
Ordered execution: 1. Stand with feet hip-width apart and hands on hips.
2. Step the right foot a little diagonally behind the left and bend the front knee slightly.
3. Press through the left foot to stand and return to the start, then switch sides.
Finish and reset: Press through the left foot to stand and return to the start, then switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips facing forward; Track the front knee over the foot
Quality criteria: Keep hips facing forward. Track the front knee over the foot.
Common mistakes and corrections: Control is lost. → Keep hips facing forward. Tap straight back instead.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Track the front knee over the foot.
Prerequisites: Understand the stop signal. Track the front knee over the foot.
Fallback: Tap straight back instead
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/control/kneereach-v1.png','2769fa03c95a82af58230dba0c3009d9c06b435ceb048ccf46a730160e1be2d4',2172,724,'knee touch crunch','3640','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 47adadf8-e931-4bf5-b9ba-78e820ff132e

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Diagonales Knietippen in Rückenlage
Summary: Den Rumpf mit kleiner Drehung anheben
Purpose: Den Rumpf mit kleiner Drehung anheben
Setup: Auf einer Matte auf dem Rücken liegen, Füße aufstellen, Arme neben dem Körper.
Starting position: Auf einer Matte auf dem Rücken liegen, Füße aufstellen, Arme neben dem Körper.
Ordered execution: 1. Auf einer Matte auf dem Rücken liegen, Füße aufstellen, Arme neben dem Körper.
2. Rechte Schulter leicht anheben und die rechte Hand zum linken Knie führen.
3. Schulter langsam ablegen und mit der anderen Seite wiederholen.
Finish and reset: Schulter langsam ablegen und mit der anderen Seite wiederholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Füße aufgestellt lassen; Den Kopf in Verlängerung des Rückens halten
Quality criteria: Füße aufgestellt lassen. Den Kopf in Verlängerung des Rückens halten.
Common mistakes and corrections: Kontrolle geht verloren. → Füße aufgestellt lassen. Beide Hände gleichzeitig zu den Oberschenkeln führen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Den Kopf in Verlängerung des Rückens halten.
Prerequisites: Stoppsignal verstehen. Den Kopf in Verlängerung des Rückens halten.
Fallback: Beide Hände gleichzeitig zu den Oberschenkeln führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Diagonal knee reach on the back
Summary: Lift the trunk with a small turn
Purpose: Lift the trunk with a small turn
Setup: Lie on the back on a mat, feet flat, arms beside the body.
Starting position: Lie on the back on a mat, feet flat, arms beside the body.
Ordered execution: 1. Lie on the back on a mat, feet flat, arms beside the body.
2. Lift the right shoulder slightly and reach the right hand towards the left knee.
3. Lower the shoulder slowly and repeat on the other side.
Finish and reset: Lower the shoulder slowly and repeat on the other side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep feet planted; Keep head aligned with spine
Quality criteria: Keep feet planted. Keep head aligned with spine.
Common mistakes and corrections: Control is lost. → Keep feet planted. Reach both hands towards thighs together.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep head aligned with spine.
Prerequisites: Understand the stop signal. Keep head aligned with spine.
Fallback: Reach both hands towards thighs together
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: Three-quarter view from feet towards head. Frame 2 RIGHT shoulder and RIGHT arm clearly raise and cross to LEFT knee, LEFT hand stays flat on the ground. Both feet firmly planted, neither foot lifts. Keep shoulder rise very small.'),
  ('named/control/shadow-v1.png','1bd1de427f4cb8a7888e22e26ff716f0c37e60324d777e2f41a1fc21a63abf90',1942,809,'left hook. boxing','2271','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7d4b4def-3ab9-4065-93c1-a31a899da2b5

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core, secondary: Hüfte / Hips, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Rotieren / Rotate

German exercise reference
Name: Linker Haken als Schattenbewegung
Summary: Drehung und Rückkehr in den Stand koordinieren
Purpose: Drehung und Rückkehr in den Stand koordinieren
Setup: Allein mit viel Abstand stehen, linker Fuß leicht vorn, Knie locker, Hände vor dem Kinn.
Starting position: Allein mit viel Abstand stehen, linker Fuß leicht vorn, Knie locker, Hände vor dem Kinn.
Ordered execution: 1. Allein mit viel Abstand stehen, linker Fuß leicht vorn, Knie locker, Hände vor dem Kinn.
2. Linke Ferse mitdrehen, Brustkorb etwas nach rechts drehen und den gebeugten linken Arm langsam in einem kurzen Bogen durch die Luft führen.
3. Linke Hand zum Kinn zurückholen und wieder stabil stehen.
Finish and reset: Linke Hand zum Kinn zurückholen und wieder stabil stehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Ohne Ziel und ohne Kontakt üben; Fuß und Knie gemeinsam drehen
Quality criteria: Ohne Ziel und ohne Kontakt üben. Fuß und Knie gemeinsam drehen.
Common mistakes and corrections: Kontrolle geht verloren. → Ohne Ziel und ohne Kontakt üben. Nur Fuß und Brustkorb drehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Fuß und Knie gemeinsam drehen.
Prerequisites: Stoppsignal verstehen. Fuß und Knie gemeinsam drehen.
Fallback: Nur Fuß und Brustkorb drehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Slow left hook in the air
Summary: Coordinate a turn and return to stance
Purpose: Coordinate a turn and return to stance
Setup: Stand alone in a clear space, left foot slightly forward, knees soft, hands by the chin.
Starting position: Stand alone in a clear space, left foot slightly forward, knees soft, hands by the chin.
Ordered execution: 1. Stand alone in a clear space, left foot slightly forward, knees soft, hands by the chin.
2. Pivot the left heel, turn the chest slightly right and slowly move the bent left arm in a short arc through empty air.
3. Return the left hand to the chin and settle into stance.
Finish and reset: Return the left hand to the chin and settle into stance.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Use no target or contact; Turn the foot and knee together
Quality criteria: Use no target or contact. Turn the foot and knee together.
Common mistakes and corrections: Control is lost. → Use no target or contact. Practise only the foot and chest turn.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Turn the foot and knee together.
Prerequisites: Understand the stop signal. Turn the foot and knee together.
Fallback: Practise only the foot and chest turn
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: Frame 2 left forearm is horizontal with elbow bent 90 degrees, throwing a slow left hook through empty air, body turns towards image left and rear hand stays by jaw. No straight punch. Same left foot forward in every panel.'),
  ('named/control/wallsquat-v1.png','63699e692dc8d8dcf6d8f6926101984eaac54945ea9fb1a0905b35828443ae15',2172,724,'potty squat with support','3132','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b30916e2-fa23-49a4-8100-cbfbfdaf494a

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Kniebeuge / Squat

German exercise reference
Name: Kniebeuge mit Wandkontakt
Summary: Das Hinsetzen mit leichter Stütze üben
Purpose: Das Hinsetzen mit leichter Stütze üben
Setup: Mit Blick zur festen Wand stehen, Füße schulterbreit und Fingerspitzen an der Wand.
Starting position: Mit Blick zur festen Wand stehen, Füße schulterbreit und Fingerspitzen an der Wand.
Ordered execution: 1. Mit Blick zur festen Wand stehen, Füße schulterbreit und Fingerspitzen an der Wand.
2. Hüfte etwas nach hinten und unten bewegen, Hände an der Wand entlang nach unten gleiten lassen.
3. Über beide Füße aufrichten und Hände wieder hochführen.
Finish and reset: Über beide Füße aufrichten und Hände wieder hochführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Fersen am Boden halten; Knie in Richtung der Zehen führen
Quality criteria: Beide Fersen am Boden halten. Knie in Richtung der Zehen führen.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Fersen am Boden halten. Knie nur leicht beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Knie in Richtung der Zehen führen.
Prerequisites: Stoppsignal verstehen. Knie in Richtung der Zehen führen.
Fallback: Knie nur leicht beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Squat with fingertip wall support
Summary: Practise sitting back with light support
Purpose: Practise sitting back with light support
Setup: Face a solid wall with feet shoulder-width apart and fingertips touching it.
Starting position: Face a solid wall with feet shoulder-width apart and fingertips touching it.
Ordered execution: 1. Face a solid wall with feet shoulder-width apart and fingertips touching it.
2. Move the hips a little back and down while sliding the hands down the wall.
3. Stand through both feet and slide the hands back up.
Finish and reset: Stand through both feet and slide the hands back up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both heels down; Keep knees aligned with toes
Quality criteria: Keep both heels down. Keep knees aligned with toes.
Common mistakes and corrections: Control is lost. → Keep both heels down. Use a very small knee bend.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep knees aligned with toes.
Prerequisites: Understand the stop signal. Keep knees aligned with toes.
Fallback: Use a very small knee bend
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/control/backleg-v1.png','9ba56f90fbc23fa2f37c1eaae1d47a756280cc04351f11793d590eede5f15cfd',2172,724,'reverse plank with leg lift','3663','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a431cd09-13e6-4a94-b9dc-03197bd921dc

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Rückstütz mit kleinem Beinheben
Summary: Das Becken im Rückstütz stabilisieren
Purpose: Das Becken im Rückstütz stabilisieren
Setup: Mit langen Beinen sitzen, Hände hinter den Hüften aufstellen und zum Rückstütz anheben.
Starting position: Mit langen Beinen sitzen, Hände hinter den Hüften aufstellen und zum Rückstütz anheben.
Ordered execution: 1. Mit langen Beinen sitzen, Hände hinter den Hüften aufstellen und zum Rückstütz anheben.
2. Bei ruhigem Becken die rechte Ferse wenige Zentimeter vom Boden lösen.
3. Ferse zurücksetzen und das Becken kontrolliert ablegen. Dann wechseln.
Finish and reset: Ferse zurücksetzen und das Becken kontrolliert ablegen. Dann wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern über den Händen halten; Becken nicht verdrehen
Quality criteria: Schultern über den Händen halten. Becken nicht verdrehen.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern über den Händen halten. Rückstütz mit gebeugten Knien und beiden Füßen am Boden.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Becken nicht verdrehen.
Prerequisites: Stoppsignal verstehen. Becken nicht verdrehen.
Fallback: Rückstütz mit gebeugten Knien und beiden Füßen am Boden
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Reverse plank with a low leg lift
Summary: Keep hips steady in reverse support
Purpose: Keep hips steady in reverse support
Setup: Sit with legs straight, plant hands behind hips and raise hips into reverse plank.
Starting position: Sit with legs straight, plant hands behind hips and raise hips into reverse plank.
Ordered execution: 1. Sit with legs straight, plant hands behind hips and raise hips into reverse plank.
2. Keep the pelvis steady and lift the right heel a few centimetres.
3. Replace the heel and lower the hips under control. Then switch sides.
Finish and reset: Replace the heel and lower the hips under control. Then switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Stack shoulders above hands; Do not twist the pelvis
Quality criteria: Stack shoulders above hands. Do not twist the pelvis.
Common mistakes and corrections: Control is lost. → Stack shoulders above hands. Use bent knees and both feet planted.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not twist the pelvis.
Prerequisites: Understand the stop signal. Do not twist the pelvis.
Fallback: Use bent knees and both feet planted
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/control/frogrock-v1.png','71dc4a2741f270629d0900565ee31b649eebd4c8a2ba9f9b39c371deb4fff503',2172,724,'rocking frog stretch','2571','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b91f0127-c499-4497-a666-cda4795f7488

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Adduktoren / Adductors, secondary: Gesäß / Glutes, secondary: Hüfte / Hips

Movement patterns: Hüftbeuge / Hinge, Mobilisieren / Mobility

German exercise reference
Name: Froschwippe auf der Matte
Summary: Die Hüfte im Vierfüßlerstand mobilisieren
Purpose: Die Hüfte im Vierfüßlerstand mobilisieren
Setup: Auf einer rutschfesten Matte in den Vierfüßlerstand kommen, Knie etwas weiter als hüftbreit.
Starting position: Auf einer rutschfesten Matte in den Vierfüßlerstand kommen, Knie etwas weiter als hüftbreit.
Ordered execution: 1. Auf einer rutschfesten Matte in den Vierfüßlerstand kommen, Knie etwas weiter als hüftbreit.
2. Mit langen Armen das Becken ein kleines Stück nach hinten schieben.
3. Langsam zum Vierfüßlerstand zurückkehren.
Finish and reset: Langsam zum Vierfüßlerstand zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Hände fest aufstützen; Knie nur bequem öffnen
Quality criteria: Hände fest aufstützen. Knie nur bequem öffnen.
Common mistakes and corrections: Kontrolle geht verloren. → Hände fest aufstützen. Knie hüftbreit lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Knie nur bequem öffnen.
Prerequisites: Stoppsignal verstehen. Knie nur bequem öffnen.
Fallback: Knie hüftbreit lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Frog rock on a mat
Summary: Mobilise the hips on all fours
Purpose: Mobilise the hips on all fours
Setup: Start on hands and knees on a non-slip mat with knees slightly wider than hips.
Starting position: Start on hands and knees on a non-slip mat with knees slightly wider than hips.
Ordered execution: 1. Start on hands and knees on a non-slip mat with knees slightly wider than hips.
2. With long arms, shift the hips a short way back towards the heels.
3. Slowly return to hands and knees.
Finish and reset: Slowly return to hands and knees.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Press hands firmly into the mat; Only widen the knees comfortably
Quality criteria: Press hands firmly into the mat. Only widen the knees comfortably.
Common mistakes and corrections: Control is lost. → Press hands firmly into the mat. Keep knees hip-width apart.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only widen the knees comfortably.
Prerequisites: Understand the stop signal. Only widen the knees comfortably.
Fallback: Keep knees hip-width apart
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/control/sitrotate-v1.png','ecf7cccb68aa07fe8b0377463d4f7ee8e439ccff49d3c0462789e0117c185864',2039,771,'russian twist','0687','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c2f164f8-e9e6-4af4-b967-192601ede613

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Rumpfdrehung im Sitz mit festen Füßen
Summary: Eine kleine Drehung im Sitz kontrollieren
Purpose: Eine kleine Drehung im Sitz kontrollieren
Setup: Mit gebeugten Knien am Boden sitzen, Füße aufstellen, Hände vor der Brust zusammenführen.
Starting position: Mit gebeugten Knien am Boden sitzen, Füße aufstellen, Hände vor der Brust zusammenführen.
Ordered execution: 1. Mit gebeugten Knien am Boden sitzen, Füße aufstellen, Hände vor der Brust zusammenführen.
2. Mit langem Rücken leicht zurücklehnen und den Brustkorb etwas nach rechts drehen.
3. Langsam durch die Mitte nach links drehen und anschließend aufrichten.
Finish and reset: Langsam durch die Mitte nach links drehen und anschließend aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Hände vor dem Brustbein lassen; Beide Füße am Boden halten
Quality criteria: Hände vor dem Brustbein lassen. Beide Füße am Boden halten.
Common mistakes and corrections: Kontrolle geht verloren. → Hände vor dem Brustbein lassen. Aufrecht bleiben und nur wenig drehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Füße am Boden halten.
Prerequisites: Stoppsignal verstehen. Beide Füße am Boden halten.
Fallback: Aufrecht bleiben und nur wenig drehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated twist with planted feet
Summary: Control a small turn while seated
Purpose: Control a small turn while seated
Setup: Sit on the ground, knees bent, feet flat, hands together in front of the chest.
Starting position: Sit on the ground, knees bent, feet flat, hands together in front of the chest.
Ordered execution: 1. Sit on the ground, knees bent, feet flat, hands together in front of the chest.
2. With a long back, lean back slightly and turn the chest a little to the right.
3. Turn slowly through centre to the left, then sit tall.
Finish and reset: Turn slowly through centre to the left, then sit tall.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hands in front of breastbone; Keep both feet down
Quality criteria: Keep hands in front of breastbone. Keep both feet down.
Common mistakes and corrections: Control is lost. → Keep hands in front of breastbone. Sit upright and use a smaller turn.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both feet down.
Prerequisites: Understand the stop signal. Keep both feet down.
Fallback: Sit upright and use a smaller turn
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: Use a strictly centred frontal view in all three panels. Feet fixed, parallel, evenly spaced in identical positions in every frame. Panel 1 faces forward. Panel 2 turn chest, face and hands to image left. Panel 3 reverse and turn chest, face and hands to image right. Only the upper body turns.'),
  ('named/control/seatcalf-v1.png','7399d7e6a785ac2f69574fd72f0b1bfef013ab8b33a1f9d5ae2a1780cc1686c2',2172,724,'seated calf stretch (male)','1390','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8f3e03e4-10d8-4af8-a0b3-18e4cbb687c1

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Fußspitze im Sitz heranziehen
Summary: Die Wade im Sitz sanft dehnen
Purpose: Die Wade im Sitz sanft dehnen
Setup: Auf einer niedrigen standfesten Box sitzen, beide Füße am Boden.
Starting position: Auf einer niedrigen standfesten Box sitzen, beide Füße am Boden.
Ordered execution: 1. Auf einer niedrigen standfesten Box sitzen, beide Füße am Boden.
2. Rechte Ferse nach vorne schieben und die Zehen langsam zum Schienbein ziehen.
3. Fuß entspannen, zurückstellen und die Seite wechseln.
Finish and reset: Fuß entspannen, zurückstellen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Oberkörper aufrecht halten; Ferse am Boden lassen
Quality criteria: Oberkörper aufrecht halten. Ferse am Boden lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Oberkörper aufrecht halten. Im Sitz die Zehen beider Füße leicht anheben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ferse am Boden lassen.
Prerequisites: Stoppsignal verstehen. Ferse am Boden lassen.
Fallback: Im Sitz die Zehen beider Füße leicht anheben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated toe pull on a low box
Summary: Gently stretch the calf while seated
Purpose: Gently stretch the calf while seated
Setup: Sit upright on a low stable box with both feet on the ground.
Starting position: Sit upright on a low stable box with both feet on the ground.
Ordered execution: 1. Sit upright on a low stable box with both feet on the ground.
2. Slide the right heel forward and gently draw the toes towards the shin.
3. Relax the foot, bring it back and switch sides.
Finish and reset: Relax the foot, bring it back and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the torso upright; Keep the heel grounded
Quality criteria: Keep the torso upright. Keep the heel grounded.
Common mistakes and corrections: Control is lost. → Keep the torso upright. Lift both forefeet slightly while seated.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep the heel grounded.
Prerequisites: Understand the stop signal. Keep the heel grounded.
Fallback: Lift both forefeet slightly while seated
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/control/seatback-v1.png','7b38785bb163518cb182601dacb86b60ca1dee1a8ab3e598d77cf864a65ce600',2149,732,'seated lower back stretch','0690','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b77f8409-a9ec-4e49-90ba-52d943a99f72

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Unterer Rücken / Lower Back, secondary: Hüfte / Hips, secondary: Oberer Rücken / Upper Back

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Kleine Rückenrunde im Sitz
Summary: Den Rücken im Sitzen sanft bewegen
Purpose: Den Rücken im Sitzen sanft bewegen
Setup: Mittig auf einer niedrigen stabilen Box sitzen, Füße aufstellen und Hände auf die Oberschenkel legen.
Starting position: Mittig auf einer niedrigen stabilen Box sitzen, Füße aufstellen und Hände auf die Oberschenkel legen.
Ordered execution: 1. Mittig auf einer niedrigen stabilen Box sitzen, Füße aufstellen und Hände auf die Oberschenkel legen.
2. Beim Ausatmen den Rücken leicht runden und die Hände ein Stück zu den Knien gleiten lassen.
3. Langsam aufrichten und die Hände zurückführen.
Finish and reset: Langsam aufrichten und die Hände zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Füße fest aufstellen; Nur leicht runden und nicht nach unten ziehen
Quality criteria: Füße fest aufstellen. Nur leicht runden und nicht nach unten ziehen.
Common mistakes and corrections: Kontrolle geht verloren. → Füße fest aufstellen. Nur das Becken leicht kippen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur leicht runden und nicht nach unten ziehen.
Prerequisites: Stoppsignal verstehen. Nur leicht runden und nicht nach unten ziehen.
Fallback: Nur das Becken leicht kippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Gentle seated back rounding
Summary: Move the back gently while seated
Purpose: Move the back gently while seated
Setup: Sit in the middle of a low stable box with feet planted and hands on the thighs.
Starting position: Sit in the middle of a low stable box with feet planted and hands on the thighs.
Ordered execution: 1. Sit in the middle of a low stable box with feet planted and hands on the thighs.
2. Exhale, round the back slightly and slide the hands partway towards the knees.
3. Slowly sit tall again and slide the hands back.
Finish and reset: Slowly sit tall again and slide the hands back.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both feet planted; Round gently without pulling down
Quality criteria: Keep both feet planted. Round gently without pulling down.
Common mistakes and corrections: Control is lost. → Keep both feet planted. Use a small pelvic tilt.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Round gently without pulling down.
Prerequisites: Understand the stop signal. Round gently without pulling down.
Fallback: Use a small pelvic tilt
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/control/seatturn-v1.png','411f6b97cce66e723fb13a65d80e0747f4cd96762137fae1f94fc7cc465e1c0a',2197,716,'seated piriformis stretch','2567','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 603a9d21-1102-45e4-b415-d720f279cd2c

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Hüfte / Hips, secondary: Seitlicher Core / Obliques

Movement patterns: Rotieren / Rotate, Dehnen / Stretch

German exercise reference
Name: Gesäßdehnung im Langsitz mit Drehung
Summary: Hüfte und Rumpf sanft bewegen
Purpose: Hüfte und Rumpf sanft bewegen
Setup: Aufrecht am Boden sitzen, Beine nach vorn, Hände neben der Hüfte.
Starting position: Aufrecht am Boden sitzen, Beine nach vorn, Hände neben der Hüfte.
Ordered execution: 1. Aufrecht am Boden sitzen, Beine nach vorn, Hände neben der Hüfte.
2. Rechten Fuß außen neben das linke Knie stellen, rechtes Knie locker mit der linken Hand umfassen und Brustkorb etwas nach rechts drehen.
3. Zur Mitte zurückdrehen, Bein lösen und Seite wechseln.
Finish and reset: Zur Mitte zurückdrehen, Bein lösen und Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Beide Sitzbeinhöcker am Boden lassen; Keinen Hebeldruck auf das Knie ausüben
Quality criteria: Beide Sitzbeinhöcker am Boden lassen. Keinen Hebeldruck auf das Knie ausüben.
Common mistakes and corrections: Kontrolle geht verloren. → Beide Sitzbeinhöcker am Boden lassen. Fuß neben der eigenen Hüfte aufstellen, ohne Drehung.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Keinen Hebeldruck auf das Knie ausüben.
Prerequisites: Stoppsignal verstehen. Keinen Hebeldruck auf das Knie ausüben.
Fallback: Fuß neben der eigenen Hüfte aufstellen, ohne Drehung
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated glute stretch with gentle turn
Summary: Move the hip and trunk gently
Purpose: Move the hip and trunk gently
Setup: Sit tall on the ground with legs forward and hands beside the hips.
Starting position: Sit tall on the ground with legs forward and hands beside the hips.
Ordered execution: 1. Sit tall on the ground with legs forward and hands beside the hips.
2. Plant the right foot just outside the left knee. Lightly cradle the right knee with the left hand and turn the chest slightly right.
3. Turn back to centre, uncross and switch sides.
Finish and reset: Turn back to centre, uncross and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep both sitting bones down; Do not lever against the knee
Quality criteria: Keep both sitting bones down. Do not lever against the knee.
Common mistakes and corrections: Control is lost. → Keep both sitting bones down. Keep the foot on its own side without turning.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not lever against the knee.
Prerequisites: Understand the stop signal. Do not lever against the knee.
Fallback: Keep the foot on its own side without turning
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: Front three-quarter view. The athlete''s RIGHT foot crosses his straight left leg in frame two, right knee raised off floor. Turn chest and face to HIS right (toward image left), and use LEFT arm across body to embrace RIGHT knee. The straight left leg remains visible. Both arms released by frame three.'),
  ('named/control/wallsitbend-v1.png','3976768c41a28097a9a5d923e29a9661cb4e134c582a621626aa833b498a5ec6',2172,724,'seated side crunch (wall)','0691','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 83084dcd-95ad-41ee-ac9f-9d1092ec6573

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Seitneigung im Sitz an der Wand
Summary: Den Rumpf seitlich kontrollieren
Purpose: Den Rumpf seitlich kontrollieren
Setup: Mit dem Rücken an einer glatten Wand am Boden sitzen, Knie anwinkeln, Füße aufstellen und Hände neben die Hüften legen.
Starting position: Mit dem Rücken an einer glatten Wand am Boden sitzen, Knie anwinkeln, Füße aufstellen und Hände neben die Hüften legen.
Ordered execution: 1. Mit dem Rücken an einer glatten Wand am Boden sitzen, Knie anwinkeln, Füße aufstellen und Hände neben die Hüften legen.
2. Rechte Hand langsam zur rechten Ferse schieben und den Oberkörper leicht seitlich neigen.
3. Zur Mitte aufrichten und links wiederholen.
Finish and reset: Zur Mitte aufrichten und links wiederholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Brust nach vorne ausrichten; Nur einen kleinen Weg nutzen
Quality criteria: Brust nach vorne ausrichten. Nur einen kleinen Weg nutzen.
Common mistakes and corrections: Kontrolle geht verloren. → Brust nach vorne ausrichten. Im aufrechten Sitz nur eine Hand verschieben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einen kleinen Weg nutzen.
Prerequisites: Stoppsignal verstehen. Nur einen kleinen Weg nutzen.
Fallback: Im aufrechten Sitz nur eine Hand verschieben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated side bend against a wall
Summary: Control lateral trunk movement
Purpose: Control lateral trunk movement
Setup: Sit on the ground against a smooth wall, knees bent, feet flat and hands beside hips.
Starting position: Sit on the ground against a smooth wall, knees bent, feet flat and hands beside hips.
Ordered execution: 1. Sit on the ground against a smooth wall, knees bent, feet flat and hands beside hips.
2. Slide the right hand towards the right heel and bend the torso slightly to the side.
3. Return upright and repeat on the left.
Finish and reset: Return upright and repeat on the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Face forwards; Use a small range
Quality criteria: Face forwards. Use a small range.
Common mistakes and corrections: Control is lost. → Face forwards. Slide one hand while staying upright.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a small range.
Prerequisites: Understand the stop signal. Use a small range.
Fallback: Slide one hand while staying upright
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/control/wallsoleus-v1.png','416b57609d90e0784ee234119241711eaf36b172604eb46e266fdd303cdc0fc9',2172,724,'standing calves calf stretch','1398','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: eb4fe344-5d8c-46e3-876e-1b5915897add

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Wade an der Wand mit gebeugtem Knie
Summary: Die Wade bei gebeugtem Knie dehnen
Purpose: Die Wade bei gebeugtem Knie dehnen
Setup: Beide Hände an eine feste Wand legen und den rechten Fuß einen kleinen Schritt zurücksetzen.
Starting position: Beide Hände an eine feste Wand legen und den rechten Fuß einen kleinen Schritt zurücksetzen.
Ordered execution: 1. Beide Hände an eine feste Wand legen und den rechten Fuß einen kleinen Schritt zurücksetzen.
2. Beide Knie leicht beugen und die rechte Ferse am Boden lassen.
3. Beine strecken, Füße zusammenführen und wechseln.
Finish and reset: Beine strecken, Füße zusammenführen und wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Füße zur Wand ausrichten; Nur bis zu einem leichten Zug gehen
Quality criteria: Füße zur Wand ausrichten. Nur bis zu einem leichten Zug gehen.
Common mistakes and corrections: Kontrolle geht verloren. → Füße zur Wand ausrichten. Schritt verkürzen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bis zu einem leichten Zug gehen.
Prerequisites: Stoppsignal verstehen. Nur bis zu einem leichten Zug gehen.
Fallback: Schritt verkürzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent-knee calf stretch at a wall
Summary: Stretch the calf with the knee bent
Purpose: Stretch the calf with the knee bent
Setup: Rest both palms against a solid wall and take a short step back with the right foot.
Starting position: Rest both palms against a solid wall and take a short step back with the right foot.
Ordered execution: 1. Rest both palms against a solid wall and take a short step back with the right foot.
2. Bend both knees slightly while keeping the rear heel grounded.
3. Straighten up, step together and switch sides.
Finish and reset: Straighten up, step together and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Point both feet towards the wall; Stop at a gentle stretch
Quality criteria: Point both feet towards the wall. Stop at a gentle stretch.
Common mistakes and corrections: Control is lost. → Point both feet towards the wall. Take a shorter step.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Stop at a gentle stretch.
Prerequisites: Understand the stop signal. Stop at a gentle stretch.
Fallback: Take a shorter step
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/control/flutter-v1.png','40c36e9a1d346e66d965fc09df06afc887e4fa82bad9148388d70163cd5e8637',2172,724,'swimmer kicks v. 2 (male)','3433','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: fa9cfa32-c886-4e5d-9ba2-30e404963a38

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kleine Schwimmbeinschläge in Bauchlage
Summary: Beine abwechselnd bewegen und Becken stabil halten
Purpose: Beine abwechselnd bewegen und Becken stabil halten
Setup: Auf der Matte in Bauchlage die Stirn auf die übereinandergelegten Hände legen.
Starting position: Auf der Matte in Bauchlage die Stirn auf die übereinandergelegten Hände legen.
Ordered execution: 1. Auf der Matte in Bauchlage die Stirn auf die übereinandergelegten Hände legen.
2. Rechtes Bein lang lassen und den Fuß nur wenige Zentimeter anheben.
3. Rechts ablegen und den linken Fuß leicht anheben, dann beide Beine entspannen.
Finish and reset: Rechts ablegen und den linken Fuß leicht anheben, dann beide Beine entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Becken aufliegen lassen; Kein Hohlkreuz machen
Quality criteria: Becken aufliegen lassen. Kein Hohlkreuz machen.
Common mistakes and corrections: Kontrolle geht verloren. → Becken aufliegen lassen. Jeweils nur das Bein lang schieben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Kein Hohlkreuz machen.
Prerequisites: Stoppsignal verstehen. Kein Hohlkreuz machen.
Fallback: Jeweils nur das Bein lang schieben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small prone flutter kicks
Summary: Alternate legs with a steady pelvis
Purpose: Alternate legs with a steady pelvis
Setup: Lie face down on a mat with the forehead resting on stacked hands.
Starting position: Lie face down on a mat with the forehead resting on stacked hands.
Ordered execution: 1. Lie face down on a mat with the forehead resting on stacked hands.
2. Keep the right leg long and lift its foot just a few centimetres.
3. Lower the right foot and lift the left slightly, then rest both legs.
Finish and reset: Lower the right foot and lift the left slightly, then rest both legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the pelvis grounded; Avoid arching the lower back
Quality criteria: Keep the pelvis grounded. Avoid arching the lower back.
Common mistakes and corrections: Control is lost. → Keep the pelvis grounded. Slide each leg long without lifting.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid arching the lower back.
Prerequisites: Understand the stop signal. Avoid arching the lower back.
Fallback: Slide each leg long without lifting
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.')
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
INSERT INTO schema_migrations(version,name) VALUES (106,'outdoor_control');
