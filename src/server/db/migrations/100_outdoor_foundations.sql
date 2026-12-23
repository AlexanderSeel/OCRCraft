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
  AND de.level_1='Übersetzung ausstehend: Bewegungsweg verkürzen oder Last reduzieren.'
  AND en.level_1='Shorten the range of motion or reduce the load.'
  AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
    AND r.source_type='dataset' AND r.provider IN ('hasaneyldrm/exercises-dataset','exercisedb.dev'))
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=e.id::VARCHAR)
  AND NOT EXISTS (SELECT 1 FROM exercise_media_assets m WHERE m.exercise_id=e.id AND m.review_status<>'rejected' AND m.media_type IN ('illustration','image'))
  AND NOT EXISTS (SELECT 1 FROM exercise_training_goals g WHERE g.exercise_id=e.id);
-- Proposed club thresholds, never a content release. Bind by original source,
-- canonical name and both original translations. Skip edited and archived rows.
CREATE TEMP TABLE import_proposals AS
SELECT e.id,p.*,IF(p.risk='medium','direct','increased') AS supervision,
  IF(p.risk='medium','intermediate','beginner') AS difficulty,
  IF(p.laterality='locomotion' OR p.risk='medium','large','medium') AS space_requirement,
  IF(p.material='',30,60) AS setup_seconds
FROM (VALUES
  ('quick','3552','quick feet v. 2','b24e02394361f446ac24bb2da28a1290a17a013d0e0e56cfa69ccfb7a27c003f',6,'main','skill','balance-agility','coordination,balance','agility,run','ankles-feet,calves,quadriceps','alternating','sagittal',4,'','low','low'),
  ('curlleg','0795','standing single leg curl','baa3f06f5d737c549fcf0cc5f1116e607d0fb76068bb7461da912f27acc640d1',6,'main','skill','balance-agility','balance,coordination','balance,brace','hamstrings,glutes,ankles-feet','alternating','sagittal',4,'','low','low'),
  ('armopen','1167','dynamic chest stretch (male)','821532120acd973c362aead8e7bf7621a5e8fab73dfbb06f1650ecb54ad146f6',6,'warmup','mobility','mobility','mobility,coordination','mobility','chest,shoulders,upper-back','bilateral','transverse',4,'','low','low'),
  ('backreach','1365','upper back stretch','4d355618dcdecb67e4661f43247e29d3a1ba59c4b1824c0daedeb224adad0f3b',6,'cooldown','mobility','cooldown','mobility,recovery','stretch','upper-back,shoulders','bilateral','sagittal',4,'','low','low'),
  ('palms','1297','isometric chest squeeze','465277b534427ceddda8e9b04d867a2db7de4f1d81de034e609e04b71009a3ae',6,'main','strength','strength','coordination,strength','push,brace','chest,shoulders,core','bilateral','transverse',4,'','low','low'),
  ('pelvis','1364','standing pelvic tilt','cafa524e260674ad64eee09c78a8c90784d27af07ad4821912e48c13b5a0e3c2',8,'warmup','mobility','mobility','mobility,coordination','mobility,brace','hips,core,glutes','bilateral','sagittal',4,'','low','low'),
  ('halfsquat','3221','half knee bends (male)','a8cce135dd1aabf7cbed46476c32bbd525e38143d14d3907f27005b027b47250',8,'main','strength','strength','coordination,strength','squat,brace','quadriceps,glutes,core','bilateral','sagittal',4,'','low','low'),
  ('toes','3212','basic toe touch (male)','fd0ccdf576b9b8f17ea8a0c662cec032b995929f771f177f1890aee6cca17f6b',8,'cooldown','mobility','cooldown','mobility,recovery','hinge,stretch','hamstrings,hips,calves','bilateral','sagittal',4,'','low','low'),
  ('quadside','0613','lying (side) quads stretch','d07a8e875633e38d7e173e5f30fdeb0bb71eb28943a5c32d382c0f0e13a7ffcf',8,'cooldown','mobility','cooldown','mobility,recovery','stretch','quadriceps,hips','alternating','sagittal',4,'','low','low'),
  ('kneelside','1346','kneeling lat stretch','7326f9193b78358e6581376bcb64ffb32ac2b05bd0e8ffdbae6fa547d41d544c',8,'cooldown','mobility','cooldown','mobility,recovery','stretch','lats,shoulders,obliques','alternating','frontal',4,'','low','low'),
  ('tricep','0643','overhead triceps stretch','79fbadc280036c27db496d0d05ba8934cd67b4b394efe4d8490fb9fceded65a6',8,'cooldown','mobility','cooldown','mobility,recovery','stretch','triceps,shoulders','alternating','sagittal',4,'','low','low'),
  ('kneetap','3239','kneeling plank tap shoulder (male)','129ebb5360d7f49da832c923a083f162752a9b7d0d924c65536a53ddd40bdc27',8,'main','strength','core','coordination,strength','brace,push','core,shoulders,triceps','alternating','transverse',4,'','low','low'),
  ('marchbridge','3561','glute bridge march','c0c64ac64f9a3271d9abb9371f9748c6fb0fac52492da7488f9ed0bbd0154a3b',10,'main','strength','core','coordination,strength','brace,hinge','glutes,core,hamstrings','alternating','sagittal',4,'','low','low'),
  ('lowrow','2300','inverted row bent knees','87717f9f112391d83d33dedd3b53394567e0177dca5a3e77f1187cc18bde4056',12,'main','strength','strength','strength,ocr_technique','pull,brace','upper-back,biceps,forearms-grip','bilateral','sagittal',1,'pullup-bar','low','medium'),
  ('heelreach','0006','alternate heel touchers','50ef977c90b33616498515baa9e998d61c757e28fd08f7bacf57c3b3649a6b89',10,'main','strength','core','coordination,strength','brace','obliques,abs,core','alternating','frontal',4,'','low','low'),
  ('updown','3665','power point plank','c46e8257640b3c972d8317f23bb466ee3e0acbcadf5c33d682c742afb3858251',12,'main','strength','core','strength_endurance,coordination','brace,push','core,shoulders,triceps','alternating','sagittal',4,'','low','medium'),
  ('crossclimb','2466','bridge - mountain climber (cross body)','820f7a6125f16bcd005aca38e73cbe55ab8de5c3332e15d455335037426a67a5',12,'main','strength','core','coordination,strength_endurance','brace,rotate','core,obliques,shoulders','alternating','transverse',4,'','low','medium'),
  ('rotate','1604','world greatest stretch','55bf18636092c7ef57e57778ca10609bc07a9097dc2d8653549114b1d426f72a',12,'warmup','mobility','mobility','coordination,mobility','lunge,rotate','hips,upper-back,shoulders','alternating','transverse',4,'','low','medium'),
  ('figurefour','1424','seated glute stretch','9e5c993f02592a6ea7f16c74cf7d1bf451ab25f45ead700bfad878bdef321570',10,'cooldown','mobility','cooldown','mobility,recovery','stretch','glutes,hips','alternating','transverse',4,'','low','low'),
  ('innerleg','3667','side lying hip adduction (male)','1afde2d67d4700c572ac8cf618ff1e921b76823100073c7376c26363e2024253',10,'main','strength','strength','strength,coordination','brace','adductors,hips,core','alternating','frontal',4,'','low','low')
) p(code,source_id,original,digest,age,phase,kind,category,goals,patterns,regions,laterality,plane,capacity,material,impact,risk)
JOIN raw_imports e ON p.original=e.canonical_name
JOIN exercise_environment_reviews env ON env.exercise_id=e.id AND env.review_status='catalog' AND env.reviewed_by IS NULL
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||instructions,'' ORDER BY locale)) AS digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=e.id AND t.digest=p.digest
WHERE EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
  AND r.source_url='https://github.com/hasaneyldrm/exercises-dataset#'||p.source_id)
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
  ('quick','de','Schnelle Füße am Platz','Kurze Bodenkontakte üben','Auf fester ebener Fläche mit Abstand locker stehen, Knie leicht beugen.','Abwechselnd einen Fuß knapp anheben und leise am selben Platz absetzen.','Schritte verlangsamen und auf beiden Füßen stehen bleiben.','Kleine Schritte','Ohne Hüpfen am Platz bleiben','Langsam marschieren','Auf Handzeichen anhalten'),
  ('quick','en','Quick feet on the spot','Practise short ground contacts','Stand with room around you on level firm ground, knees soft.','Alternately lift one foot just off the ground and step quietly in place.','Slow down and stop with both feet grounded.','Take small steps','Stay in place without jumping','March slowly','Freeze on a hand signal'),
  ('curlleg','de','Ferse anheben im Einbeinstand','Gleichgewicht mit gebeugtem Spielbein halten','Hüftbreit mit Händen an der Hüfte stehen, Platz nach hinten lassen.','Gewicht links halten und die rechte Ferse langsam Richtung Gesäß führen.','Rechten Fuß kontrolliert abstellen und die Seite wechseln.','Knie nebeneinander halten','Standknie locker lassen','Nur die Ferse lösen','Kurz in der Beugung bleiben'),
  ('curlleg','en','Standing single-leg hamstring curl','Balance while bending one knee','Stand hip-width with hands on hips and clear space behind.','Balance on the left foot and slowly bend the right knee to lift the heel towards the buttocks.','Lower the right foot under control and change sides.','Keep knees together','Keep the supporting knee soft','Just lift the heel','Pause briefly with knee bent'),
  ('armopen','de','Arme öffnen und schließen','Schultern vor dem Stützen bewegen','Mit viel Abstand stehen, beide Arme auf Schulterhöhe seitlich öffnen.','Beide Arme langsam nach vorn führen, bis die Handflächen fast zusammen sind.','Arme wieder seitlich öffnen und die Schultern locker lassen.','Rippen ruhig halten','Ohne Schwung öffnen','Arme tiefer führen','Bewegung mit der Atmung verbinden'),
  ('armopen','en','Dynamic chest opener','Prepare shoulders for support','Stand with room on both sides, arms open sideways at shoulder height.','Bring both arms forward slowly until palms almost meet.','Open arms sideways again and relax shoulders.','Keep ribs still','Open without swinging','Work below shoulder height','Match movement to breathing'),
  ('backreach','de','Oberen Rücken lang machen','Schulterblätter nach dem Ziehen entspannen','Aufrecht mit weichen Knien stehen, Hände vor der Brust locker verschränken.','Hände nach vorn schieben und den oberen Rücken sanft runden.','Arme lösen und wieder aufrecht stehen.','Schultern tief lassen','Kopf locker über dem Brustkorb halten','Hände unverschränkt vorführen','Einen ruhigen Atemzug halten'),
  ('backreach','en','Standing upper back reach','Relax shoulder blades after pulling','Stand upright with soft knees and fingers loosely interlaced at chest height.','Reach hands forward and gently round the upper back.','Release arms and return upright.','Keep shoulders low','Keep head relaxed over the chest','Reach with hands apart','Stay for one easy breath'),
  ('palms','de','Sanfter Handflächendruck','Leichten Druck dosieren','Locker stehen, Handflächen vor der Brust mit Abstand zueinander halten.','Handflächen zusammenlegen und beim Ausatmen ganz leicht gegeneinander drücken.','Druck lösen, Hände trennen und Arme ausschütteln.','Schultern locker lassen','Weiteratmen und wenig Kraft einsetzen','Hände nur zusammenführen','Den Druck langsam aufbauen und lösen'),
  ('palms','en','Gentle palm press','Control light pressure','Stand relaxed with palms facing one another a short distance apart in front of the chest.','Bring palms together and press very lightly while breathing out.','Release pressure, separate hands and relax arms.','Relax shoulders','Keep breathing and use little force','Just touch palms together','Gradually apply and release pressure'),
  ('pelvis','de','Becken kippen im Stand','Beckenposition wahrnehmen','Seitlich zum Trainer stehen, Knie weich und Hände an der Hüfte.','Beim Ausatmen das Becken leicht nach hinten kippen, ohne in die Hocke zu gehen.','Das Becken langsam in die neutrale Ausgangslage zurückführen.','Brustkorb ruhig halten','Kleine Bewegung ohne Hohlkreuz','Nur die neutrale Haltung finden','Mit einem Atemzug kippen und lösen'),
  ('pelvis','en','Standing pelvic tilt','Sense pelvic position','Stand side-on to the coach with knees soft and hands on hips.','Exhale and tuck the pelvis under slightly without squatting.','Slowly return the pelvis to the neutral starting position.','Keep the chest quiet','Use a small motion without arching','Find neutral standing posture','Tilt and release with a breath'),
  ('halfsquat','de','Halbe Kniebeuge mit Pause','Flache Kniebeuge kontrollieren','Schulterbreit stehen und Arme locker nach vorn heben.','Hüfte etwas nach hinten unten führen und in der flachen Kniebeuge kurz halten.','Über beide Füße aufrichten und Arme senken.','Fersen am Boden lassen','Knie in Fußrichtung führen','Nur wenig beugen','Langsam aufrichten'),
  ('halfsquat','en','Paused half squat','Control a shallow squat','Stand shoulder-width and reach arms forward comfortably.','Sit hips back and down a little and pause in a shallow squat.','Stand up through both feet and lower arms.','Keep heels down','Track knees over toes','Bend slightly','Rise slowly'),
  ('toes','de','Vorbeuge mit weichen Knien','Beinrückseiten entspannen','Hüftbreit stehen und Hände vorn an die Oberschenkel legen.','Mit weichen Knien aus der Hüfte vorbeugen und die Hände nur bequem Richtung Schienbein führen.','Über die Hüfte langsam wieder aufrichten.','Rücken lang lassen','Ohne Wippen und ohne Bodenziel','Hände oben am Oberschenkel lassen','In der kleinen Vorbeuge ruhig ausatmen'),
  ('toes','en','Soft-knee forward fold','Relax the backs of the legs','Stand hip-width with hands on the front of the thighs.','With soft knees hinge from the hips and slide hands comfortably towards the shins.','Slowly stand tall from the hips.','Keep the spine long','Do not bounce or aim for the ground','Keep hands high on thighs','Breathe out in a shallow hinge'),
  ('quadside','de','Vorderen Oberschenkel in Seitenlage dehnen','Oberschenkel nach dem Laufen entspannen','Auf weicher trockener Fläche auf der linken Seite liegen, Kopf auf dem unteren Arm.','Rechtes Knie beugen und den rechten Knöchel mit der rechten Hand leicht halten, sofern erreichbar.','Knöchel loslassen, Bein langsam strecken und Seite wechseln.','Knie nah beieinander lassen','Ohne Zug am Fuß arbeiten','Knie ohne Handkontakt beugen','Einen ruhigen Atemzug halten'),
  ('quadside','en','Side-lying quad stretch','Relax thighs after running','Lie on the left side on dry soft ground, head resting on the lower arm.','Bend the right knee and lightly hold the right ankle with the right hand if within reach.','Release the ankle, slowly straighten the leg and change sides.','Keep knees together','Do not pull on the foot','Bend knee without holding it','Stay for an easy breath'),
  ('kneelside','de','Seitdehnung im hohen Kniestand','Seitlichen Rücken entspannen','Auf weicher trockener Fläche aufrecht knien, Knie hüftbreit, Arme locker über Kopf.','Oberkörper bei ruhiger Hüfte ein wenig nach rechts neigen.','Zur Mitte zurückkehren, Arme lösen und links wiederholen.','Hüfte über den Knien lassen','Nur schmerzfrei knien','Im Stand mit tiefen Armen arbeiten','Bei kleiner Neigung ausatmen'),
  ('kneelside','en','Tall kneeling lat stretch','Relax the sides of the back','Kneel tall on soft dry ground, knees hip-width and arms comfortably overhead.','Lean the upper body a little to the right while keeping hips still.','Return to centre, lower arms and repeat to the left.','Keep hips above knees','Kneel only in comfort','Stand with arms low','Exhale with a small lean'),
  ('tricep','de','Trizeps über Kopf dehnen','Armrückseite nach dem Stützen entspannen','Hüftbreit stehen und den rechten Arm bequem nach oben heben.','Rechten Ellenbogen beugen, Hand hinter den Kopf führen und mit der linken Hand den Oberarm leicht stützen.','Linke Hand lösen, rechten Arm senken und Seite wechseln.','Kopf aufrecht lassen','Ellenbogen nicht nach unten ziehen','Arm nur locker beugen','Kurz ruhig ausatmen'),
  ('tricep','en','Overhead triceps stretch','Relax back of arm after support work','Stand hip-width and raise right arm comfortably overhead.','Bend right elbow with hand behind head and lightly support the upper arm with the left hand.','Release the left hand, lower right arm and switch sides.','Keep head upright','Do not pull the elbow down','Bend the arm without support','Breathe out slowly'),
  ('kneetap','de','Schultertippen im Kniestütz','Gewicht im Stütz verlagern','Auf weichem griffigem Boden beide Knie ablegen, Hände unter die Schultern, Körper von Kopf bis Knie lang.','Rechte Hand zur linken Schulter führen, beide Knie bleiben am Boden.','Hand absetzen, stabil werden und links wiederholen.','Becken ruhig halten','Beide Knie durchgehend am Boden lassen','Im Vierfüßler nur eine Hand entlasten','Beim Antippen kurz pausieren'),
  ('kneetap','en','Kneeling plank shoulder taps','Shift weight in a supported plank','On soft non-slip ground place both knees down, hands under shoulders, body long from head to knees.','Touch left shoulder with right hand while both knees remain on the ground.','Replace the hand, steady yourself and repeat on the left.','Keep pelvis level','Keep both knees on the ground throughout','Lighten one hand on all fours','Pause briefly on contact'),
  ('marchbridge','de','Beckenbrücke mit kleinen Schritten','Becken bei wechselnder Belastung stabilisieren','Auf dem Rücken liegen, Füße aufstellen und Hüfte in eine niedrige Brücke heben, Arme am Boden.','Einen Fuß nur knapp vom Boden lösen und das Becken waagerecht halten.','Fuß absetzen, anderen Fuß kurz lösen und danach die Hüfte ablegen.','Druck über die Füße verteilen','Schultern liegen lassen','Brücke mit beiden Füßen halten','Langsam im Wechsel marschieren'),
  ('marchbridge','en','Low glute bridge march','Steady the pelvis as load shifts','Lie on the back, feet planted, lift hips into a low bridge with arms grounded.','Lift one foot just off the ground while keeping the pelvis level.','Replace foot, briefly lift the other foot, then lower hips.','Press through the feet','Keep shoulders on ground','Hold a two-foot bridge','March slowly in alternation'),
  ('lowrow','de','Rudern mit gebeugten Knien an niedriger Stange','Zugkraft mit Bodenkontakt aufbauen','Trainer prüft die fest montierte hüfthohe Stange. Darunter mit gebeugten Knien und aufgestellten Füßen im Obergriff hängen, Arme lang.','Bei ruhigem Becken die Brust kontrolliert zur Stange ziehen, beide Füße bleiben fest am Boden.','Langsam bis zu langen Armen absenken, Hüfte ablegen und erst dann loslassen.','Stange fest umschließen','Nur unter direkter Aufsicht an geprüfter niedriger Stange','Im Stand Schulterblätter zusammenführen','Oben kurz stabil bleiben'),
  ('lowrow','en','Bent-knee inverted row at a low bar','Build pulling strength with feet grounded','Coach checks a fixed waist-high horizontal bar. Hang beneath it with bent knees, feet flat, overhand grip and long arms.','Pull chest smoothly towards the bar with hips steady and both feet firmly grounded.','Lower slowly to long arms, sit hips down and only then release.','Wrap thumbs around bar','Use only a checked low bar with direct supervision','Squeeze shoulder blades standing','Pause at the top'),
  ('heelreach','de','Fersen im Wechsel antippen','Rumpf seitlich kontrollieren','Auf dem Rücken liegen, Knie anwinkeln, Füße aufstellen und Arme seitlich ablegen.','Schultern leicht lösen und die rechte Hand seitlich zur rechten Ferse schieben.','Zur Mitte kommen, links wiederholen und Schultern ablegen.','Kopf in Verlängerung der Wirbelsäule halten','Fersen nicht mit Kraft erreichen','Hände bei abgelegtem Kopf etwas vorschieben','Seitenwechsel langsam ausführen'),
  ('heelreach','en','Alternating heel reaches','Control side bending of the trunk','Lie on the back with knees bent, feet grounded and arms by the sides.','Lift shoulders slightly and slide right hand sideways towards right heel.','Return to centre, repeat on the left and relax shoulders down.','Keep neck in line with spine','Never force a reach','Slide hands slightly with head resting','Change sides slowly'),
  ('updown','de','Stützwechsel Hand und Unterarm','Schultergürtel beim Wechsel stabilisieren','Auf griffiger weicher Fläche in den hohen Stütz gehen, Füße etwas breiter als die Hüfte.','Erst rechts, dann links auf den Unterarm absenken, Ellenbogen unter den Schultern.','Nacheinander auf die Hände hochdrücken und beim nächsten Versuch links beginnen.','Becken ruhig halten','Nicht auf die Ellenbogen fallen','Mit abgelegten Knien üben','Im Unterarmstütz kurz pausieren'),
  ('updown','en','Plank up-down','Steady the shoulders during transitions','On a soft non-slip surface start in a high plank with feet slightly wider than hips.','Lower onto right then left forearm, elbows beneath shoulders.','Press back onto hands one at a time and lead with the left next time.','Keep hips still','Do not drop onto elbows','Practise with knees down','Pause on forearms'),
  ('crossclimb','de','Bergsteiger diagonal','Diagonale Rumpfkontrolle im Stütz','Auf griffigem ebenem Boden im hohen Stütz starten, Hände unter den Schultern.','Rechtes Knie langsam unter dem Bauch zum linken Ellenbogen führen, ohne Kontakt zu erzwingen.','Fuß zurücksetzen und nach einer Pause die andere Seite ausführen.','Schultern über Händen halten','Hüfte nicht absinken lassen','Im Stand diagonal marschieren','Knie kurz in der Diagonale halten'),
  ('crossclimb','en','Cross-body mountain climber','Practise diagonal control in plank','Start in a high plank on firm non-slip ground, hands below shoulders.','Slowly draw right knee under torso towards left elbow without forcing contact.','Step back to plank, pause and repeat on the other side.','Keep shoulders over hands','Do not let hips sag','Cross march standing','Pause with knee across body'),
  ('rotate','de','Tiefer Ausfallschritt mit Brustkorbdrehung','Hüfte und Brustwirbelsäule mobilisieren','Auf griffigem Boden rechten Fuß vorn in den Ausfallschritt stellen, beide Hände innen neben dem Fuß abstützen.','Linke Hand am Boden lassen, Brustkorb nach rechts öffnen und rechten Arm bequem anheben.','Rechte Hand zurücksetzen, aufrichten und Seite wechseln.','Vorderes Knie über dem Fuß ausrichten','Drehung nur im gut kontrollierten Bereich','Kürzerer Ausfallschritt mit Händen am Oberschenkel','Kurze Pause in der Öffnung'),
  ('rotate','en','Low lunge with thoracic rotation','Mobilise hips and upper back','On firm non-slip ground lunge with right foot forward and place both hands on the ground inside that foot.','Keep left hand down, turn chest to the right and lift right arm comfortably.','Return right hand, rise and switch sides.','Track front knee over foot','Rotate only through a controlled range','Short lunge with hands on thigh','Pause in the open position'),
  ('figurefour','de','Sitzende Viererdehnung','Gesäß nach Laufbelastung entspannen','Auf trockenem Boden mit angewinkelten Knien sitzen und Hände hinter dem Körper abstützen.','Rechten Knöchel oberhalb des linken Knies auf den Oberschenkel legen, linken Fuß am Boden lassen.','Rechten Fuß wieder abstellen und die Seite wechseln.','Rücken lang lassen','Nicht auf das Knie drücken','Standfuß weiter nach vorn schieben','Aufrecht ruhig ausatmen'),
  ('figurefour','en','Seated figure four','Relax glutes after running','Sit on dry ground with knees bent and hands supporting you from behind.','Rest right ankle on the left thigh above the knee while left foot stays grounded.','Set right foot down and change sides.','Keep spine long','Do not press on the knee','Slide supporting foot further forward','Breathe out sitting tall'),
  ('innerleg','de','Unteres Bein in Seitenlage anheben','Innenschenkel kontrolliert ansteuern','Auf weicher Fläche links liegen, Kopf abstützen, rechtes Bein beugen und rechten Fuß vor das linke Knie stellen.','Das lange linke Bein wenige Zentimeter vom Boden heben, Becken ruhig halten.','Linkes Bein langsam ablegen und Seite wechseln.','Fußspitze nach vorn richten','Oberkörper stabil liegen lassen','Unteres Bein nur leicht entlasten','Kurz in geringer Höhe halten'),
  ('innerleg','en','Side-lying lower leg lift','Control the inner thigh','Lie on the left side on soft ground with head supported, bend right leg and plant right foot in front of left knee.','Lift the straight lower left leg a few centimetres while keeping hips still.','Lower left leg slowly and switch sides.','Point toes forward','Keep torso stable','Just lighten the lower leg','Pause at a low height')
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
INSERT OR IGNORE INTO exercise_training_goals SELECT id,unnest(string_split(goals,',')) FROM import_proposals;
INSERT OR IGNORE INTO exercise_movement_patterns SELECT id,unnest(string_split(patterns,',')) FROM import_proposals;
DELETE FROM exercise_body_regions WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_body_regions SELECT id,region,IF(region=split_part(regions,',',1),'primary','secondary')
  FROM import_proposals,unnest(string_split(regions,',')) v(region);
INSERT OR IGNORE INTO exercise_ocr_skills SELECT id,
  CASE WHEN code='lowrow' THEN 'grip-hang' WHEN code='quick' THEN 'locomotion-transition'
    WHEN kind='mobility' THEN 'mobility-coordination' WHEN kind='skill' THEN 'balance-precision'
    ELSE 'strength-conditioning' END,'primary' FROM import_proposals;
-- Body weight is not a piece of equipment. Apply the same stock check indoors and outdoors.
DELETE FROM exercise_equipment WHERE exercise_id IN (SELECT id FROM import_proposals)
  AND equipment_id IN (SELECT id FROM equipment WHERE seed_key='external-body-weight');
INSERT OR IGNORE INTO exercise_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1 FROM import_proposals p JOIN equipment q ON q.seed_key=p.material;
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals)
  AND equipment_id IN (SELECT id FROM equipment WHERE seed_key='external-body-weight');
INSERT OR IGNORE INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1 FROM import_proposals p JOIN equipment q ON q.seed_key=p.material;
UPDATE exercise_environment_reviews SET review_status='pending',reason='Outdoor-Aufbau und Kapazität vor Ort prüfen.'
  WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_source_references (exercise_id,provider,title,source_url,source_type,notes)
SELECT id,'OCRCraft','Outdoor · '||title,'/exercises/'||id::VARCHAR||'#outdoor-import','ai_assisted',
  'Vorschlag für eine Fachprüfung. Altersgrenze, Material, Technik und Aufsicht lokal bestätigen.'
FROM import_coaching WHERE locale='de';

-- Keep ambiguous variants separate. An explicit prior decision in either
-- direction wins. These are comparison tasks, never automatic merges.
CREATE TEMP TABLE priority_pairs AS
SELECT l.id AS first_id,r.id AS second_id,p.note
FROM (VALUES
  ('jumping-jacks','jack jump (male)','Hampelmann mit Sprung, Armführung und Landung vergleichen'),
  ('knee-pushup','kneeling push-up (male)','Kniestütz, Kontakt der Knie prüfen'),
  ('body-row','inverted row v. 2','Rudern an der Stange, Griff und Körperwinkel vergleichen'),
  ('ring-row','inverted row with straps','Rudern an Schlaufen, Aufhängung prüfen'),
  ('rope-climb-footlock','rope climb','Seilaufstieg, Fußtechnik und Höhe abgleichen'),
  ('assisted-pullup','band assisted pull-up','Art der Unterstützung am Reck prüfen'),
  ('glute-bridge','low glute bridge on floor','Brücke am Boden, Bewegungsumfang vergleichen'),
  ('calf-stretch','standing calves calf stretch','Wadendehnung an der Wand'),
  ('shoulder-crossbody-stretch','rear deltoid stretch','Arm quer vor dem Körper'),
  ('supine-twist','bent knee lying twist (male)','Rotation mit gebeugten Knien in Rückenlage'),
  ('scapular-pushup','high style scapula push-up','Schulterblattbewegung im Stütz, Armhaltung prüfen'),
  ('incline push-up','incline push-up (on box)','Erhöhte Hände auf der Box'),
  ('incline push-up','incline push-up (on box) - active variation','Auflage und Bewegungsweg vergleichen'),
  ('wall-pushup','push-up (wall) with static','Dynamische und statische Variante vergleichen'),
  ('quick feet v. 2','quick feet v. 2 with bent','Fußarbeit am Platz, Kniebeugung prüfen'),
  ('half knee bends (male)','half knee bends (male) with blunt','Beugetiefe und Pause prüfen'),
  ('overhead triceps stretch','triceps stretch','Trizepsdehnung über Kopf'),
  ('kneeling plank tap shoulder (male)','intermediate style kneeling plank tap shoulder (male)','Kniekontakt und Schultertippen prüfen'),
  ('push-up to side plank','push-up to side plank - athletic variation','Wechsel aus dem Liegestütz in den Seitstütz'),
  ('hanging-pike','hanging pike with intense','Hüftbeugung im Hang, Last und Griff prüfen'),
  ('hanging-pike','hanging pike weak','Beinposition und Bewegungsumfang im Hang vergleichen'),
  ('bodyweight standing row','bodyweight standing close-grip row','Aufhängung und Griffbreite vergleichen'),
  ('bodyweight standing one arm row','bodyweight standing close-grip one arm row','Einarmiges Rudern, Griff vergleichen'),
  ('bench dip (knees bent)','bench dip on floor','Höhe der Handauflage und Schulterposition prüfen'),
  ('air-squat','half knee bends (male)','Flache Pause gegenüber freier Kniebeuge'),
  ('body-row','inverted row bent knees','Bodenstand und gebeugte Knie gegenüber gestreckten Beinen')
) p(target,source_name,note)
JOIN exercises l ON NOT l.archived AND (l.seed_key=p.target OR (l.seed_key IS NULL AND l.canonical_name=p.target))
JOIN exercises r ON NOT r.archived AND r.seed_key IS NULL AND r.canonical_name=p.source_name
WHERE EXISTS (SELECT 1 FROM exercise_source_references sr WHERE sr.exercise_id=r.id AND sr.source_type='dataset')
QUALIFY count(*) OVER (PARTITION BY p.target,p.source_name)=1;
UPDATE exercise_duplicate_tasks d SET reasons='Outdoor · '||p.note||'; '||d.reasons
FROM priority_pairs p WHERE d.status='open' AND NOT starts_with(d.reasons,'Outdoor · ')
  AND ((d.left_exercise_id=p.first_id AND d.right_exercise_id=p.second_id)
    OR (d.right_exercise_id=p.first_id AND d.left_exercise_id=p.second_id));
INSERT INTO exercise_duplicate_tasks (left_exercise_id,right_exercise_id,similarity_score,classification,reasons)
SELECT first_id,second_id,0,'conflict','Outdoor · '||p.note FROM priority_pairs p
WHERE NOT EXISTS (SELECT 1 FROM exercise_duplicate_tasks d
  WHERE (d.left_exercise_id=p.first_id AND d.right_exercise_id=p.second_id)
     OR (d.right_exercise_id=p.first_id AND d.left_exercise_id=p.second_id));
DROP TABLE priority_pairs;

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
  ('named/foundations/heelreach-v1.png','23a8b9c4ae6562d653b9e22918db11898cf2306f3743ae3c08851d04c5798af0',2172,724,'alternate heel touchers','0006','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: dc74c306-67a9-44d6-956d-ad291849ef2c

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Fersen im Wechsel antippen
Summary: Rumpf seitlich kontrollieren
Purpose: Rumpf seitlich kontrollieren
Setup: Auf dem Rücken liegen, Knie anwinkeln, Füße aufstellen und Arme seitlich ablegen.
Starting position: Auf dem Rücken liegen, Knie anwinkeln, Füße aufstellen und Arme seitlich ablegen.
Ordered execution: 1. Auf dem Rücken liegen, Knie anwinkeln, Füße aufstellen und Arme seitlich ablegen.
2. Schultern leicht lösen und die rechte Hand seitlich zur rechten Ferse schieben.
3. Zur Mitte kommen, links wiederholen und Schultern ablegen.
Finish and reset: Zur Mitte kommen, links wiederholen und Schultern ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kopf in Verlängerung der Wirbelsäule halten; Fersen nicht mit Kraft erreichen
Quality criteria: Kopf in Verlängerung der Wirbelsäule halten. Fersen nicht mit Kraft erreichen.
Common mistakes and corrections: Kontrolle geht verloren. → Kopf in Verlängerung der Wirbelsäule halten. Hände bei abgelegtem Kopf etwas vorschieben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Fersen nicht mit Kraft erreichen.
Prerequisites: Stoppsignal verstehen. Fersen nicht mit Kraft erreichen.
Fallback: Hände bei abgelegtem Kopf etwas vorschieben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating heel reaches
Summary: Control side bending of the trunk
Purpose: Control side bending of the trunk
Setup: Lie on the back with knees bent, feet grounded and arms by the sides.
Starting position: Lie on the back with knees bent, feet grounded and arms by the sides.
Ordered execution: 1. Lie on the back with knees bent, feet grounded and arms by the sides.
2. Lift shoulders slightly and slide right hand sideways towards right heel.
3. Return to centre, repeat on the left and relax shoulders down.
Finish and reset: Return to centre, repeat on the left and relax shoulders down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep neck in line with spine; Never force a reach
Quality criteria: Keep neck in line with spine. Never force a reach.
Common mistakes and corrections: Control is lost. → Keep neck in line with spine. Slide hands slightly with head resting.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Never force a reach.
Prerequisites: Understand the stop signal. Never force a reach.
Fallback: Slide hands slightly with head resting
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: Use a consistent view from above, head at top centre and feet at bottom centre in every frame. In frame 2 her or his right hand reaches towards right heel, frame 3 the opposite hand reaches towards the other heel. Never rotate or mirror the camera.'),
  ('named/foundations/toes-v1.png','e0e452aac7b5d46d3209d0f51b7b83de64e248a1cc1865a8096e7a7ae0672cf2',2172,724,'basic toe touch (male)','3212','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0ff61203-ab48-4cc1-8015-84b5e9633250

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Waden / Calves, secondary: Hüfte / Hips

Movement patterns: Hüftbeuge / Hinge, Dehnen / Stretch

German exercise reference
Name: Vorbeuge mit weichen Knien
Summary: Beinrückseiten entspannen
Purpose: Beinrückseiten entspannen
Setup: Hüftbreit stehen und Hände vorn an die Oberschenkel legen.
Starting position: Hüftbreit stehen und Hände vorn an die Oberschenkel legen.
Ordered execution: 1. Hüftbreit stehen und Hände vorn an die Oberschenkel legen.
2. Mit weichen Knien aus der Hüfte vorbeugen und die Hände nur bequem Richtung Schienbein führen.
3. Über die Hüfte langsam wieder aufrichten.
Finish and reset: Über die Hüfte langsam wieder aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Rücken lang lassen; Ohne Wippen und ohne Bodenziel
Quality criteria: Rücken lang lassen. Ohne Wippen und ohne Bodenziel.
Common mistakes and corrections: Kontrolle geht verloren. → Rücken lang lassen. Hände oben am Oberschenkel lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Wippen und ohne Bodenziel.
Prerequisites: Stoppsignal verstehen. Ohne Wippen und ohne Bodenziel.
Fallback: Hände oben am Oberschenkel lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Soft-knee forward fold
Summary: Relax the backs of the legs
Purpose: Relax the backs of the legs
Setup: Stand hip-width with hands on the front of the thighs.
Starting position: Stand hip-width with hands on the front of the thighs.
Ordered execution: 1. Stand hip-width with hands on the front of the thighs.
2. With soft knees hinge from the hips and slide hands comfortably towards the shins.
3. Slowly stand tall from the hips.
Finish and reset: Slowly stand tall from the hips.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the spine long; Do not bounce or aim for the ground
Quality criteria: Keep the spine long. Do not bounce or aim for the ground.
Common mistakes and corrections: Control is lost. → Keep the spine long. Keep hands high on thighs.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not bounce or aim for the ground.
Prerequisites: Understand the stop signal. Do not bounce or aim for the ground.
Fallback: Keep hands high on thighs
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/crossclimb-v1.png','c1fd4219ea35819946dbb8ded5f26faa8f61d815d1051d9bb4a55b302a4fe4bc',2172,724,'bridge - mountain climber (cross body)','2466','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 642532ff-5f1b-4266-9f33-b032fded979d

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Bergsteiger diagonal
Summary: Diagonale Rumpfkontrolle im Stütz
Purpose: Diagonale Rumpfkontrolle im Stütz
Setup: Auf griffigem ebenem Boden im hohen Stütz starten, Hände unter den Schultern.
Starting position: Auf griffigem ebenem Boden im hohen Stütz starten, Hände unter den Schultern.
Ordered execution: 1. Auf griffigem ebenem Boden im hohen Stütz starten, Hände unter den Schultern.
2. Rechtes Knie langsam unter dem Bauch zum linken Ellenbogen führen, ohne Kontakt zu erzwingen.
3. Fuß zurücksetzen und nach einer Pause die andere Seite ausführen.
Finish and reset: Fuß zurücksetzen und nach einer Pause die andere Seite ausführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern über Händen halten; Hüfte nicht absinken lassen
Quality criteria: Schultern über Händen halten. Hüfte nicht absinken lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern über Händen halten. Im Stand diagonal marschieren.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Hüfte nicht absinken lassen.
Prerequisites: Stoppsignal verstehen. Hüfte nicht absinken lassen.
Fallback: Im Stand diagonal marschieren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Cross-body mountain climber
Summary: Practise diagonal control in plank
Purpose: Practise diagonal control in plank
Setup: Start in a high plank on firm non-slip ground, hands below shoulders.
Starting position: Start in a high plank on firm non-slip ground, hands below shoulders.
Ordered execution: 1. Start in a high plank on firm non-slip ground, hands below shoulders.
2. Slowly draw right knee under torso towards left elbow without forcing contact.
3. Step back to plank, pause and repeat on the other side.
Finish and reset: Step back to plank, pause and repeat on the other side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders over hands; Do not let hips sag
Quality criteria: Keep shoulders over hands. Do not let hips sag.
Common mistakes and corrections: Control is lost. → Keep shoulders over hands. Cross march standing.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not let hips sag.
Prerequisites: Understand the stop signal. Do not let hips sag.
Fallback: Cross march standing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/armopen-v1.png','b82dbfe2d09815d9012c2b523cb9c8f2503d9b86b390d26d2d7e43fc352647ce',2172,724,'dynamic chest stretch (male)','1167','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 702f4004-6214-4dd1-b858-e1a3de0ce3a7

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Arme öffnen und schließen
Summary: Schultern vor dem Stützen bewegen
Purpose: Schultern vor dem Stützen bewegen
Setup: Mit viel Abstand stehen, beide Arme auf Schulterhöhe seitlich öffnen.
Starting position: Mit viel Abstand stehen, beide Arme auf Schulterhöhe seitlich öffnen.
Ordered execution: 1. Mit viel Abstand stehen, beide Arme auf Schulterhöhe seitlich öffnen.
2. Beide Arme langsam nach vorn führen, bis die Handflächen fast zusammen sind.
3. Arme wieder seitlich öffnen und die Schultern locker lassen.
Finish and reset: Arme wieder seitlich öffnen und die Schultern locker lassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Rippen ruhig halten; Ohne Schwung öffnen
Quality criteria: Rippen ruhig halten. Ohne Schwung öffnen.
Common mistakes and corrections: Kontrolle geht verloren. → Rippen ruhig halten. Arme tiefer führen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Schwung öffnen.
Prerequisites: Stoppsignal verstehen. Ohne Schwung öffnen.
Fallback: Arme tiefer führen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Dynamic chest opener
Summary: Prepare shoulders for support
Purpose: Prepare shoulders for support
Setup: Stand with room on both sides, arms open sideways at shoulder height.
Starting position: Stand with room on both sides, arms open sideways at shoulder height.
Ordered execution: 1. Stand with room on both sides, arms open sideways at shoulder height.
2. Bring both arms forward slowly until palms almost meet.
3. Open arms sideways again and relax shoulders.
Finish and reset: Open arms sideways again and relax shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs still; Open without swinging
Quality criteria: Keep ribs still. Open without swinging.
Common mistakes and corrections: Control is lost. → Keep ribs still. Work below shoulder height.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Open without swinging.
Prerequisites: Understand the stop signal. Open without swinging.
Fallback: Work below shoulder height
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/marchbridge-v1.png','bc1774110700ee6783cf1785947a40ca3454ddf886edd895226f1b5020b6f753',2172,724,'glute bridge march','3561','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f7c9cd1a-961d-44ad-970f-7a44a8ae625e

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Beckenbrücke mit kleinen Schritten
Summary: Becken bei wechselnder Belastung stabilisieren
Purpose: Becken bei wechselnder Belastung stabilisieren
Setup: Auf dem Rücken liegen, Füße aufstellen und Hüfte in eine niedrige Brücke heben, Arme am Boden.
Starting position: Auf dem Rücken liegen, Füße aufstellen und Hüfte in eine niedrige Brücke heben, Arme am Boden.
Ordered execution: 1. Auf dem Rücken liegen, Füße aufstellen und Hüfte in eine niedrige Brücke heben, Arme am Boden.
2. Einen Fuß nur knapp vom Boden lösen und das Becken waagerecht halten.
3. Fuß absetzen, anderen Fuß kurz lösen und danach die Hüfte ablegen.
Finish and reset: Fuß absetzen, anderen Fuß kurz lösen und danach die Hüfte ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Druck über die Füße verteilen; Schultern liegen lassen
Quality criteria: Druck über die Füße verteilen. Schultern liegen lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Druck über die Füße verteilen. Brücke mit beiden Füßen halten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Schultern liegen lassen.
Prerequisites: Stoppsignal verstehen. Schultern liegen lassen.
Fallback: Brücke mit beiden Füßen halten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Low glute bridge march
Summary: Steady the pelvis as load shifts
Purpose: Steady the pelvis as load shifts
Setup: Lie on the back, feet planted, lift hips into a low bridge with arms grounded.
Starting position: Lie on the back, feet planted, lift hips into a low bridge with arms grounded.
Ordered execution: 1. Lie on the back, feet planted, lift hips into a low bridge with arms grounded.
2. Lift one foot just off the ground while keeping the pelvis level.
3. Replace foot, briefly lift the other foot, then lower hips.
Finish and reset: Replace foot, briefly lift the other foot, then lower hips.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Press through the feet; Keep shoulders on ground
Quality criteria: Press through the feet. Keep shoulders on ground.
Common mistakes and corrections: Control is lost. → Press through the feet. Hold a two-foot bridge.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep shoulders on ground.
Prerequisites: Understand the stop signal. Keep shoulders on ground.
Fallback: Hold a two-foot bridge
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: All three frames: back of head fully resting on ground, neck neutral. Frame 1 both feet down and hips in a low bridge, frame 2 one foot lifted slightly with hips still up, frame 3 final reset with hips AND BOTH feet resting firmly on the ground, knees bent.'),
  ('named/foundations/halfsquat-v1.png','eb4f4bc61aad46e7e0cda16ba030b82e1a04449e5fa510f5eb45728af8f93639',2172,724,'half knee bends (male)','3221','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ae1faa66-0e53-43f6-aa15-06f864a93451

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Halbe Kniebeuge mit Pause
Summary: Flache Kniebeuge kontrollieren
Purpose: Flache Kniebeuge kontrollieren
Setup: Schulterbreit stehen und Arme locker nach vorn heben.
Starting position: Schulterbreit stehen und Arme locker nach vorn heben.
Ordered execution: 1. Schulterbreit stehen und Arme locker nach vorn heben.
2. Hüfte etwas nach hinten unten führen und in der flachen Kniebeuge kurz halten.
3. Über beide Füße aufrichten und Arme senken.
Finish and reset: Über beide Füße aufrichten und Arme senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Fersen am Boden lassen; Knie in Fußrichtung führen
Quality criteria: Fersen am Boden lassen. Knie in Fußrichtung führen.
Common mistakes and corrections: Kontrolle geht verloren. → Fersen am Boden lassen. Nur wenig beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Knie in Fußrichtung führen.
Prerequisites: Stoppsignal verstehen. Knie in Fußrichtung führen.
Fallback: Nur wenig beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Paused half squat
Summary: Control a shallow squat
Purpose: Control a shallow squat
Setup: Stand shoulder-width and reach arms forward comfortably.
Starting position: Stand shoulder-width and reach arms forward comfortably.
Ordered execution: 1. Stand shoulder-width and reach arms forward comfortably.
2. Sit hips back and down a little and pause in a shallow squat.
3. Stand up through both feet and lower arms.
Finish and reset: Stand up through both feet and lower arms.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep heels down; Track knees over toes
Quality criteria: Keep heels down. Track knees over toes.
Common mistakes and corrections: Control is lost. → Keep heels down. Bend slightly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Track knees over toes.
Prerequisites: Understand the stop signal. Track knees over toes.
Fallback: Bend slightly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/lowrow-v1.png','57bef58dade26190332931a6ec45007ee9b7e5da854b898db0030cb6c415c2f9',2172,724,'inverted row bent knees','2300','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c3c8f2f3-021a-42e5-9221-61fd19a1fac6

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Rudern mit gebeugten Knien an niedriger Stange
Summary: Zugkraft mit Bodenkontakt aufbauen
Purpose: Zugkraft mit Bodenkontakt aufbauen
Setup: Trainer prüft die fest montierte hüfthohe Stange. Darunter mit gebeugten Knien und aufgestellten Füßen im Obergriff hängen, Arme lang.
Starting position: Trainer prüft die fest montierte hüfthohe Stange. Darunter mit gebeugten Knien und aufgestellten Füßen im Obergriff hängen, Arme lang.
Ordered execution: 1. Trainer prüft die fest montierte hüfthohe Stange. Darunter mit gebeugten Knien und aufgestellten Füßen im Obergriff hängen, Arme lang.
2. Bei ruhigem Becken die Brust kontrolliert zur Stange ziehen, beide Füße bleiben fest am Boden.
3. Langsam bis zu langen Armen absenken, Hüfte ablegen und erst dann loslassen.
Finish and reset: Langsam bis zu langen Armen absenken, Hüfte ablegen und erst dann loslassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Stange fest umschließen; Nur unter direkter Aufsicht an geprüfter niedriger Stange
Quality criteria: Stange fest umschließen. Nur unter direkter Aufsicht an geprüfter niedriger Stange.
Common mistakes and corrections: Kontrolle geht verloren. → Stange fest umschließen. Im Stand Schulterblätter zusammenführen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur unter direkter Aufsicht an geprüfter niedriger Stange.
Prerequisites: Stoppsignal verstehen. Nur unter direkter Aufsicht an geprüfter niedriger Stange.
Fallback: Im Stand Schulterblätter zusammenführen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent-knee inverted row at a low bar
Summary: Build pulling strength with feet grounded
Purpose: Build pulling strength with feet grounded
Setup: Coach checks a fixed waist-high horizontal bar. Hang beneath it with bent knees, feet flat, overhand grip and long arms.
Starting position: Coach checks a fixed waist-high horizontal bar. Hang beneath it with bent knees, feet flat, overhand grip and long arms.
Ordered execution: 1. Coach checks a fixed waist-high horizontal bar. Hang beneath it with bent knees, feet flat, overhand grip and long arms.
2. Pull chest smoothly towards the bar with hips steady and both feet firmly grounded.
3. Lower slowly to long arms, sit hips down and only then release.
Finish and reset: Lower slowly to long arms, sit hips down and only then release.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Wrap thumbs around bar; Use only a checked low bar with direct supervision
Quality criteria: Wrap thumbs around bar. Use only a checked low bar with direct supervision.
Common mistakes and corrections: Control is lost. → Wrap thumbs around bar. Squeeze shoulder blades standing.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use only a checked low bar with direct supervision.
Prerequisites: Understand the stop signal. Use only a checked low bar with direct supervision.
Fallback: Squeeze shoulder blades standing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/palms-v1.png','5ee20f76988b5542f6b306351ecf7adb6f9d68ffe2464cb1b4ce653a94b53d79',2172,724,'isometric chest squeeze','1297','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2f486423-7589-4555-a0f6-043961a84431

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Sanfter Handflächendruck
Summary: Leichten Druck dosieren
Purpose: Leichten Druck dosieren
Setup: Locker stehen, Handflächen vor der Brust mit Abstand zueinander halten.
Starting position: Locker stehen, Handflächen vor der Brust mit Abstand zueinander halten.
Ordered execution: 1. Locker stehen, Handflächen vor der Brust mit Abstand zueinander halten.
2. Handflächen zusammenlegen und beim Ausatmen ganz leicht gegeneinander drücken.
3. Druck lösen, Hände trennen und Arme ausschütteln.
Finish and reset: Druck lösen, Hände trennen und Arme ausschütteln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern locker lassen; Weiteratmen und wenig Kraft einsetzen
Quality criteria: Schultern locker lassen. Weiteratmen und wenig Kraft einsetzen.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern locker lassen. Hände nur zusammenführen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Weiteratmen und wenig Kraft einsetzen.
Prerequisites: Stoppsignal verstehen. Weiteratmen und wenig Kraft einsetzen.
Fallback: Hände nur zusammenführen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Gentle palm press
Summary: Control light pressure
Purpose: Control light pressure
Setup: Stand relaxed with palms facing one another a short distance apart in front of the chest.
Starting position: Stand relaxed with palms facing one another a short distance apart in front of the chest.
Ordered execution: 1. Stand relaxed with palms facing one another a short distance apart in front of the chest.
2. Bring palms together and press very lightly while breathing out.
3. Release pressure, separate hands and relax arms.
Finish and reset: Release pressure, separate hands and relax arms.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Relax shoulders; Keep breathing and use little force
Quality criteria: Relax shoulders. Keep breathing and use little force.
Common mistakes and corrections: Control is lost. → Relax shoulders. Just touch palms together.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep breathing and use little force.
Prerequisites: Understand the stop signal. Keep breathing and use little force.
Fallback: Just touch palms together
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/kneelside-v1.png','9bd24297e2cc5ee57ae316c62682128a220f1c83836f620099b56af72c9e3ada',2172,724,'kneeling lat stretch','1346','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f52aa27b-9bd0-4af5-815f-e10a84ea4145

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Seitdehnung im hohen Kniestand
Summary: Seitlichen Rücken entspannen
Purpose: Seitlichen Rücken entspannen
Setup: Auf weicher trockener Fläche aufrecht knien, Knie hüftbreit, Arme locker über Kopf.
Starting position: Auf weicher trockener Fläche aufrecht knien, Knie hüftbreit, Arme locker über Kopf.
Ordered execution: 1. Auf weicher trockener Fläche aufrecht knien, Knie hüftbreit, Arme locker über Kopf.
2. Oberkörper bei ruhiger Hüfte ein wenig nach rechts neigen.
3. Zur Mitte zurückkehren, Arme lösen und links wiederholen.
Finish and reset: Zur Mitte zurückkehren, Arme lösen und links wiederholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Hüfte über den Knien lassen; Nur schmerzfrei knien
Quality criteria: Hüfte über den Knien lassen. Nur schmerzfrei knien.
Common mistakes and corrections: Kontrolle geht verloren. → Hüfte über den Knien lassen. Im Stand mit tiefen Armen arbeiten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur schmerzfrei knien.
Prerequisites: Stoppsignal verstehen. Nur schmerzfrei knien.
Fallback: Im Stand mit tiefen Armen arbeiten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Tall kneeling lat stretch
Summary: Relax the sides of the back
Purpose: Relax the sides of the back
Setup: Kneel tall on soft dry ground, knees hip-width and arms comfortably overhead.
Starting position: Kneel tall on soft dry ground, knees hip-width and arms comfortably overhead.
Ordered execution: 1. Kneel tall on soft dry ground, knees hip-width and arms comfortably overhead.
2. Lean the upper body a little to the right while keeping hips still.
3. Return to centre, lower arms and repeat to the left.
Finish and reset: Return to centre, lower arms and repeat to the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips above knees; Kneel only in comfort
Quality criteria: Keep hips above knees. Kneel only in comfort.
Common mistakes and corrections: Control is lost. → Keep hips above knees. Stand with arms low.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Kneel only in comfort.
Prerequisites: Understand the stop signal. Kneel only in comfort.
Fallback: Stand with arms low
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: Use a front view, adult facing viewer. In frame 2 the athlete leans to her OWN right, towards the LEFT edge of this image. Both knees remain planted. Frame 3 she is upright, arms down.'),
  ('named/foundations/kneetap-v1.png','7a942d76a0b9aec0b7a1ce7b2bd56cb6bef244b715dfa5e577e674fc211e6d25',2172,724,'kneeling plank tap shoulder (male)','3239','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d86d394b-ad01-481b-bf30-fd977a1b1189

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Schultertippen im Kniestütz
Summary: Gewicht im Stütz verlagern
Purpose: Gewicht im Stütz verlagern
Setup: Auf weichem griffigem Boden beide Knie ablegen, Hände unter die Schultern, Körper von Kopf bis Knie lang.
Starting position: Auf weichem griffigem Boden beide Knie ablegen, Hände unter die Schultern, Körper von Kopf bis Knie lang.
Ordered execution: 1. Auf weichem griffigem Boden beide Knie ablegen, Hände unter die Schultern, Körper von Kopf bis Knie lang.
2. Rechte Hand zur linken Schulter führen, beide Knie bleiben am Boden.
3. Hand absetzen, stabil werden und links wiederholen.
Finish and reset: Hand absetzen, stabil werden und links wiederholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Becken ruhig halten; Beide Knie durchgehend am Boden lassen
Quality criteria: Becken ruhig halten. Beide Knie durchgehend am Boden lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Becken ruhig halten. Im Vierfüßler nur eine Hand entlasten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Knie durchgehend am Boden lassen.
Prerequisites: Stoppsignal verstehen. Beide Knie durchgehend am Boden lassen.
Fallback: Im Vierfüßler nur eine Hand entlasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Kneeling plank shoulder taps
Summary: Shift weight in a supported plank
Purpose: Shift weight in a supported plank
Setup: On soft non-slip ground place both knees down, hands under shoulders, body long from head to knees.
Starting position: On soft non-slip ground place both knees down, hands under shoulders, body long from head to knees.
Ordered execution: 1. On soft non-slip ground place both knees down, hands under shoulders, body long from head to knees.
2. Touch left shoulder with right hand while both knees remain on the ground.
3. Replace the hand, steady yourself and repeat on the left.
Finish and reset: Replace the hand, steady yourself and repeat on the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep pelvis level; Keep both knees on the ground throughout
Quality criteria: Keep pelvis level. Keep both knees on the ground throughout.
Common mistakes and corrections: Control is lost. → Keep pelvis level. Lighten one hand on all fours.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both knees on the ground throughout.
Prerequisites: Understand the stop signal. Keep both knees on the ground throughout.
Fallback: Lighten one hand on all fours
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/quadside-v1.png','0666435f86879c0422199005a3cbe3ab535d0ddc5b87976c736ae04a0d0591a4',2172,724,'lying (side) quads stretch','0613','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: dfcfd577-a080-4c9a-b1d3-96c2e24d34c1

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Hüfte / Hips

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Vorderen Oberschenkel in Seitenlage dehnen
Summary: Oberschenkel nach dem Laufen entspannen
Purpose: Oberschenkel nach dem Laufen entspannen
Setup: Auf weicher trockener Fläche auf der linken Seite liegen, Kopf auf dem unteren Arm.
Starting position: Auf weicher trockener Fläche auf der linken Seite liegen, Kopf auf dem unteren Arm.
Ordered execution: 1. Auf weicher trockener Fläche auf der linken Seite liegen, Kopf auf dem unteren Arm.
2. Rechtes Knie beugen und den rechten Knöchel mit der rechten Hand leicht halten, sofern erreichbar.
3. Knöchel loslassen, Bein langsam strecken und Seite wechseln.
Finish and reset: Knöchel loslassen, Bein langsam strecken und Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Knie nah beieinander lassen; Ohne Zug am Fuß arbeiten
Quality criteria: Knie nah beieinander lassen. Ohne Zug am Fuß arbeiten.
Common mistakes and corrections: Kontrolle geht verloren. → Knie nah beieinander lassen. Knie ohne Handkontakt beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Zug am Fuß arbeiten.
Prerequisites: Stoppsignal verstehen. Ohne Zug am Fuß arbeiten.
Fallback: Knie ohne Handkontakt beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Side-lying quad stretch
Summary: Relax thighs after running
Purpose: Relax thighs after running
Setup: Lie on the left side on dry soft ground, head resting on the lower arm.
Starting position: Lie on the left side on dry soft ground, head resting on the lower arm.
Ordered execution: 1. Lie on the left side on dry soft ground, head resting on the lower arm.
2. Bend the right knee and lightly hold the right ankle with the right hand if within reach.
3. Release the ankle, slowly straighten the leg and change sides.
Finish and reset: Release the ankle, slowly straighten the leg and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep knees together; Do not pull on the foot
Quality criteria: Keep knees together. Do not pull on the foot.
Common mistakes and corrections: Control is lost. → Keep knees together. Bend knee without holding it.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not pull on the foot.
Prerequisites: Understand the stop signal. Do not pull on the foot.
Fallback: Bend knee without holding it
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/tricep-v1.png','d537ab61ee72ee05b286246d2f1a2630c5816c1e4f0f5c2fbab157e0c039e768',2172,724,'overhead triceps stretch','0643','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f046a15b-3cdf-40f8-ac97-c59f6eda3142

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Schultern / Shoulders

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Trizeps über Kopf dehnen
Summary: Armrückseite nach dem Stützen entspannen
Purpose: Armrückseite nach dem Stützen entspannen
Setup: Hüftbreit stehen und den rechten Arm bequem nach oben heben.
Starting position: Hüftbreit stehen und den rechten Arm bequem nach oben heben.
Ordered execution: 1. Hüftbreit stehen und den rechten Arm bequem nach oben heben.
2. Rechten Ellenbogen beugen, Hand hinter den Kopf führen und mit der linken Hand den Oberarm leicht stützen.
3. Linke Hand lösen, rechten Arm senken und Seite wechseln.
Finish and reset: Linke Hand lösen, rechten Arm senken und Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kopf aufrecht lassen; Ellenbogen nicht nach unten ziehen
Quality criteria: Kopf aufrecht lassen. Ellenbogen nicht nach unten ziehen.
Common mistakes and corrections: Kontrolle geht verloren. → Kopf aufrecht lassen. Arm nur locker beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ellenbogen nicht nach unten ziehen.
Prerequisites: Stoppsignal verstehen. Ellenbogen nicht nach unten ziehen.
Fallback: Arm nur locker beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhead triceps stretch
Summary: Relax back of arm after support work
Purpose: Relax back of arm after support work
Setup: Stand hip-width and raise right arm comfortably overhead.
Starting position: Stand hip-width and raise right arm comfortably overhead.
Ordered execution: 1. Stand hip-width and raise right arm comfortably overhead.
2. Bend right elbow with hand behind head and lightly support the upper arm with the left hand.
3. Release the left hand, lower right arm and switch sides.
Finish and reset: Release the left hand, lower right arm and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep head upright; Do not pull the elbow down
Quality criteria: Keep head upright. Do not pull the elbow down.
Common mistakes and corrections: Control is lost. → Keep head upright. Bend the arm without support.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not pull the elbow down.
Prerequisites: Understand the stop signal. Do not pull the elbow down.
Fallback: Bend the arm without support
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/updown-v1.png','7ec1f6ea9cff5fcd268d17766c2a9e4bdb2c4e553c226e02aa6003dafb5d88cb',2172,724,'power point plank','3665','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b7c27976-7d76-4be3-b258-5cfa6d2fea75

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Core / Core, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Stützwechsel Hand und Unterarm
Summary: Schultergürtel beim Wechsel stabilisieren
Purpose: Schultergürtel beim Wechsel stabilisieren
Setup: Auf griffiger weicher Fläche in den hohen Stütz gehen, Füße etwas breiter als die Hüfte.
Starting position: Auf griffiger weicher Fläche in den hohen Stütz gehen, Füße etwas breiter als die Hüfte.
Ordered execution: 1. Auf griffiger weicher Fläche in den hohen Stütz gehen, Füße etwas breiter als die Hüfte.
2. Erst rechts, dann links auf den Unterarm absenken, Ellenbogen unter den Schultern.
3. Nacheinander auf die Hände hochdrücken und beim nächsten Versuch links beginnen.
Finish and reset: Nacheinander auf die Hände hochdrücken und beim nächsten Versuch links beginnen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Becken ruhig halten; Nicht auf die Ellenbogen fallen
Quality criteria: Becken ruhig halten. Nicht auf die Ellenbogen fallen.
Common mistakes and corrections: Kontrolle geht verloren. → Becken ruhig halten. Mit abgelegten Knien üben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nicht auf die Ellenbogen fallen.
Prerequisites: Stoppsignal verstehen. Nicht auf die Ellenbogen fallen.
Fallback: Mit abgelegten Knien üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Plank up-down
Summary: Steady the shoulders during transitions
Purpose: Steady the shoulders during transitions
Setup: On a soft non-slip surface start in a high plank with feet slightly wider than hips.
Starting position: On a soft non-slip surface start in a high plank with feet slightly wider than hips.
Ordered execution: 1. On a soft non-slip surface start in a high plank with feet slightly wider than hips.
2. Lower onto right then left forearm, elbows beneath shoulders.
3. Press back onto hands one at a time and lead with the left next time.
Finish and reset: Press back onto hands one at a time and lead with the left next time.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips still; Do not drop onto elbows
Quality criteria: Keep hips still. Do not drop onto elbows.
Common mistakes and corrections: Control is lost. → Keep hips still. Practise with knees down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not drop onto elbows.
Prerequisites: Understand the stop signal. Do not drop onto elbows.
Fallback: Practise with knees down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/quick-v1.png','56801422ddbcc3fa606505aef36daf1f9e7da023df0f5ac49c6b6531ca5bb7a0',2172,724,'quick feet v. 2','3552','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6032c83b-275d-4566-8f8c-65e3d0320ef3

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Sprunggelenke / Füße / Ankles / Feet, secondary: Waden / Calves, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Agilität / Richtungswechsel / Agility, Laufen / Run

German exercise reference
Name: Schnelle Füße am Platz
Summary: Kurze Bodenkontakte üben
Purpose: Kurze Bodenkontakte üben
Setup: Auf fester ebener Fläche mit Abstand locker stehen, Knie leicht beugen.
Starting position: Auf fester ebener Fläche mit Abstand locker stehen, Knie leicht beugen.
Ordered execution: 1. Auf fester ebener Fläche mit Abstand locker stehen, Knie leicht beugen.
2. Abwechselnd einen Fuß knapp anheben und leise am selben Platz absetzen.
3. Schritte verlangsamen und auf beiden Füßen stehen bleiben.
Finish and reset: Schritte verlangsamen und auf beiden Füßen stehen bleiben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kleine Schritte; Ohne Hüpfen am Platz bleiben
Quality criteria: Kleine Schritte. Ohne Hüpfen am Platz bleiben.
Common mistakes and corrections: Kontrolle geht verloren. → Kleine Schritte. Langsam marschieren.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Hüpfen am Platz bleiben.
Prerequisites: Stoppsignal verstehen. Ohne Hüpfen am Platz bleiben.
Fallback: Langsam marschieren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Quick feet on the spot
Summary: Practise short ground contacts
Purpose: Practise short ground contacts
Setup: Stand with room around you on level firm ground, knees soft.
Starting position: Stand with room around you on level firm ground, knees soft.
Ordered execution: 1. Stand with room around you on level firm ground, knees soft.
2. Alternately lift one foot just off the ground and step quietly in place.
3. Slow down and stop with both feet grounded.
Finish and reset: Slow down and stop with both feet grounded.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Take small steps; Stay in place without jumping
Quality criteria: Take small steps. Stay in place without jumping.
Common mistakes and corrections: Control is lost. → Take small steps. March slowly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Stay in place without jumping.
Prerequisites: Understand the stop signal. Stay in place without jumping.
Fallback: March slowly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/figurefour-v1.png','ca8dae788c50fa42d606e4ec07b1707d7fc615d1757d6df9e77be347e49e80e4',2172,724,'seated glute stretch','1424','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8ca671c6-7fbb-4eef-8669-a9671008768d

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Hüfte / Hips

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Sitzende Viererdehnung
Summary: Gesäß nach Laufbelastung entspannen
Purpose: Gesäß nach Laufbelastung entspannen
Setup: Auf trockenem Boden mit angewinkelten Knien sitzen und Hände hinter dem Körper abstützen.
Starting position: Auf trockenem Boden mit angewinkelten Knien sitzen und Hände hinter dem Körper abstützen.
Ordered execution: 1. Auf trockenem Boden mit angewinkelten Knien sitzen und Hände hinter dem Körper abstützen.
2. Rechten Knöchel oberhalb des linken Knies auf den Oberschenkel legen, linken Fuß am Boden lassen.
3. Rechten Fuß wieder abstellen und die Seite wechseln.
Finish and reset: Rechten Fuß wieder abstellen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Rücken lang lassen; Nicht auf das Knie drücken
Quality criteria: Rücken lang lassen. Nicht auf das Knie drücken.
Common mistakes and corrections: Kontrolle geht verloren. → Rücken lang lassen. Standfuß weiter nach vorn schieben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nicht auf das Knie drücken.
Prerequisites: Stoppsignal verstehen. Nicht auf das Knie drücken.
Fallback: Standfuß weiter nach vorn schieben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated figure four
Summary: Relax glutes after running
Purpose: Relax glutes after running
Setup: Sit on dry ground with knees bent and hands supporting you from behind.
Starting position: Sit on dry ground with knees bent and hands supporting you from behind.
Ordered execution: 1. Sit on dry ground with knees bent and hands supporting you from behind.
2. Rest right ankle on the left thigh above the knee while left foot stays grounded.
3. Set right foot down and change sides.
Finish and reset: Set right foot down and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep spine long; Do not press on the knee
Quality criteria: Keep spine long. Do not press on the knee.
Common mistakes and corrections: Control is lost. → Keep spine long. Slide supporting foot further forward.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not press on the knee.
Prerequisites: Understand the stop signal. Do not press on the knee.
Fallback: Slide supporting foot further forward
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/innerleg-v1.png','e00ff95bc49b0f617ec8f9c05ee767a8ea8fcfad50b892c1d98d21a66a70e56d',2172,724,'side lying hip adduction (male)','3667','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0ae83d8a-dd59-4394-bd4c-3d810d873dd9

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Adduktoren / Adductors, secondary: Core / Core, secondary: Hüfte / Hips

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Unteres Bein in Seitenlage anheben
Summary: Innenschenkel kontrolliert ansteuern
Purpose: Innenschenkel kontrolliert ansteuern
Setup: Auf weicher Fläche links liegen, Kopf abstützen, rechtes Bein beugen und rechten Fuß vor das linke Knie stellen.
Starting position: Auf weicher Fläche links liegen, Kopf abstützen, rechtes Bein beugen und rechten Fuß vor das linke Knie stellen.
Ordered execution: 1. Auf weicher Fläche links liegen, Kopf abstützen, rechtes Bein beugen und rechten Fuß vor das linke Knie stellen.
2. Das lange linke Bein wenige Zentimeter vom Boden heben, Becken ruhig halten.
3. Linkes Bein langsam ablegen und Seite wechseln.
Finish and reset: Linkes Bein langsam ablegen und Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Fußspitze nach vorn richten; Oberkörper stabil liegen lassen
Quality criteria: Fußspitze nach vorn richten. Oberkörper stabil liegen lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Fußspitze nach vorn richten. Unteres Bein nur leicht entlasten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Oberkörper stabil liegen lassen.
Prerequisites: Stoppsignal verstehen. Oberkörper stabil liegen lassen.
Fallback: Unteres Bein nur leicht entlasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Side-lying lower leg lift
Summary: Control the inner thigh
Purpose: Control the inner thigh
Setup: Lie on the left side on soft ground with head supported, bend right leg and plant right foot in front of left knee.
Starting position: Lie on the left side on soft ground with head supported, bend right leg and plant right foot in front of left knee.
Ordered execution: 1. Lie on the left side on soft ground with head supported, bend right leg and plant right foot in front of left knee.
2. Lift the straight lower left leg a few centimetres while keeping hips still.
3. Lower left leg slowly and switch sides.
Finish and reset: Lower left leg slowly and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Point toes forward; Keep torso stable
Quality criteria: Point toes forward. Keep torso stable.
Common mistakes and corrections: Control is lost. → Point toes forward. Just lighten the lower leg.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep torso stable.
Prerequisites: Understand the stop signal. Keep torso stable.
Fallback: Just lighten the lower leg
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/pelvis-v1.png','6050379d1f92dd9ea6c4f2bee38a3e50460b6898459d6a39bde2c7040a424353',2172,724,'standing pelvic tilt','1364','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 838e017e-31d2-4fef-99ca-138ecf47c2f3

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Hüfte / Hips, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Rumpf stabilisieren / Brace, Mobilisieren / Mobility

German exercise reference
Name: Becken kippen im Stand
Summary: Beckenposition wahrnehmen
Purpose: Beckenposition wahrnehmen
Setup: Seitlich zum Trainer stehen, Knie weich und Hände an der Hüfte.
Starting position: Seitlich zum Trainer stehen, Knie weich und Hände an der Hüfte.
Ordered execution: 1. Seitlich zum Trainer stehen, Knie weich und Hände an der Hüfte.
2. Beim Ausatmen das Becken leicht nach hinten kippen, ohne in die Hocke zu gehen.
3. Das Becken langsam in die neutrale Ausgangslage zurückführen.
Finish and reset: Das Becken langsam in die neutrale Ausgangslage zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Brustkorb ruhig halten; Kleine Bewegung ohne Hohlkreuz
Quality criteria: Brustkorb ruhig halten. Kleine Bewegung ohne Hohlkreuz.
Common mistakes and corrections: Kontrolle geht verloren. → Brustkorb ruhig halten. Nur die neutrale Haltung finden.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Kleine Bewegung ohne Hohlkreuz.
Prerequisites: Stoppsignal verstehen. Kleine Bewegung ohne Hohlkreuz.
Fallback: Nur die neutrale Haltung finden
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing pelvic tilt
Summary: Sense pelvic position
Purpose: Sense pelvic position
Setup: Stand side-on to the coach with knees soft and hands on hips.
Starting position: Stand side-on to the coach with knees soft and hands on hips.
Ordered execution: 1. Stand side-on to the coach with knees soft and hands on hips.
2. Exhale and tuck the pelvis under slightly without squatting.
3. Slowly return the pelvis to the neutral starting position.
Finish and reset: Slowly return the pelvis to the neutral starting position.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest quiet; Use a small motion without arching
Quality criteria: Keep the chest quiet. Use a small motion without arching.
Common mistakes and corrections: Control is lost. → Keep the chest quiet. Find neutral standing posture.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a small motion without arching.
Prerequisites: Understand the stop signal. Use a small motion without arching.
Fallback: Find neutral standing posture
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/curlleg-v1.png','a46438db34757ba3dabc6e51de437c9a8199823f3cae50e417b8dc0c0bf2bd0a',2172,724,'standing single leg curl','0795','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a06a9a54-354f-4821-9922-f60c97575839

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Ferse anheben im Einbeinstand
Summary: Gleichgewicht mit gebeugtem Spielbein halten
Purpose: Gleichgewicht mit gebeugtem Spielbein halten
Setup: Hüftbreit mit Händen an der Hüfte stehen, Platz nach hinten lassen.
Starting position: Hüftbreit mit Händen an der Hüfte stehen, Platz nach hinten lassen.
Ordered execution: 1. Hüftbreit mit Händen an der Hüfte stehen, Platz nach hinten lassen.
2. Gewicht links halten und die rechte Ferse langsam Richtung Gesäß führen.
3. Rechten Fuß kontrolliert abstellen und die Seite wechseln.
Finish and reset: Rechten Fuß kontrolliert abstellen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Knie nebeneinander halten; Standknie locker lassen
Quality criteria: Knie nebeneinander halten. Standknie locker lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Knie nebeneinander halten. Nur die Ferse lösen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Standknie locker lassen.
Prerequisites: Stoppsignal verstehen. Standknie locker lassen.
Fallback: Nur die Ferse lösen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing single-leg hamstring curl
Summary: Balance while bending one knee
Purpose: Balance while bending one knee
Setup: Stand hip-width with hands on hips and clear space behind.
Starting position: Stand hip-width with hands on hips and clear space behind.
Ordered execution: 1. Stand hip-width with hands on hips and clear space behind.
2. Balance on the left foot and slowly bend the right knee to lift the heel towards the buttocks.
3. Lower the right foot under control and change sides.
Finish and reset: Lower the right foot under control and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep knees together; Keep the supporting knee soft
Quality criteria: Keep knees together. Keep the supporting knee soft.
Common mistakes and corrections: Control is lost. → Keep knees together. Just lift the heel.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep the supporting knee soft.
Prerequisites: Understand the stop signal. Keep the supporting knee soft.
Fallback: Just lift the heel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/backreach-v1.png','6201680aab02501aff4478f675ae9f8a74676e34c6cde8966b55384d1a9094e0',2172,724,'upper back stretch','1365','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 13242d75-c5da-4f3d-8266-cb4ed50e8f53

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Schultern / Shoulders

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Oberen Rücken lang machen
Summary: Schulterblätter nach dem Ziehen entspannen
Purpose: Schulterblätter nach dem Ziehen entspannen
Setup: Aufrecht mit weichen Knien stehen, Hände vor der Brust locker verschränken.
Starting position: Aufrecht mit weichen Knien stehen, Hände vor der Brust locker verschränken.
Ordered execution: 1. Aufrecht mit weichen Knien stehen, Hände vor der Brust locker verschränken.
2. Hände nach vorn schieben und den oberen Rücken sanft runden.
3. Arme lösen und wieder aufrecht stehen.
Finish and reset: Arme lösen und wieder aufrecht stehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern tief lassen; Kopf locker über dem Brustkorb halten
Quality criteria: Schultern tief lassen. Kopf locker über dem Brustkorb halten.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern tief lassen. Hände unverschränkt vorführen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Kopf locker über dem Brustkorb halten.
Prerequisites: Stoppsignal verstehen. Kopf locker über dem Brustkorb halten.
Fallback: Hände unverschränkt vorführen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing upper back reach
Summary: Relax shoulder blades after pulling
Purpose: Relax shoulder blades after pulling
Setup: Stand upright with soft knees and fingers loosely interlaced at chest height.
Starting position: Stand upright with soft knees and fingers loosely interlaced at chest height.
Ordered execution: 1. Stand upright with soft knees and fingers loosely interlaced at chest height.
2. Reach hands forward and gently round the upper back.
3. Release arms and return upright.
Finish and reset: Release arms and return upright.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders low; Keep head relaxed over the chest
Quality criteria: Keep shoulders low. Keep head relaxed over the chest.
Common mistakes and corrections: Control is lost. → Keep shoulders low. Reach with hands apart.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep head relaxed over the chest.
Prerequisites: Understand the stop signal. Keep head relaxed over the chest.
Fallback: Reach with hands apart
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/foundations/rotate-v1.png','7d5f0fba242792efb1b5e659f954c52742bb274bfdb3f60ef32caf0d429f7c82',2172,724,'world greatest stretch','1604','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1aee8ca5-5441-4a91-835d-32901b2a1b85

Category and type: mobility; mobility

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Hüfte / Hips, secondary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Ausfallschritt / Lunge, Rotieren / Rotate

German exercise reference
Name: Tiefer Ausfallschritt mit Brustkorbdrehung
Summary: Hüfte und Brustwirbelsäule mobilisieren
Purpose: Hüfte und Brustwirbelsäule mobilisieren
Setup: Auf griffigem Boden rechten Fuß vorn in den Ausfallschritt stellen, beide Hände innen neben dem Fuß abstützen.
Starting position: Auf griffigem Boden rechten Fuß vorn in den Ausfallschritt stellen, beide Hände innen neben dem Fuß abstützen.
Ordered execution: 1. Auf griffigem Boden rechten Fuß vorn in den Ausfallschritt stellen, beide Hände innen neben dem Fuß abstützen.
2. Linke Hand am Boden lassen, Brustkorb nach rechts öffnen und rechten Arm bequem anheben.
3. Rechte Hand zurücksetzen, aufrichten und Seite wechseln.
Finish and reset: Rechte Hand zurücksetzen, aufrichten und Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Vorderes Knie über dem Fuß ausrichten; Drehung nur im gut kontrollierten Bereich
Quality criteria: Vorderes Knie über dem Fuß ausrichten. Drehung nur im gut kontrollierten Bereich.
Common mistakes and corrections: Kontrolle geht verloren. → Vorderes Knie über dem Fuß ausrichten. Kürzerer Ausfallschritt mit Händen am Oberschenkel.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Drehung nur im gut kontrollierten Bereich.
Prerequisites: Stoppsignal verstehen. Drehung nur im gut kontrollierten Bereich.
Fallback: Kürzerer Ausfallschritt mit Händen am Oberschenkel
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Low lunge with thoracic rotation
Summary: Mobilise hips and upper back
Purpose: Mobilise hips and upper back
Setup: On firm non-slip ground lunge with right foot forward and place both hands on the ground inside that foot.
Starting position: On firm non-slip ground lunge with right foot forward and place both hands on the ground inside that foot.
Ordered execution: 1. On firm non-slip ground lunge with right foot forward and place both hands on the ground inside that foot.
2. Keep left hand down, turn chest to the right and lift right arm comfortably.
3. Return right hand, rise and switch sides.
Finish and reset: Return right hand, rise and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track front knee over foot; Rotate only through a controlled range
Quality criteria: Track front knee over foot. Rotate only through a controlled range.
Common mistakes and corrections: Control is lost. → Track front knee over foot. Short lunge with hands on thigh.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Rotate only through a controlled range.
Prerequisites: Understand the stop signal. Rotate only through a controlled range.
Fallback: Short lunge with hands on thigh
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: In frames 1 and 3, from the front, show the front shoe to the LEFT of BOTH hands. Left to right across the ground line: shoe, hand, hand. Both hands grouped together on the same side of the shoe. In frame 2, the front shoe stays on the left of the picture, with the arm above that shoe raised and the far hand still on the ground, straight back leg stretching behind.')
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
INSERT INTO schema_migrations(version,name) VALUES (100,'outdoor_foundations');
