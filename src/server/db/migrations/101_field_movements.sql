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
  ('wallpress','1355','one arm against wall','011245a5a57ef4c0230dfcb1a27ce81a4117721f42ad82264cd109b684c07c9f',6,'main','skill','balance-agility','balance,coordination','push,brace','shoulders,core,chest','alternating','sagittal',1,'wall','low','low'),
  ('sideleg','1427','straight leg outer hip abductor','56b69b9360c9d3b5bd24a7c9f2a06b1dbc8bf02986a483dcb3d5ae211fea7cd2',6,'main','strength','strength','strength,coordination','brace','glutes,hips,core','alternating','frontal',4,'','low','low'),
  ('boxreach','1548','chair leg extended stretch','0c599be91061013a47d219ee3e178be4ad6bd5de4803aa84a19af7373d9deeba',6,'cooldown','mobility','cooldown','mobility,recovery','stretch,hinge','hamstrings,hips','alternating','sagittal',1,'box','low','low'),
  ('backtilt','3147','pelvic tilt','aa7c7600ef80140728a80f971a1c436fd87c968961b0a360d084c27f1ed8b68f',6,'warmup','mobility','mobility','mobility,coordination','mobility,brace','core,hips,lower-back','bilateral','sagittal',4,'','low','low'),
  ('wideseat','1587','seated wide angle pose sequence','24ba233f2689c234792421a04e116a63ac272f041c1f7c55fe92ec483f91b443',6,'cooldown','mobility','cooldown','mobility,recovery','stretch','adductors,hips,hamstrings','bilateral','sagittal',4,'','low','low'),
  ('sidereach','3213','side-to-side toe touch (male)','8f903bd717d1833527624be02545ef37dc6137c0bd891b3ee302c4e76ee012a2',6,'warmup','drill','warmup','coordination,mobility','mobility,balance','obliques,hips,shoulders','alternating','frontal',4,'','low','low'),
  ('seatedturn','2329','spine twist','b6c86ee3cfbe17a354b24efb7fdc86ed4b24f3d4cb9a3344a84ebbb4fad00993',8,'warmup','mobility','mobility','mobility,coordination','rotate,brace','upper-back,obliques,core','alternating','transverse',4,'','low','low'),
  ('runner','1585','runners stretch','2b9210864e9469a0bbd635a1fc2344efaf17e423c0aff6df9917654d24a12d84',8,'cooldown','mobility','cooldown','mobility,recovery','stretch,lunge','calves,hips,hip-flexors','alternating','sagittal',4,'','low','low'),
  ('neck','1403','neck side stretch','e164d3b52e7c6d757893e68f9c630e333c9e3db82ba7bf4f8130126e49e3ed95',8,'cooldown','mobility','cooldown','mobility,recovery','mobility','neck,shoulders','alternating','frontal',4,'','low','low'),
  ('wristdown','0721','side wrist pull stretch','5bc2ab48182e95a24c0cac9b4aeac760b82ea70eb0b75d07fe15fbd0e1fd4a51',8,'cooldown','mobility','cooldown','mobility,recovery','stretch','forearms-grip','alternating','sagittal',4,'','low','low'),
  ('kneewalk','3655','walking high knees lunge','b4e458177f11b4554c0bddbd6d9bfa22b4c56ecd56960e4a579f0bb428c2d486',10,'main','skill','balance-agility','coordination,balance','lunge,balance,walk','quadriceps,glutes,ankles-feet','locomotion','sagittal',2,'','low','low'),
  ('wind','0858','wind sprints','4bdaa9f74a7b1a294a551ba7e063aae6b9ce66980b6d7fde5715caf9b90e840d',12,'main','endurance','running','endurance,coordination','run','hamstrings,glutes,calves','locomotion','sagittal',2,'','moderate','medium'),
  ('star','3223','star jump (male)','ca45781b5de2906018bff52908835a1df2bc7df2f47a4be08ee28d7a96fdb74b',10,'main','skill','balance-agility','coordination,balance','jump,land','quadriceps,glutes,ankles-feet','bilateral','frontal',2,'','moderate','medium'),
  ('narrow','2398','close-grip push-up (on knees)','f5657bd0eaf52a6a841491f9fcd1bafff2057dfcfe8b326da3f46fdaf82cb32d',10,'main','strength','strength','strength,coordination','push,brace','triceps,chest,core','bilateral','sagittal',4,'','low','low'),
  ('plankturn','0464','front plank with twist','0fbbb5f7dea790222ed3acb5f0f8a5a80866c0fbd312b73287cac051d469c1c4',12,'main','strength','core','coordination,strength','brace,rotate','core,obliques,shoulders','alternating','transverse',4,'','low','medium'),
  ('floorcurl','0274','crunch floor','782a4a090e95850dfe50bd3487eb07f408e6ec64c142b9b4879ba008276d5b11',10,'main','strength','core','strength,coordination','brace','abs,core','bilateral','sagittal',4,'','low','low'),
  ('boxleg','0689','seated leg raise','decfe774f025fe02f8b6a423dbb5d00872ddd5e57fe8c68d5d2665182c4834af',10,'main','strength','core','strength,coordination','brace','hip-flexors,quadriceps,core','bilateral','sagittal',1,'box','low','medium'),
  ('cycle','0003','air bike','e1f8300bb10619e1ad5270426fb879125363f308e454d8b95e3a3629397397ac',12,'main','strength','core','coordination,strength_endurance','brace,rotate','obliques,abs,hip-flexors','alternating','transverse',4,'','low','medium'),
  ('sidebridge','1774','side bridge hip abduction','ba03de1773d792ccf08ed7913ec0be649d7fbc849df351c0e0df8ed3e6442501',14,'main','strength','core','strength,balance','balance,brace','obliques,glutes,shoulders','alternating','frontal',2,'','low','medium'),
  ('pushclimb','3638','push to run','4bc75bb89c8598a17c85a85c2cfb1fc082b6a3a5b9abc04127f8b6171b162bee',14,'main','strength','strength','strength_endurance,coordination','push,brace,run','chest,triceps,core','alternating','sagittal',2,'','moderate','medium'),
  ('bandsquat','1004','band squat','a375f2bdadcb298b4164d16a9a8e9d2f80d71b11aca4a7fdbb0a417489da6829',12,'main','strength','strength','strength,coordination','squat,brace','glutes,quadriceps,hips','bilateral','sagittal',1,'resistance-band','low','medium'),
  ('bandbridge','1408','band hip lift','d1197f97275913d01bf2ae2ee9deca5f0c08512318d3103e6de9e7fafab5fffb',12,'main','strength','strength','strength,coordination','hinge,brace','glutes,hamstrings,core','bilateral','sagittal',1,'resistance-band','low','medium'),
  ('bandseat','3006','resistance band seated hip abduction','3c1d5f3a575ad2134d02e9e8f656a889ccef038f61cb64edcb7caf1b80dcd682',10,'main','strength','strength','strength,coordination','brace','glutes,hips','bilateral','frontal',1,'resistance-band','low','medium'),
  ('widepull','1367','wide grip pull-up','dea1ccdccbab76606ad154725f2196db9934541dc1e2fd2a74c885a30cb71444',16,'main','strength','strength','strength,ocr_technique','pull,hang,brace','lats,upper-back,forearms-grip','bilateral','frontal',1,'pullup-bar','low','medium')
) p(code,source_id,original,digest,age,phase,kind,category,goals,patterns,regions,laterality,plane,capacity,material,impact,risk)
JOIN raw_imports e ON p.original=e.canonical_name
JOIN exercise_environment_reviews env ON env.exercise_id=e.id AND ((env.review_status='catalog' AND env.reviewed_by IS NULL) OR (p.material='resistance-band' AND env.review_status='approved'))
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||instructions,'' ORDER BY locale)) AS digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=e.id AND t.digest=p.digest
WHERE EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
  AND r.source_url='https://github.com/hasaneyldrm/exercises-dataset#'||p.source_id)
  AND (p.code<>'bandseat' OR EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key='box' AND NOT eq.archived))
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
  ('wallpress','de','Einarmiger Wanddruck im Stand','Druck im Stütz dosieren','Nah vor einer festen Wand stehen, rechte Hand auf Schulterhöhe flach anlegen.','Bei langen Armen das Gewicht leicht zur rechten Hand verlagern und sanft gegen die Wand drücken.','Aufrichten, Hand lösen und links wiederholen.','Füße fest aufstellen','Nur wenig vorlehnen und weiteratmen','Beide Hände anlegen','Einen Atemzug ruhig halten'),
  ('wallpress','en','Single-arm wall press hold','Control pressure through one hand','Stand close to a solid wall, right palm flat at shoulder height.','Keep the right arm long, shift slightly towards the hand and press gently into the wall.','Stand tall, release the hand and repeat on the left.','Plant both feet','Lean only slightly and keep breathing','Use both hands','Hold for one easy breath'),
  ('sideleg','de','Oberes Bein in Seitenlage heben','Hüfte seitlich stabilisieren','Auf trockenem weichem Boden auf der Seite liegen, Kopf auf dem unteren Arm, beide Beine lang übereinander.','Oberes Bein ein kleines Stück anheben, unteres Bein bleibt am Boden.','Beine wieder aufeinanderlegen und Seite wechseln.','Zehenspitzen nach vorn richten','Becken nicht nach hinten rollen','Oberes Bein nur entlasten','Kurz in geringer Höhe halten'),
  ('sideleg','en','Side-lying upper leg raise','Steady the side of the hip','Lie on one side on soft dry ground, head on the lower arm, both straight legs stacked.','Raise only the upper leg a little while the lower leg stays on the ground.','Stack the legs again and change sides.','Keep toes facing forward','Avoid rolling the pelvis back','Just lighten the upper leg','Pause briefly at low height'),
  ('boxreach','de','Beinrückseite im Sitz auf der Box','Nach dem Laufen zur Ruhe kommen','Auf einer festen niedrigen Box sitzen, beide Füße ganz am Boden, Hände auf den Oberschenkeln.','Eine Ferse vorn aufsetzen, Zehen heben und den langen Oberkörper aus der Hüfte leicht nach vorn neigen.','Aufrichten, Fuß zurückstellen und Seite wechseln.','Knie weich lassen','Nur eine kippsichere Box mit sicherem Bodenkontakt verwenden','Aufrecht bleiben und eine Ferse vorstrecken','In leichter Neigung ruhig ausatmen'),
  ('boxreach','en','Seated hamstring reach on a low box','Unwind after running','Sit on a solid low exercise box with both feet flat on the ground and hands on thighs.','Extend one heel forward on the ground, toes up, and lean slightly from the hips with a long back.','Sit tall, return the foot and change sides.','Keep knee soft','Use only a stable low box that allows full foot contact','Stay upright and extend one heel','Exhale in a slight hinge'),
  ('backtilt','de','Becken kippen in Rückenlage','Kleine Beckenbewegungen wahrnehmen','Auf weicher trockener Fläche auf dem Rücken liegen, Knie gebeugt, Füße aufgestellt, Arme am Boden.','Beim Ausatmen das Becken leicht kippen und den unteren Rücken dem Boden annähern.','Beim Einatmen in die entspannte Ausgangslage zurückkehren.','Kopf ablegen','Gesäß bleibt auf dem Boden','Nur den Atem beobachten','Kippen und Lösen gleichmäßig verbinden'),
  ('backtilt','en','Supine pelvic tilt','Feel small pelvic movements','Lie on the back on dry soft ground, knees bent, feet flat and arms on the ground.','Exhale and tilt pelvis slightly so the lower back moves closer to the ground.','Inhale and return to the relaxed starting position.','Rest the head','Keep buttocks on the ground throughout','Just notice breathing','Link tilt and release smoothly'),
  ('wideseat','de','Kleine Vorneigung im Grätschsitz','Innenschenkel entspannen','Auf trockenem Gras aufrecht sitzen, Beine bequem öffnen und Knie leicht beugen.','Hände vor dem Körper ablegen und den Oberkörper aus der Hüfte ein wenig nach vorn neigen.','Wieder aufrichten und Beine locker zusammenführen.','Rücken lang lassen','Ohne Druck und ohne Wippen arbeiten','Enger sitzen und aufrecht bleiben','In kleiner Neigung ausatmen'),
  ('wideseat','en','Shallow seated straddle reach','Relax inner thighs','Sit tall on dry grass with legs comfortably apart and knees slightly bent.','Rest hands on the ground in front and lean forward a little from the hips.','Sit tall again and gently bring legs together.','Keep spine long','Avoid forcing or bouncing','Sit narrower and stay tall','Exhale during a small lean'),
  ('sidereach','de','Seitliches Greifen zum Knie','Rechts und links unterscheiden','Mit viel seitlichem Platz breit stehen und beide Arme seitlich öffnen.','Rechte Hand zum rechten Knie führen, linke Hand bleibt seitlich ausgestreckt, beide Füße am Boden.','Zur Mitte zurückkehren und zur anderen Seite greifen.','Blick nach vorn','Nur leicht neigen und nicht bis zum Fuß greifen','Nur den Oberschenkel berühren','Auf Zuruf die Seite wählen'),
  ('sidereach','en','Alternating side reach to knee','Distinguish left and right','Stand wide with clear space on each side and arms open sideways.','Reach right hand towards right knee with left arm out to the side and both feet planted.','Return to centre and reach to the other side.','Look forward','Lean slightly without reaching for the foot','Touch only the thigh','Choose the side on a call'),
  ('seatedturn','de','Brustkorb drehen im Sitz','Oberkörper unabhängig vom Becken drehen','Auf trockenem Boden mit aufgestellten Füßen sitzen, Arme locker vor der Brust kreuzen.','Brustkorb leicht zu einer Seite drehen, Knie zeigen weiter nach vorn.','Zur Mitte zurückkommen und zur anderen Seite drehen.','Aufrecht sitzen','Beide Füße und Sitzbeinhöcker am Boden lassen','Kleine Drehung im Stand','Beim Drehen ruhig ausatmen'),
  ('seatedturn','en','Seated chest turn','Turn the chest independently of the pelvis','Sit tall on dry ground, knees bent, feet flat and arms loosely crossed on the chest.','Turn the chest slightly to one side with knees pointing forwards.','Return to centre and turn to the other side.','Sit tall','Keep both feet and sitting bones grounded','Small turn standing','Exhale with the turn'),
  ('runner','de','Läuferdehnung im Schrittstand','Wade nach dem Laufen entspannen','Auf ebenem griffigem Boden einen Fuß nach vorn stellen, beide Füße zeigen vorwärts.','Vorderes Knie leicht beugen, Hände am vorderen Oberschenkel ablegen und hintere Ferse am Boden lassen.','Aufrichten, Füße zusammenführen und Seite wechseln.','Schritt bei Bedarf verkürzen','Vorderes Knie folgt der Fußrichtung','Kleiner Schritt ohne Vorneigung','Ruhig in der Position atmen'),
  ('runner','en','Runner stretch in split stance','Relax the calf after running','On level non-slip ground step one foot forward with both feet pointing ahead.','Bend front knee slightly, rest hands on front thigh and keep rear heel on the ground.','Stand tall, step together and change sides.','Shorten stride as needed','Track front knee over the foot','Short step without leaning','Take an easy breath in position'),
  ('neck','de','Kopf sanft zur Seite neigen','Schultern und Nacken entspannen','Aufrecht stehen, Schultern locker und Hände seitlich am Körper lassen.','Ein Ohr ein kleines Stück zur gleichseitigen Schulter neigen, Blick bleibt vorn.','Langsam aufrichten und zur Gegenseite neigen.','Schultern tief lassen','Keine Hand am Kopf und kein Kreisen','Nur die Schultern entspannen','Beim Neigen langsam ausatmen'),
  ('neck','en','Gentle head tilt','Relax neck and shoulders','Stand tall with relaxed shoulders and hands by the sides.','Tilt one ear slightly towards the same shoulder while looking ahead.','Slowly return upright and tilt to the opposite side.','Keep shoulders low','No hands on head or neck circles','Simply relax shoulders','Exhale slowly with the tilt'),
  ('wristdown','de','Handrücken nach dem Greifen dehnen','Unterarm nach Griffarbeit lockern','Aufrecht stehen und einen Arm locker schräg nach vorn strecken, Handfläche nach unten.','Finger entspannt zum Boden zeigen lassen und mit der freien Hand den Handrücken leicht berühren.','Hand lösen, Handgelenk gerade stellen und wechseln.','Ellenbogen locker lassen','Nicht an Fingern oder Hand ziehen','Finger ohne Berührung sinken lassen','Beim Lösen langsam ausatmen'),
  ('wristdown','en','Wrist extensor release after gripping','Relax forearm after grip work','Stand tall and extend one arm slightly forward, palm down.','Let fingers point towards the ground and lightly touch the back of the hand with the free hand.','Release, straighten wrist and switch sides.','Keep elbow soft','Do not pull the fingers or hand','Let fingers drop without contact','Exhale slowly on release'),
  ('kneewalk','de','Ausfallschritte mit Kniehub','Einbeinstand und Schritt verbinden','In einer eigenen freien Bahn stehen und ein Knie vor dem Körper anheben.','Den angehobenen Fuß nach vorn setzen und beide Knie in einen kurzen Ausfallschritt beugen.','Über den vorderen Fuß aufrichten und das hintere Knie für den nächsten Schritt anheben.','Oberkörper aufrecht halten','Abstand halten und nur in eine Richtung gehen','Langsam marschieren','Vor jedem Schritt kurz balancieren'),
  ('kneewalk','en','Walking lunges with knee lift','Combine single-leg balance with stepping','Stand in a clear lane of your own and lift one knee in front.','Plant that foot ahead and bend both knees into a shallow lunge.','Rise over the front foot and lift the rear knee for the next step.','Keep torso upright','Keep spacing and travel one way','March slowly','Pause in balance before each step'),
  ('wind','de','Kurze Tempoläufe mit Gehpause','Lauftempo kontrolliert wechseln','Nach dem Aufwärmen auf einer freien geraden Laufbahn mit genügend Auslauf locker anlaufen.','Auf kurzer Strecke zügig und kontrolliert laufen, Arme locker mitnehmen.','Über mehrere Schritte auslaufen, gehen und erst vollständig erholt erneut starten.','Keine Maximalsprints','Eine Person je Bahn und freier Auslauf','Locker traben und gehen','Zwei gleichmäßige Läufe mit voller Gehpause'),
  ('wind','en','Short fast runs with walk recovery','Practise controlled pace changes','After warming up jog into a clear straight track lane with ample run-out space.','Run briskly under control for a short stretch with relaxed arm drive.','Ease off over several steps, walk and only start again when fully recovered.','No all-out sprints','One person per lane with a clear run-out','Easy jog and walk','Two even runs with full walking recovery'),
  ('star','de','Kleiner Sternsprung mit Standpause','Sprung und Landung trennen','Auf ebener griffiger Fläche mit freiem Armraum hüftbreit stehen und leicht beugen.','Niedrig abspringen, Arme und Beine kurz zum Stern öffnen.','Auf beiden Füßen hüftbreit weich landen und still stehen, bevor es weitergeht.','Knie in Fußrichtung führen','Nur einzeln springen und Landung abwarten','Stern mit Seitwärtsschritt ohne Sprung','Nach der Landung ruhig zählen'),
  ('star','en','Small star jump with pause','Separate takeoff and landing','Stand hip-width on flat non-slip ground with clear arm space and dip gently.','Jump low and briefly spread arms and legs into a star in the air.','Land softly on both feet hip-width apart and hold still before continuing.','Align knees with toes','One jump at a time with a stable landing','Step sideways into a star without jumping','Count slowly after landing'),
  ('narrow','de','Enger Liegestütz auf den Knien','Stützkraft mit körpernahen Ellenbogen üben','Auf weichem griffigem Boden im Kniestütz beginnen, Hände knapp innerhalb der Schulterbreite.','Brust langsam ein Stück absenken, Ellenbogen nah am Rumpf halten, beide Knie liegen auf.','Über beide Hände gleichmäßig hochdrücken und in der langen Linie von Kopf bis Knie stoppen.','Kopf in Verlängerung des Rückens halten','Nur so tief gehen wie stabil möglich','Kleiner Bewegungsweg im Vierfüßler','Absenken bewusst verlangsamen'),
  ('narrow','en','Close-hand knee push-up','Practise pressing with elbows close','Start in a kneeling plank on soft grippy ground, hands just inside shoulder width.','Lower the chest slightly with elbows close to the torso and both knees grounded.','Press evenly through both hands and stop in a long line from head to knees.','Keep head in line with spine','Stay within controlled range','Small bend on all fours','Slow the lowering phase'),
  ('plankturn','de','Hohen Stütz aufdrehen','Gewichtsverlagerung und Drehung verbinden','Im hohen Stütz auf griffiger Fläche beginnen, Hände unter den Schultern und Füße etwas breiter.','Gewicht auf eine Hand verlagern und den Brustkorb mit dem freien Arm kontrolliert zur Seite öffnen.','Hand wieder absetzen, im Stütz stabilisieren und Seite wechseln.','Standhand unter der Schulter halten','Becken nicht absinken lassen','Im Vierfüßler einen Arm öffnen','In der Öffnung kurz halten'),
  ('plankturn','en','High plank rotation','Link a weight shift and trunk rotation','Begin in a high plank on firm non-slip ground, hands below shoulders and feet slightly wide.','Shift weight to one hand and open the chest to the side while lifting the free arm upwards.','Replace hand, steady the plank and switch sides.','Keep support hand below shoulder','Do not let hips drop','Open one arm on all fours','Pause briefly when open'),
  ('floorcurl','de','Kleiner Crunch am Boden','Rumpf kurz und kontrolliert einrollen','Auf weichem Boden auf dem Rücken liegen, Füße aufgestellt, Hände am Oberschenkel.','Beim Ausatmen nur die Schulterblätter etwas anheben und Hände zu den Knien schieben.','Langsam abrollen, Kopf und Schultern ablegen.','Kinn locker lassen','Füße und Becken bleiben unten','Nur ausatmen und Bauch anspannen','Langsamer abrollen'),
  ('floorcurl','en','Short floor crunch','Practise a small controlled curl','Lie on the back on soft ground with feet planted and hands on thighs.','Exhale, lift shoulder blades just slightly and slide hands towards knees.','Roll down slowly, resting head and shoulders.','Relax chin','Keep feet and hips grounded','Just exhale and engage the abdomen','Slow down the return'),
  ('boxleg','de','Beinheben im Sitz auf der Box','Sitz stabilisieren und Beine führen','Auf einer kippsicheren niedrigen Box sitzen, beide Hände seitlich aufstützen, Füße am Boden.','Beide Unterschenkel kontrolliert nach vorn anheben, Knie nur so weit strecken wie der Sitz stabil bleibt.','Knie wieder beugen und Füße leise aufsetzen.','Oberkörper aufrecht halten','Bei Kippeln sofort abbrechen','Nur ein Bein strecken','Oben kurz halten'),
  ('boxleg','en','Seated leg raise on box','Control the legs while sitting tall','Sit on a solid stable low box, hands supporting at the sides and feet grounded.','Slowly lift both lower legs forwards, straightening the knees only as far as the seated position stays stable.','Bend knees again and quietly set feet down.','Keep torso tall','Stop immediately if the box rocks','Extend one leg at a time','Pause at the top'),
  ('cycle','de','Langsamer Fahrradcrunch','Rumpf und Beine diagonal koordinieren','In Rückenlage beide Knie anwinkeln, Unterschenkel parallel zum Boden und Fingerspitzen an die Schläfen legen.','Eine Schulter leicht zum gegenüberliegenden Knie drehen und das andere Bein schräg nach oben strecken.','Über die Mitte langsam wechseln und am Ende Füße nacheinander abstellen.','Nicht am Kopf ziehen','Nur so weit strecken wie der Rücken stabil bleibt','Im Stand diagonal marschieren','In der Mitte kurz stoppen'),
  ('cycle','en','Slow bicycle crunch','Coordinate opposite shoulder and leg','Lie on the back, knees bent, shins parallel to the ground and fingertips at temples.','Turn one shoulder slightly towards the opposite knee while extending the other leg diagonally upwards.','Switch slowly through centre and finish by placing feet down one at a time.','Never pull the head','Extend only as far as the back stays steady','Cross march standing','Pause at centre'),
  ('sidebridge','de','Seitstütz mit Beinheben','Seitliche Stabilität unter Bewegung halten','Seitstütz auf dem Unterarm einnehmen, Ellenbogen unter der Schulter, Füße übereinander.','Oberes Bein wenig anheben, unterer Fuß und Unterarm bleiben am Boden, Hüfte oben.','Beine schließen, Hüfte ablegen und Seite wechseln.','Schulter aktiv stützen','Bei absinkendem Becken absetzen','Seitstütz mit unterem Knie am Boden','Kurz mit angehobenem Bein halten'),
  ('sidebridge','en','Side plank with top leg lift','Keep a steady side support while moving','Start in a forearm side plank with elbow below shoulder and feet stacked.','Lift the top leg slightly with hips high, lower foot and forearm still grounded.','Stack feet, lower hips and change sides.','Press through supporting shoulder','Stop if pelvis drops','Side plank with bottom knee down','Pause with leg raised'),
  ('pushclimb','de','Liegestütz mit zwei Kniezügen','Stützen und Laufen am Boden verbinden','Im hohen Stütz auf fester griffiger Fläche beginnen, Hände unter den Schultern.','Einen kontrollierten Liegestütz ausführen und wieder hochdrücken.','Abwechselnd je ein Knie unter den Rumpf ziehen und in den stabilen Stütz zurückkehren.','Ruhig weiteratmen','Vor den Kniezügen erst stabilisieren','Nur zwei langsame Kniezüge im Vierfüßler','Nach jedem Kniezug kurz stabilisieren'),
  ('pushclimb','en','Push-up with two knee drives','Combine a press with running action on the ground','Begin in a high plank on firm non-slip ground, hands under shoulders.','Perform one controlled push-up and press back up.','Draw one knee then the other under the torso and return to a stable high plank.','Keep breathing freely','Steady the plank before knee drives','Only two slow knee drives on all fours','Pause after each knee drive'),
  ('bandsquat','de','Kniebeuge mit leichtem Miniband','Beinachse beim Beugen wahrnehmen','Ein geprüftes leichtes Miniband im Sitzen anlegen, dann schulterbreit stehen, Band knapp oberhalb der Knie.','Hüfte nach hinten unten führen, Knie folgen den Fußspitzen, Band bleibt über den Knien.','Über beide Füße aufstehen und das Band nach dem letzten Versuch im Sitzen abnehmen.','Fersen am Boden lassen','Keine beschädigten oder zu straffen Bänder verwenden','Flache Kniebeuge ohne Band','Kurz in flacher Beugung halten'),
  ('bandsquat','en','Light mini-band squat','Practise knee alignment in a squat','Fit a checked light mini-band while seated, then stand shoulder-width with the loop just above both knees.','Sit hips back and down, knees tracking over toes, loop staying above knees.','Stand evenly and after the last attempt sit to remove the band.','Keep heels down','Avoid damaged or excessively tight bands','Shallow squat without a band','Pause briefly in a shallow squat'),
  ('bandbridge','de','Beckenbrücke mit Miniband','Hüftstreckung mit leichter Bandspannung üben','Auf dem Rücken liegen, Füße hüftbreit aufgestellt, geprüftes leichtes Miniband um beide Oberschenkel knapp über den Knien.','Becken langsam anheben, bis Schultern, Hüfte und Knie eine Linie bilden, Knie parallel halten.','Hüfte langsam ablegen, Bandspannung lösen und nach der Übung das Band abnehmen.','Kopf und Schultern ablegen','Nicht ins Hohlkreuz drücken','Brücke ohne Band','Oben ruhig ausatmen'),
  ('bandbridge','en','Mini-band glute bridge','Practise hip extension under light band tension','Lie on the back with feet planted hip-width and an intact light mini-band around both thighs just above knees.','Slowly lift hips until shoulders, hips and knees align, keeping knees parallel.','Lower hips slowly, relax band tension and remove loop after the exercise.','Keep head and shoulders down','Avoid arching the back','Bridge without band','Exhale at the top'),
  ('bandseat','de','Knie öffnen im Sitz mit Miniband','Hüfte im Sitzen stabilisieren','Auf einer festen niedrigen Box sitzen, Füße flach am Boden, leichtes geprüftes Miniband knapp über beiden Knien.','Beide Knie ein kleines Stück gegen die Bandspannung öffnen, Füße bleiben stehen.','Knie langsam zur Ausgangsstellung führen und Band nach dem letzten Versuch im Sitzen abnehmen.','Aufrecht sitzen','Nur mit stabiler Box und intaktem leichtem Band üben','Ohne Band leicht öffnen','In der Öffnung kurz halten'),
  ('bandseat','en','Seated mini-band hip abduction','Steady hips in a seated position','Sit on a solid low exercise box with feet flat on the ground and a checked light loop just above both knees.','Gently move knees apart against light resistance with feet planted.','Return knees slowly and after the last attempt remove the band while seated.','Sit tall','Use only a stable box and intact light band','Open slightly without a band','Pause briefly with knees apart'),
  ('widepull','de','Klimmzug mit etwas breiterem Obergriff','Zugtechnik am Reck festigen','Unter direkter Aufsicht eine geprüfte erreichbare Reckstange im Obergriff etwas weiter als schulterbreit fassen, ohne Sprung aktiv aushängen.','Brust kontrolliert zur Stange ziehen, Kinn bei neutralem Kopf knapp über die Stange bringen.','Langsam absenken, Füße sicher aufsetzen und erst dann loslassen.','Ohne Schwung ziehen','Nur bei sicherem Klimmzug und schmerzfreiem Griff starten','Im Stand Schulterblätter zusammenziehen','Oben kurz stabilisieren'),
  ('widepull','en','Moderately wide overhand pull-up','Practise controlled pulling on a horizontal bar','Under direct supervision take a slightly wider than shoulder-width overhand grip on a checked reachable bar and enter an active hang without jumping.','Pull chest towards the bar under control until chin just clears it with head neutral.','Lower slowly, plant feet securely and only then release.','Pull without swinging','Only start with a controlled pull-up and pain-free grip','Draw shoulder blades together standing','Pause at the top')
) t(code,locale,title,aim,start_pose,action_text,finish,cue1,cue2,easy,challenge) USING(code);

-- The original canonical ID, source records, media and session references stay intact.
UPDATE exercises e SET category=p.category,default_phase=p.phase,min_age=p.age,
  risk_level=p.risk,exercise_type=p.kind,difficulty=p.difficulty,impact_level=p.impact,
  coordination_complexity=IF(p.risk='medium','complex','moderate'),progression_required=true,
  laterality=p.laterality,movement_plane=p.plane,supervision=p.supervision,
  space_requirement=p.space_requirement,setup_seconds=p.setup_seconds,transition_seconds=30,
  station_capacity=p.capacity,max_simultaneous_participants=p.capacity,
  supports_reps=true,supports_seconds=true,supports_minutes=true,supports_rounds=true,
  supports_metres=p.code IN ('wind','kneewalk'),default_duration_seconds=60,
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
  CASE WHEN code='widepull' THEN 'grip-hang' WHEN code IN ('wind','kneewalk') THEN 'locomotion-transition'
    WHEN kind='mobility' THEN 'mobility-coordination' WHEN kind='skill' THEN 'balance-precision'
    ELSE 'strength-conditioning' END,'primary' FROM import_proposals;
-- Body weight is not a piece of equipment. Apply the same stock check indoors and outdoors.
DELETE FROM exercise_equipment WHERE exercise_id IN (SELECT id FROM import_proposals)
  AND equipment_id IN (SELECT id FROM equipment WHERE seed_key='external-body-weight');
INSERT OR IGNORE INTO exercise_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1 FROM import_proposals p JOIN equipment q ON q.seed_key=p.material OR (p.code='bandseat' AND q.seed_key='box');
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals)
  AND equipment_id IN (SELECT id FROM equipment WHERE seed_key='external-body-weight');
INSERT OR IGNORE INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1 FROM import_proposals p JOIN equipment q ON q.seed_key=p.material OR (p.code='bandseat' AND q.seed_key='box');
UPDATE exercise_environment_reviews SET review_status='pending',reason='Outdoor-Aufbau und Kapazität vor Ort prüfen.'
  WHERE review_status='catalog' AND exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_source_references (exercise_id,provider,title,source_url,source_type,notes)
SELECT id,'OCRCraft','Outdoor · '||title,'/exercises/'||id::VARCHAR||'#outdoor-import','ai_assisted',
  'Vorschlag für eine Fachprüfung. Altersgrenze, Material, Technik und Aufsicht lokal bestätigen.'
FROM import_coaching WHERE locale='de';

-- Keep ambiguous variants separate. An explicit prior decision in either
-- direction wins. These are comparison tasks, never automatic merges.
CREATE TEMP TABLE priority_pairs AS
SELECT l.id AS first_id,r.id AS second_id,p.note
FROM (VALUES
  ('all fours squad stretch','all fours squad stretch - elevated variation','Vierfüßlerstand, gleiche Quellschritte bis auf Formhinweis'),
  ('double-leg-calf-raise','standing calves','Beidbeiniges Wadenheben aus dem Stand'),
  ('calf-stretch','calf push stretch with hands against wall','Wadenposition und Wandstütz vergleichen'),
  ('basic toe touch (male)','two toe touch (male)','Reichweite beim Vorbeugen und Knieposition abgleichen'),
  ('body-row','extended style inverted row','Rudern mit dem eigenen Körpergewicht, Aufhängung prüfen'),
  ('ring-row','suspended row','Rudern am Schlingentrainer oder an Ringen'),
  ('band-anti-rotation-press','band horizontal pallof press','Seitlich verankertes Band gegen Rotation'),
  ('band-row','resistance band seated straight back row','Sitz oder Stand und Bandführung abgleichen'),
  ('pullup','pure chin-up','Untergriff und Obergriff unterscheiden'),
  ('pullup','shoulder grip pull-up','Schulterbreiter Klimmzug, Griff und Start prüfen'),
  ('pullup','wide grip pull-up','Griffbreite und Voraussetzungen vergleichen'),
  ('pure chin-up','biceps pull-up','Klimmzug mit Handflächen zum Körper'),
  ('pull up (neutral grip)','chin-ups (narrow parallel grip)','Parallele Griffe, Abstand prüfen'),
  ('muscle up','muscle-up (on vertical bar)','Geräteausrichtung für den Übergang klären'),
  ('medicine-ball-overhead','medicine ball catch and overhead throw','Fangen, Wurfrichtung und Freiraum abgleichen'),
  ('medicine ball chest pass','medicine ball chest push single response','Brustpass und Startstellung vergleichen'),
  ('medicine ball chest pass','medicine ball chest push multiple response','Einzelpass oder fortlaufender Partnerwechsel'),
  ('hanging-straight-leg-raise','hanging straight leg raise with elevated','Beinheben im Hang, Endposition vergleichen'),
  ('battle-rope-waves','athletic style battling ropes','Seilwellen und Anker abgleichen'),
  ('incline close-grip push-up','macro style close-grip push-up','Enge Handposition und Höhe der Auflage'),
  ('knee-pushup','close-grip push-up (on knees)','Handabstand bei Kniestütz prüfen'),
  ('push-up on lower arms','push-up on lower arms - resistance variation','Unterarmstütz, Widerstand prüfen'),
  ('side-plank','bodyweight incline side plank','Auflagehöhe und Körperwinkel beachten'),
  ('chair leg extended stretch','chair leg extended stretch with modified','Beinposition bei der Dehnung im Sitzen'),
  ('lying elbow to knee','elbow-to-knee','Diagonalbewegung und Bodenkontakt prüfen'),
  ('push-up to side plank','front plank with twist','Rotation mit oder ohne vorherigen Liegestütz'),
  ('jump squat v. 2','semi squat jump (male)','Absprungtiefe und Landepause vergleichen'),
  ('walking-lunge','walking high knees lunge','Kniehub vor dem Ausfallschritt'),
  ('strides','wind sprints','Temposteigerung, Distanz und Erholung prüfen'),
  ('hanging-knee-raise','arm slingers hanging bent knee legs','Knieheben, Armauflage und Material abgleichen')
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
  ('named/field/cycle-v1.png','8b505909314edc910f297ed832954f870f5a3318dca223e186964d21030223b7',2149,732,'air bike','0003','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f497c0b8-5376-4cbf-8b80-1cd4008e842b

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Bauchmuskulatur / Abdominals, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Langsamer Fahrradcrunch
Summary: Rumpf und Beine diagonal koordinieren
Purpose: Rumpf und Beine diagonal koordinieren
Setup: In Rückenlage beide Knie anwinkeln, Unterschenkel parallel zum Boden und Fingerspitzen an die Schläfen legen.
Starting position: In Rückenlage beide Knie anwinkeln, Unterschenkel parallel zum Boden und Fingerspitzen an die Schläfen legen.
Ordered execution: 1. In Rückenlage beide Knie anwinkeln, Unterschenkel parallel zum Boden und Fingerspitzen an die Schläfen legen.
2. Eine Schulter leicht zum gegenüberliegenden Knie drehen und das andere Bein schräg nach oben strecken.
3. Über die Mitte langsam wechseln und am Ende Füße nacheinander abstellen.
Finish and reset: Über die Mitte langsam wechseln und am Ende Füße nacheinander abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Nicht am Kopf ziehen; Nur so weit strecken wie der Rücken stabil bleibt
Quality criteria: Nicht am Kopf ziehen. Nur so weit strecken wie der Rücken stabil bleibt.
Common mistakes and corrections: Kontrolle geht verloren. → Nicht am Kopf ziehen. Im Stand diagonal marschieren.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur so weit strecken wie der Rücken stabil bleibt.
Prerequisites: Stoppsignal verstehen. Nur so weit strecken wie der Rücken stabil bleibt.
Fallback: Im Stand diagonal marschieren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Slow bicycle crunch
Summary: Coordinate opposite shoulder and leg
Purpose: Coordinate opposite shoulder and leg
Setup: Lie on the back, knees bent, shins parallel to the ground and fingertips at temples.
Starting position: Lie on the back, knees bent, shins parallel to the ground and fingertips at temples.
Ordered execution: 1. Lie on the back, knees bent, shins parallel to the ground and fingertips at temples.
2. Turn one shoulder slightly towards the opposite knee while extending the other leg diagonally upwards.
3. Switch slowly through centre and finish by placing feet down one at a time.
Finish and reset: Switch slowly through centre and finish by placing feet down one at a time.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Never pull the head; Extend only as far as the back stays steady
Quality criteria: Never pull the head. Extend only as far as the back stays steady.
Common mistakes and corrections: Control is lost. → Never pull the head. Cross march standing.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Extend only as far as the back stays steady.
Prerequisites: Understand the stop signal. Extend only as far as the back stays steady.
Fallback: Cross march standing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/bandbridge-v1.png','d08eeff5ce0961543c04053fcafd8e3e37e1727697b8d12bf0d385a37a20fdb4',2172,724,'band hip lift','1408','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b0caf350-9657-4d70-89c3-d39bffb3bbc1

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Beckenbrücke mit Miniband
Summary: Hüftstreckung mit leichter Bandspannung üben
Purpose: Hüftstreckung mit leichter Bandspannung üben
Setup: Auf dem Rücken liegen, Füße hüftbreit aufgestellt, geprüftes leichtes Miniband um beide Oberschenkel knapp über den Knien.
Starting position: Auf dem Rücken liegen, Füße hüftbreit aufgestellt, geprüftes leichtes Miniband um beide Oberschenkel knapp über den Knien.
Ordered execution: 1. Auf dem Rücken liegen, Füße hüftbreit aufgestellt, geprüftes leichtes Miniband um beide Oberschenkel knapp über den Knien.
2. Becken langsam anheben, bis Schultern, Hüfte und Knie eine Linie bilden, Knie parallel halten.
3. Hüfte langsam ablegen, Bandspannung lösen und nach der Übung das Band abnehmen.
Finish and reset: Hüfte langsam ablegen, Bandspannung lösen und nach der Übung das Band abnehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kopf und Schultern ablegen; Nicht ins Hohlkreuz drücken
Quality criteria: Kopf und Schultern ablegen. Nicht ins Hohlkreuz drücken.
Common mistakes and corrections: Kontrolle geht verloren. → Kopf und Schultern ablegen. Brücke ohne Band.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nicht ins Hohlkreuz drücken.
Prerequisites: Stoppsignal verstehen. Nicht ins Hohlkreuz drücken.
Fallback: Brücke ohne Band
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Mini-band glute bridge
Summary: Practise hip extension under light band tension
Purpose: Practise hip extension under light band tension
Setup: Lie on the back with feet planted hip-width and an intact light mini-band around both thighs just above knees.
Starting position: Lie on the back with feet planted hip-width and an intact light mini-band around both thighs just above knees.
Ordered execution: 1. Lie on the back with feet planted hip-width and an intact light mini-band around both thighs just above knees.
2. Slowly lift hips until shoulders, hips and knees align, keeping knees parallel.
3. Lower hips slowly, relax band tension and remove loop after the exercise.
Finish and reset: Lower hips slowly, relax band tension and remove loop after the exercise.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep head and shoulders down; Avoid arching the back
Quality criteria: Keep head and shoulders down. Avoid arching the back.
Common mistakes and corrections: Control is lost. → Keep head and shoulders down. Bridge without band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid arching the back.
Prerequisites: Understand the stop signal. Avoid arching the back.
Fallback: Bridge without band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/bandsquat-v1.png','e45bcf2ddddd7625e154b9ca893ba5d34102a3fdbf09f3690f9409d59ffbad14',2172,724,'band squat','1004','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b4e74648-42c4-4eed-b0d6-0a8422e3e58b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Hüfte / Hips, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Kniebeuge mit leichtem Miniband
Summary: Beinachse beim Beugen wahrnehmen
Purpose: Beinachse beim Beugen wahrnehmen
Setup: Ein geprüftes leichtes Miniband im Sitzen anlegen, dann schulterbreit stehen, Band knapp oberhalb der Knie.
Starting position: Ein geprüftes leichtes Miniband im Sitzen anlegen, dann schulterbreit stehen, Band knapp oberhalb der Knie.
Ordered execution: 1. Ein geprüftes leichtes Miniband im Sitzen anlegen, dann schulterbreit stehen, Band knapp oberhalb der Knie.
2. Hüfte nach hinten unten führen, Knie folgen den Fußspitzen, Band bleibt über den Knien.
3. Über beide Füße aufstehen und das Band nach dem letzten Versuch im Sitzen abnehmen.
Finish and reset: Über beide Füße aufstehen und das Band nach dem letzten Versuch im Sitzen abnehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Fersen am Boden lassen; Keine beschädigten oder zu straffen Bänder verwenden
Quality criteria: Fersen am Boden lassen. Keine beschädigten oder zu straffen Bänder verwenden.
Common mistakes and corrections: Kontrolle geht verloren. → Fersen am Boden lassen. Flache Kniebeuge ohne Band.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Keine beschädigten oder zu straffen Bänder verwenden.
Prerequisites: Stoppsignal verstehen. Keine beschädigten oder zu straffen Bänder verwenden.
Fallback: Flache Kniebeuge ohne Band
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Light mini-band squat
Summary: Practise knee alignment in a squat
Purpose: Practise knee alignment in a squat
Setup: Fit a checked light mini-band while seated, then stand shoulder-width with the loop just above both knees.
Starting position: Fit a checked light mini-band while seated, then stand shoulder-width with the loop just above both knees.
Ordered execution: 1. Fit a checked light mini-band while seated, then stand shoulder-width with the loop just above both knees.
2. Sit hips back and down, knees tracking over toes, loop staying above knees.
3. Stand evenly and after the last attempt sit to remove the band.
Finish and reset: Stand evenly and after the last attempt sit to remove the band.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep heels down; Avoid damaged or excessively tight bands
Quality criteria: Keep heels down. Avoid damaged or excessively tight bands.
Common mistakes and corrections: Control is lost. → Keep heels down. Shallow squat without a band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid damaged or excessively tight bands.
Prerequisites: Understand the stop signal. Avoid damaged or excessively tight bands.
Fallback: Shallow squat without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: Draw one figure only per frame. Illustrate the main repetition in standing only, after setup and before band removal. No seat. Frame 1 standing tall. Frame 2 shallow squat. Frame 3 standing tall. Loop always around thighs clearly ABOVE knees.'),
  ('named/field/boxreach-v1.png','ff0959de07ed6e826b576d89074075dc3cbf13ff2f6dcf0a50b601c05725b04f',2170,725,'chair leg extended stretch','1548','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: fbe117c2-cd06-4237-b1af-74f792cd3ca6

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Hüfte / Hips

Movement patterns: Hüftbeuge / Hinge, Dehnen / Stretch

German exercise reference
Name: Beinrückseite im Sitz auf der Box
Summary: Nach dem Laufen zur Ruhe kommen
Purpose: Nach dem Laufen zur Ruhe kommen
Setup: Auf einer festen niedrigen Box sitzen, beide Füße ganz am Boden, Hände auf den Oberschenkeln.
Starting position: Auf einer festen niedrigen Box sitzen, beide Füße ganz am Boden, Hände auf den Oberschenkeln.
Ordered execution: 1. Auf einer festen niedrigen Box sitzen, beide Füße ganz am Boden, Hände auf den Oberschenkeln.
2. Eine Ferse vorn aufsetzen, Zehen heben und den langen Oberkörper aus der Hüfte leicht nach vorn neigen.
3. Aufrichten, Fuß zurückstellen und Seite wechseln.
Finish and reset: Aufrichten, Fuß zurückstellen und Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Knie weich lassen; Nur eine kippsichere Box mit sicherem Bodenkontakt verwenden
Quality criteria: Knie weich lassen. Nur eine kippsichere Box mit sicherem Bodenkontakt verwenden.
Common mistakes and corrections: Kontrolle geht verloren. → Knie weich lassen. Aufrecht bleiben und eine Ferse vorstrecken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur eine kippsichere Box mit sicherem Bodenkontakt verwenden.
Prerequisites: Stoppsignal verstehen. Nur eine kippsichere Box mit sicherem Bodenkontakt verwenden.
Fallback: Aufrecht bleiben und eine Ferse vorstrecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated hamstring reach on a low box
Summary: Unwind after running
Purpose: Unwind after running
Setup: Sit on a solid low exercise box with both feet flat on the ground and hands on thighs.
Starting position: Sit on a solid low exercise box with both feet flat on the ground and hands on thighs.
Ordered execution: 1. Sit on a solid low exercise box with both feet flat on the ground and hands on thighs.
2. Extend one heel forward on the ground, toes up, and lean slightly from the hips with a long back.
3. Sit tall, return the foot and change sides.
Finish and reset: Sit tall, return the foot and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep knee soft; Use only a stable low box that allows full foot contact
Quality criteria: Keep knee soft. Use only a stable low box that allows full foot contact.
Common mistakes and corrections: Control is lost. → Keep knee soft. Stay upright and extend one heel.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use only a stable low box that allows full foot contact.
Prerequisites: Understand the stop signal. Use only a stable low box that allows full foot contact.
Fallback: Stay upright and extend one heel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/narrow-v1.png','173775c6a24e5def8e5657625313daa9bc340ad69cfc7831ca17f7984f18d7db',2172,724,'close-grip push-up (on knees)','2398','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 11f98a97-5beb-4bba-8cfe-1145b9cf46dc

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Trizeps / Triceps, secondary: Brust / Chest, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Enger Liegestütz auf den Knien
Summary: Stützkraft mit körpernahen Ellenbogen üben
Purpose: Stützkraft mit körpernahen Ellenbogen üben
Setup: Auf weichem griffigem Boden im Kniestütz beginnen, Hände knapp innerhalb der Schulterbreite.
Starting position: Auf weichem griffigem Boden im Kniestütz beginnen, Hände knapp innerhalb der Schulterbreite.
Ordered execution: 1. Auf weichem griffigem Boden im Kniestütz beginnen, Hände knapp innerhalb der Schulterbreite.
2. Brust langsam ein Stück absenken, Ellenbogen nah am Rumpf halten, beide Knie liegen auf.
3. Über beide Hände gleichmäßig hochdrücken und in der langen Linie von Kopf bis Knie stoppen.
Finish and reset: Über beide Hände gleichmäßig hochdrücken und in der langen Linie von Kopf bis Knie stoppen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kopf in Verlängerung des Rückens halten; Nur so tief gehen wie stabil möglich
Quality criteria: Kopf in Verlängerung des Rückens halten. Nur so tief gehen wie stabil möglich.
Common mistakes and corrections: Kontrolle geht verloren. → Kopf in Verlängerung des Rückens halten. Kleiner Bewegungsweg im Vierfüßler.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur so tief gehen wie stabil möglich.
Prerequisites: Stoppsignal verstehen. Nur so tief gehen wie stabil möglich.
Fallback: Kleiner Bewegungsweg im Vierfüßler
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Close-hand knee push-up
Summary: Practise pressing with elbows close
Purpose: Practise pressing with elbows close
Setup: Start in a kneeling plank on soft grippy ground, hands just inside shoulder width.
Starting position: Start in a kneeling plank on soft grippy ground, hands just inside shoulder width.
Ordered execution: 1. Start in a kneeling plank on soft grippy ground, hands just inside shoulder width.
2. Lower the chest slightly with elbows close to the torso and both knees grounded.
3. Press evenly through both hands and stop in a long line from head to knees.
Finish and reset: Press evenly through both hands and stop in a long line from head to knees.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep head in line with spine; Stay within controlled range
Quality criteria: Keep head in line with spine. Stay within controlled range.
Common mistakes and corrections: Control is lost. → Keep head in line with spine. Small bend on all fours.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Stay within controlled range.
Prerequisites: Understand the stop signal. Stay within controlled range.
Fallback: Small bend on all fours
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/floorcurl-v1.png','7e60968ef80f645cb6e4e2f5934860b733047099ba620c09fca22f175415e67d',2172,724,'crunch floor','0274','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6eb1ebcf-48ee-4837-b6df-74d6443da3c3

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kleiner Crunch am Boden
Summary: Rumpf kurz und kontrolliert einrollen
Purpose: Rumpf kurz und kontrolliert einrollen
Setup: Auf weichem Boden auf dem Rücken liegen, Füße aufgestellt, Hände am Oberschenkel.
Starting position: Auf weichem Boden auf dem Rücken liegen, Füße aufgestellt, Hände am Oberschenkel.
Ordered execution: 1. Auf weichem Boden auf dem Rücken liegen, Füße aufgestellt, Hände am Oberschenkel.
2. Beim Ausatmen nur die Schulterblätter etwas anheben und Hände zu den Knien schieben.
3. Langsam abrollen, Kopf und Schultern ablegen.
Finish and reset: Langsam abrollen, Kopf und Schultern ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kinn locker lassen; Füße und Becken bleiben unten
Quality criteria: Kinn locker lassen. Füße und Becken bleiben unten.
Common mistakes and corrections: Kontrolle geht verloren. → Kinn locker lassen. Nur ausatmen und Bauch anspannen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Füße und Becken bleiben unten.
Prerequisites: Stoppsignal verstehen. Füße und Becken bleiben unten.
Fallback: Nur ausatmen und Bauch anspannen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short floor crunch
Summary: Practise a small controlled curl
Purpose: Practise a small controlled curl
Setup: Lie on the back on soft ground with feet planted and hands on thighs.
Starting position: Lie on the back on soft ground with feet planted and hands on thighs.
Ordered execution: 1. Lie on the back on soft ground with feet planted and hands on thighs.
2. Exhale, lift shoulder blades just slightly and slide hands towards knees.
3. Roll down slowly, resting head and shoulders.
Finish and reset: Roll down slowly, resting head and shoulders.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Relax chin; Keep feet and hips grounded
Quality criteria: Relax chin. Keep feet and hips grounded.
Common mistakes and corrections: Control is lost. → Relax chin. Just exhale and engage the abdomen.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep feet and hips grounded.
Prerequisites: Understand the stop signal. Keep feet and hips grounded.
Fallback: Just exhale and engage the abdomen
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/plankturn-v1.png','6d8093e8645a3cdb8fc10715680d00d14a34d4cacc3dd275ad29b9ff5a747005',2172,724,'front plank with twist','0464','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a9b870f7-80b9-4cc9-8539-4e82d6ae1fb5

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Core / Core, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Hohen Stütz aufdrehen
Summary: Gewichtsverlagerung und Drehung verbinden
Purpose: Gewichtsverlagerung und Drehung verbinden
Setup: Im hohen Stütz auf griffiger Fläche beginnen, Hände unter den Schultern und Füße etwas breiter.
Starting position: Im hohen Stütz auf griffiger Fläche beginnen, Hände unter den Schultern und Füße etwas breiter.
Ordered execution: 1. Im hohen Stütz auf griffiger Fläche beginnen, Hände unter den Schultern und Füße etwas breiter.
2. Gewicht auf eine Hand verlagern und den Brustkorb mit dem freien Arm kontrolliert zur Seite öffnen.
3. Hand wieder absetzen, im Stütz stabilisieren und Seite wechseln.
Finish and reset: Hand wieder absetzen, im Stütz stabilisieren und Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Standhand unter der Schulter halten; Becken nicht absinken lassen
Quality criteria: Standhand unter der Schulter halten. Becken nicht absinken lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Standhand unter der Schulter halten. Im Vierfüßler einen Arm öffnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Becken nicht absinken lassen.
Prerequisites: Stoppsignal verstehen. Becken nicht absinken lassen.
Fallback: Im Vierfüßler einen Arm öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: High plank rotation
Summary: Link a weight shift and trunk rotation
Purpose: Link a weight shift and trunk rotation
Setup: Begin in a high plank on firm non-slip ground, hands below shoulders and feet slightly wide.
Starting position: Begin in a high plank on firm non-slip ground, hands below shoulders and feet slightly wide.
Ordered execution: 1. Begin in a high plank on firm non-slip ground, hands below shoulders and feet slightly wide.
2. Shift weight to one hand and open the chest to the side while lifting the free arm upwards.
3. Replace hand, steady the plank and switch sides.
Finish and reset: Replace hand, steady the plank and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep support hand below shoulder; Do not let hips drop
Quality criteria: Keep support hand below shoulder. Do not let hips drop.
Common mistakes and corrections: Control is lost. → Keep support hand below shoulder. Open one arm on all fours.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not let hips drop.
Prerequisites: Understand the stop signal. Do not let hips drop.
Fallback: Open one arm on all fours
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/neck-v1.png','36eadff91a6679f7f1c8ad5e44b76d35e65c5836c5df52849dea7c15c42a7468',2172,724,'neck side stretch','1403','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 41b80847-2e27-4e01-aca3-854df4373058

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Nacken / Neck, secondary: Schultern / Shoulders

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Kopf sanft zur Seite neigen
Summary: Schultern und Nacken entspannen
Purpose: Schultern und Nacken entspannen
Setup: Aufrecht stehen, Schultern locker und Hände seitlich am Körper lassen.
Starting position: Aufrecht stehen, Schultern locker und Hände seitlich am Körper lassen.
Ordered execution: 1. Aufrecht stehen, Schultern locker und Hände seitlich am Körper lassen.
2. Ein Ohr ein kleines Stück zur gleichseitigen Schulter neigen, Blick bleibt vorn.
3. Langsam aufrichten und zur Gegenseite neigen.
Finish and reset: Langsam aufrichten und zur Gegenseite neigen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern tief lassen; Keine Hand am Kopf und kein Kreisen
Quality criteria: Schultern tief lassen. Keine Hand am Kopf und kein Kreisen.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern tief lassen. Nur die Schultern entspannen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Keine Hand am Kopf und kein Kreisen.
Prerequisites: Stoppsignal verstehen. Keine Hand am Kopf und kein Kreisen.
Fallback: Nur die Schultern entspannen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Gentle head tilt
Summary: Relax neck and shoulders
Purpose: Relax neck and shoulders
Setup: Stand tall with relaxed shoulders and hands by the sides.
Starting position: Stand tall with relaxed shoulders and hands by the sides.
Ordered execution: 1. Stand tall with relaxed shoulders and hands by the sides.
2. Tilt one ear slightly towards the same shoulder while looking ahead.
3. Slowly return upright and tilt to the opposite side.
Finish and reset: Slowly return upright and tilt to the opposite side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders low; No hands on head or neck circles
Quality criteria: Keep shoulders low. No hands on head or neck circles.
Common mistakes and corrections: Control is lost. → Keep shoulders low. Simply relax shoulders.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. No hands on head or neck circles.
Prerequisites: Understand the stop signal. No hands on head or neck circles.
Fallback: Simply relax shoulders
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/wallpress-v1.png','4d7bbf51a51397f30791c2c0efc92614381624ce5cf0e8610025f4bd7e6c9ddf',2172,724,'one arm against wall','1355','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a5c24802-e0fd-4c05-94f3-5411f7b2b52d

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Brust / Chest, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Einarmiger Wanddruck im Stand
Summary: Druck im Stütz dosieren
Purpose: Druck im Stütz dosieren
Setup: Nah vor einer festen Wand stehen, rechte Hand auf Schulterhöhe flach anlegen.
Starting position: Nah vor einer festen Wand stehen, rechte Hand auf Schulterhöhe flach anlegen.
Ordered execution: 1. Nah vor einer festen Wand stehen, rechte Hand auf Schulterhöhe flach anlegen.
2. Bei langen Armen das Gewicht leicht zur rechten Hand verlagern und sanft gegen die Wand drücken.
3. Aufrichten, Hand lösen und links wiederholen.
Finish and reset: Aufrichten, Hand lösen und links wiederholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Füße fest aufstellen; Nur wenig vorlehnen und weiteratmen
Quality criteria: Füße fest aufstellen. Nur wenig vorlehnen und weiteratmen.
Common mistakes and corrections: Kontrolle geht verloren. → Füße fest aufstellen. Beide Hände anlegen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur wenig vorlehnen und weiteratmen.
Prerequisites: Stoppsignal verstehen. Nur wenig vorlehnen und weiteratmen.
Fallback: Beide Hände anlegen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm wall press hold
Summary: Control pressure through one hand
Purpose: Control pressure through one hand
Setup: Stand close to a solid wall, right palm flat at shoulder height.
Starting position: Stand close to a solid wall, right palm flat at shoulder height.
Ordered execution: 1. Stand close to a solid wall, right palm flat at shoulder height.
2. Keep the right arm long, shift slightly towards the hand and press gently into the wall.
3. Stand tall, release the hand and repeat on the left.
Finish and reset: Stand tall, release the hand and repeat on the left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Plant both feet; Lean only slightly and keep breathing
Quality criteria: Plant both feet. Lean only slightly and keep breathing.
Common mistakes and corrections: Control is lost. → Plant both feet. Use both hands.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Lean only slightly and keep breathing.
Prerequisites: Understand the stop signal. Lean only slightly and keep breathing.
Fallback: Use both hands
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/backtilt-v1.png','c5bea42f0ceb41fba62388621cd6aa45ae1cfa0184a1dc7975c799687d1831e6',2172,724,'pelvic tilt','3147','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 17063f99-4696-4737-8224-245f6cd1cc95

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Core / Core, secondary: Hüfte / Hips, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Mobilisieren / Mobility

German exercise reference
Name: Becken kippen in Rückenlage
Summary: Kleine Beckenbewegungen wahrnehmen
Purpose: Kleine Beckenbewegungen wahrnehmen
Setup: Auf weicher trockener Fläche auf dem Rücken liegen, Knie gebeugt, Füße aufgestellt, Arme am Boden.
Starting position: Auf weicher trockener Fläche auf dem Rücken liegen, Knie gebeugt, Füße aufgestellt, Arme am Boden.
Ordered execution: 1. Auf weicher trockener Fläche auf dem Rücken liegen, Knie gebeugt, Füße aufgestellt, Arme am Boden.
2. Beim Ausatmen das Becken leicht kippen und den unteren Rücken dem Boden annähern.
3. Beim Einatmen in die entspannte Ausgangslage zurückkehren.
Finish and reset: Beim Einatmen in die entspannte Ausgangslage zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kopf ablegen; Gesäß bleibt auf dem Boden
Quality criteria: Kopf ablegen. Gesäß bleibt auf dem Boden.
Common mistakes and corrections: Kontrolle geht verloren. → Kopf ablegen. Nur den Atem beobachten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Gesäß bleibt auf dem Boden.
Prerequisites: Stoppsignal verstehen. Gesäß bleibt auf dem Boden.
Fallback: Nur den Atem beobachten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine pelvic tilt
Summary: Feel small pelvic movements
Purpose: Feel small pelvic movements
Setup: Lie on the back on dry soft ground, knees bent, feet flat and arms on the ground.
Starting position: Lie on the back on dry soft ground, knees bent, feet flat and arms on the ground.
Ordered execution: 1. Lie on the back on dry soft ground, knees bent, feet flat and arms on the ground.
2. Exhale and tilt pelvis slightly so the lower back moves closer to the ground.
3. Inhale and return to the relaxed starting position.
Finish and reset: Inhale and return to the relaxed starting position.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the head; Keep buttocks on the ground throughout
Quality criteria: Rest the head. Keep buttocks on the ground throughout.
Common mistakes and corrections: Control is lost. → Rest the head. Just notice breathing.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep buttocks on the ground throughout.
Prerequisites: Understand the stop signal. Keep buttocks on the ground throughout.
Fallback: Just notice breathing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/pushclimb-v1.png','463d3664b8b9527b9cac194e7df1997a67cbfab443c4336c88e3f5ddd7bc6847',2172,724,'push to run','3638','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1f933ee9-6b46-4353-bb6b-8246eee3ce0b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push, Laufen / Run

German exercise reference
Name: Liegestütz mit zwei Kniezügen
Summary: Stützen und Laufen am Boden verbinden
Purpose: Stützen und Laufen am Boden verbinden
Setup: Im hohen Stütz auf fester griffiger Fläche beginnen, Hände unter den Schultern.
Starting position: Im hohen Stütz auf fester griffiger Fläche beginnen, Hände unter den Schultern.
Ordered execution: 1. Im hohen Stütz auf fester griffiger Fläche beginnen, Hände unter den Schultern.
2. Einen kontrollierten Liegestütz ausführen und wieder hochdrücken.
3. Abwechselnd je ein Knie unter den Rumpf ziehen und in den stabilen Stütz zurückkehren.
Finish and reset: Abwechselnd je ein Knie unter den Rumpf ziehen und in den stabilen Stütz zurückkehren.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Ruhig weiteratmen; Vor den Kniezügen erst stabilisieren
Quality criteria: Ruhig weiteratmen. Vor den Kniezügen erst stabilisieren.
Common mistakes and corrections: Kontrolle geht verloren. → Ruhig weiteratmen. Nur zwei langsame Kniezüge im Vierfüßler.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Vor den Kniezügen erst stabilisieren.
Prerequisites: Stoppsignal verstehen. Vor den Kniezügen erst stabilisieren.
Fallback: Nur zwei langsame Kniezüge im Vierfüßler
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Push-up with two knee drives
Summary: Combine a press with running action on the ground
Purpose: Combine a press with running action on the ground
Setup: Begin in a high plank on firm non-slip ground, hands under shoulders.
Starting position: Begin in a high plank on firm non-slip ground, hands under shoulders.
Ordered execution: 1. Begin in a high plank on firm non-slip ground, hands under shoulders.
2. Perform one controlled push-up and press back up.
3. Draw one knee then the other under the torso and return to a stable high plank.
Finish and reset: Draw one knee then the other under the torso and return to a stable high plank.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep breathing freely; Steady the plank before knee drives
Quality criteria: Keep breathing freely. Steady the plank before knee drives.
Common mistakes and corrections: Control is lost. → Keep breathing freely. Only two slow knee drives on all fours.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Steady the plank before knee drives.
Prerequisites: Understand the stop signal. Steady the plank before knee drives.
Fallback: Only two slow knee drives on all fours
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/bandseat-v1.png','4a758a8f8f2bffc8742c9a8ef0cbe77acb86ca958168da3a418b424572669a71',2172,724,'resistance band seated hip abduction','3006','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f6f60ba2-2c2d-4cfd-8425-a89a61835e02

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 10; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Hüfte / Hips

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Knie öffnen im Sitz mit Miniband
Summary: Hüfte im Sitzen stabilisieren
Purpose: Hüfte im Sitzen stabilisieren
Setup: Auf einer festen niedrigen Box sitzen, Füße flach am Boden, leichtes geprüftes Miniband knapp über beiden Knien.
Starting position: Auf einer festen niedrigen Box sitzen, Füße flach am Boden, leichtes geprüftes Miniband knapp über beiden Knien.
Ordered execution: 1. Auf einer festen niedrigen Box sitzen, Füße flach am Boden, leichtes geprüftes Miniband knapp über beiden Knien.
2. Beide Knie ein kleines Stück gegen die Bandspannung öffnen, Füße bleiben stehen.
3. Knie langsam zur Ausgangsstellung führen und Band nach dem letzten Versuch im Sitzen abnehmen.
Finish and reset: Knie langsam zur Ausgangsstellung führen und Band nach dem letzten Versuch im Sitzen abnehmen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Aufrecht sitzen; Nur mit stabiler Box und intaktem leichtem Band üben
Quality criteria: Aufrecht sitzen. Nur mit stabiler Box und intaktem leichtem Band üben.
Common mistakes and corrections: Kontrolle geht verloren. → Aufrecht sitzen. Ohne Band leicht öffnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit stabiler Box und intaktem leichtem Band üben.
Prerequisites: Stoppsignal verstehen. Nur mit stabiler Box und intaktem leichtem Band üben.
Fallback: Ohne Band leicht öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated mini-band hip abduction
Summary: Steady hips in a seated position
Purpose: Steady hips in a seated position
Setup: Sit on a solid low exercise box with feet flat on the ground and a checked light loop just above both knees.
Starting position: Sit on a solid low exercise box with feet flat on the ground and a checked light loop just above both knees.
Ordered execution: 1. Sit on a solid low exercise box with feet flat on the ground and a checked light loop just above both knees.
2. Gently move knees apart against light resistance with feet planted.
3. Return knees slowly and after the last attempt remove the band while seated.
Finish and reset: Return knees slowly and after the last attempt remove the band while seated.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Sit tall; Use only a stable box and intact light band
Quality criteria: Sit tall. Use only a stable box and intact light band.
Common mistakes and corrections: Control is lost. → Sit tall. Open slightly without a band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use only a stable box and intact light band.
Prerequisites: Understand the stop signal. Use only a stable box and intact light band.
Fallback: Open slightly without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/runner-v1.png','0bb485aa12efc0f416a3ea85eae2fb7b4f3f6d3c2098e54a03dc9fb5e88d3bdf',2172,724,'runners stretch','1585','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c14b40da-ea9c-4d8b-b24e-5330a7dda9cc

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Waden / Calves, secondary: Hüftbeuger / Hip Flexors, secondary: Hüfte / Hips

Movement patterns: Ausfallschritt / Lunge, Dehnen / Stretch

German exercise reference
Name: Läuferdehnung im Schrittstand
Summary: Wade nach dem Laufen entspannen
Purpose: Wade nach dem Laufen entspannen
Setup: Auf ebenem griffigem Boden einen Fuß nach vorn stellen, beide Füße zeigen vorwärts.
Starting position: Auf ebenem griffigem Boden einen Fuß nach vorn stellen, beide Füße zeigen vorwärts.
Ordered execution: 1. Auf ebenem griffigem Boden einen Fuß nach vorn stellen, beide Füße zeigen vorwärts.
2. Vorderes Knie leicht beugen, Hände am vorderen Oberschenkel ablegen und hintere Ferse am Boden lassen.
3. Aufrichten, Füße zusammenführen und Seite wechseln.
Finish and reset: Aufrichten, Füße zusammenführen und Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schritt bei Bedarf verkürzen; Vorderes Knie folgt der Fußrichtung
Quality criteria: Schritt bei Bedarf verkürzen. Vorderes Knie folgt der Fußrichtung.
Common mistakes and corrections: Kontrolle geht verloren. → Schritt bei Bedarf verkürzen. Kleiner Schritt ohne Vorneigung.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Vorderes Knie folgt der Fußrichtung.
Prerequisites: Stoppsignal verstehen. Vorderes Knie folgt der Fußrichtung.
Fallback: Kleiner Schritt ohne Vorneigung
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Runner stretch in split stance
Summary: Relax the calf after running
Purpose: Relax the calf after running
Setup: On level non-slip ground step one foot forward with both feet pointing ahead.
Starting position: On level non-slip ground step one foot forward with both feet pointing ahead.
Ordered execution: 1. On level non-slip ground step one foot forward with both feet pointing ahead.
2. Bend front knee slightly, rest hands on front thigh and keep rear heel on the ground.
3. Stand tall, step together and change sides.
Finish and reset: Stand tall, step together and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Shorten stride as needed; Track front knee over the foot
Quality criteria: Shorten stride as needed. Track front knee over the foot.
Common mistakes and corrections: Control is lost. → Shorten stride as needed. Short step without leaning.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Track front knee over the foot.
Prerequisites: Understand the stop signal. Track front knee over the foot.
Fallback: Short step without leaning
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/boxleg-v1.png','5bcb05f3d3c29a9f3ce51fe07b4da4e509ba4d16038129270c8a333605fcb820',2172,724,'seated leg raise','0689','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6dc14742-7eba-49fd-9da4-d6735ce0ce1e

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 10; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Beinheben im Sitz auf der Box
Summary: Sitz stabilisieren und Beine führen
Purpose: Sitz stabilisieren und Beine führen
Setup: Auf einer kippsicheren niedrigen Box sitzen, beide Hände seitlich aufstützen, Füße am Boden.
Starting position: Auf einer kippsicheren niedrigen Box sitzen, beide Hände seitlich aufstützen, Füße am Boden.
Ordered execution: 1. Auf einer kippsicheren niedrigen Box sitzen, beide Hände seitlich aufstützen, Füße am Boden.
2. Beide Unterschenkel kontrolliert nach vorn anheben, Knie nur so weit strecken wie der Sitz stabil bleibt.
3. Knie wieder beugen und Füße leise aufsetzen.
Finish and reset: Knie wieder beugen und Füße leise aufsetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Oberkörper aufrecht halten; Bei Kippeln sofort abbrechen
Quality criteria: Oberkörper aufrecht halten. Bei Kippeln sofort abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Oberkörper aufrecht halten. Nur ein Bein strecken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Bei Kippeln sofort abbrechen.
Prerequisites: Stoppsignal verstehen. Bei Kippeln sofort abbrechen.
Fallback: Nur ein Bein strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated leg raise on box
Summary: Control the legs while sitting tall
Purpose: Control the legs while sitting tall
Setup: Sit on a solid stable low box, hands supporting at the sides and feet grounded.
Starting position: Sit on a solid stable low box, hands supporting at the sides and feet grounded.
Ordered execution: 1. Sit on a solid stable low box, hands supporting at the sides and feet grounded.
2. Slowly lift both lower legs forwards, straightening the knees only as far as the seated position stays stable.
3. Bend knees again and quietly set feet down.
Finish and reset: Bend knees again and quietly set feet down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep torso tall; Stop immediately if the box rocks
Quality criteria: Keep torso tall. Stop immediately if the box rocks.
Common mistakes and corrections: Control is lost. → Keep torso tall. Extend one leg at a time.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Stop immediately if the box rocks.
Prerequisites: Understand the stop signal. Stop immediately if the box rocks.
Fallback: Extend one leg at a time
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/wideseat-v1.png','2a2028f9690a6d8cb9f3c573e2555d15a1aa0e9cd41e9063a50d43630034021d',2172,724,'seated wide angle pose sequence','1587','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4de96cc5-bd11-412c-85b6-591abaaefe05

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Adduktoren / Adductors, secondary: Oberschenkel hinten / Hamstrings, secondary: Hüfte / Hips

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Kleine Vorneigung im Grätschsitz
Summary: Innenschenkel entspannen
Purpose: Innenschenkel entspannen
Setup: Auf trockenem Gras aufrecht sitzen, Beine bequem öffnen und Knie leicht beugen.
Starting position: Auf trockenem Gras aufrecht sitzen, Beine bequem öffnen und Knie leicht beugen.
Ordered execution: 1. Auf trockenem Gras aufrecht sitzen, Beine bequem öffnen und Knie leicht beugen.
2. Hände vor dem Körper ablegen und den Oberkörper aus der Hüfte ein wenig nach vorn neigen.
3. Wieder aufrichten und Beine locker zusammenführen.
Finish and reset: Wieder aufrichten und Beine locker zusammenführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Rücken lang lassen; Ohne Druck und ohne Wippen arbeiten
Quality criteria: Rücken lang lassen. Ohne Druck und ohne Wippen arbeiten.
Common mistakes and corrections: Kontrolle geht verloren. → Rücken lang lassen. Enger sitzen und aufrecht bleiben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Druck und ohne Wippen arbeiten.
Prerequisites: Stoppsignal verstehen. Ohne Druck und ohne Wippen arbeiten.
Fallback: Enger sitzen und aufrecht bleiben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Shallow seated straddle reach
Summary: Relax inner thighs
Purpose: Relax inner thighs
Setup: Sit tall on dry grass with legs comfortably apart and knees slightly bent.
Starting position: Sit tall on dry grass with legs comfortably apart and knees slightly bent.
Ordered execution: 1. Sit tall on dry grass with legs comfortably apart and knees slightly bent.
2. Rest hands on the ground in front and lean forward a little from the hips.
3. Sit tall again and gently bring legs together.
Finish and reset: Sit tall again and gently bring legs together.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep spine long; Avoid forcing or bouncing
Quality criteria: Keep spine long. Avoid forcing or bouncing.
Common mistakes and corrections: Control is lost. → Keep spine long. Sit narrower and stay tall.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid forcing or bouncing.
Prerequisites: Understand the stop signal. Avoid forcing or bouncing.
Fallback: Sit narrower and stay tall
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/sidebridge-v1.png','9057a1ef6b8b209dd8ece69be5e21c4d6674b04f60e3bcdc1d59092bf7efe6cc',2172,724,'side bridge hip abduction','1774','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d2615fb5-630d-4bb7-b3c4-3568d4d84171

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Gesäß / Glutes, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Seitstütz mit Beinheben
Summary: Seitliche Stabilität unter Bewegung halten
Purpose: Seitliche Stabilität unter Bewegung halten
Setup: Seitstütz auf dem Unterarm einnehmen, Ellenbogen unter der Schulter, Füße übereinander.
Starting position: Seitstütz auf dem Unterarm einnehmen, Ellenbogen unter der Schulter, Füße übereinander.
Ordered execution: 1. Seitstütz auf dem Unterarm einnehmen, Ellenbogen unter der Schulter, Füße übereinander.
2. Oberes Bein wenig anheben, unterer Fuß und Unterarm bleiben am Boden, Hüfte oben.
3. Beine schließen, Hüfte ablegen und Seite wechseln.
Finish and reset: Beine schließen, Hüfte ablegen und Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schulter aktiv stützen; Bei absinkendem Becken absetzen
Quality criteria: Schulter aktiv stützen. Bei absinkendem Becken absetzen.
Common mistakes and corrections: Kontrolle geht verloren. → Schulter aktiv stützen. Seitstütz mit unterem Knie am Boden.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Bei absinkendem Becken absetzen.
Prerequisites: Stoppsignal verstehen. Bei absinkendem Becken absetzen.
Fallback: Seitstütz mit unterem Knie am Boden
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Side plank with top leg lift
Summary: Keep a steady side support while moving
Purpose: Keep a steady side support while moving
Setup: Start in a forearm side plank with elbow below shoulder and feet stacked.
Starting position: Start in a forearm side plank with elbow below shoulder and feet stacked.
Ordered execution: 1. Start in a forearm side plank with elbow below shoulder and feet stacked.
2. Lift the top leg slightly with hips high, lower foot and forearm still grounded.
3. Stack feet, lower hips and change sides.
Finish and reset: Stack feet, lower hips and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Press through supporting shoulder; Stop if pelvis drops
Quality criteria: Press through supporting shoulder. Stop if pelvis drops.
Common mistakes and corrections: Control is lost. → Press through supporting shoulder. Side plank with bottom knee down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Stop if pelvis drops.
Prerequisites: Understand the stop signal. Stop if pelvis drops.
Fallback: Side plank with bottom knee down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/wristdown-v1.png','fd665f1bd0583304bee1fa2391cfaf3756bea63ab75fa8dbe6fae5fcbc7c7c23',2172,724,'side wrist pull stretch','0721','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 48bd675c-5cda-42d4-82cf-e2a42f3f8ca9

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Handrücken nach dem Greifen dehnen
Summary: Unterarm nach Griffarbeit lockern
Purpose: Unterarm nach Griffarbeit lockern
Setup: Aufrecht stehen und einen Arm locker schräg nach vorn strecken, Handfläche nach unten.
Starting position: Aufrecht stehen und einen Arm locker schräg nach vorn strecken, Handfläche nach unten.
Ordered execution: 1. Aufrecht stehen und einen Arm locker schräg nach vorn strecken, Handfläche nach unten.
2. Finger entspannt zum Boden zeigen lassen und mit der freien Hand den Handrücken leicht berühren.
3. Hand lösen, Handgelenk gerade stellen und wechseln.
Finish and reset: Hand lösen, Handgelenk gerade stellen und wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Ellenbogen locker lassen; Nicht an Fingern oder Hand ziehen
Quality criteria: Ellenbogen locker lassen. Nicht an Fingern oder Hand ziehen.
Common mistakes and corrections: Kontrolle geht verloren. → Ellenbogen locker lassen. Finger ohne Berührung sinken lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nicht an Fingern oder Hand ziehen.
Prerequisites: Stoppsignal verstehen. Nicht an Fingern oder Hand ziehen.
Fallback: Finger ohne Berührung sinken lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wrist extensor release after gripping
Summary: Relax forearm after grip work
Purpose: Relax forearm after grip work
Setup: Stand tall and extend one arm slightly forward, palm down.
Starting position: Stand tall and extend one arm slightly forward, palm down.
Ordered execution: 1. Stand tall and extend one arm slightly forward, palm down.
2. Let fingers point towards the ground and lightly touch the back of the hand with the free hand.
3. Release, straighten wrist and switch sides.
Finish and reset: Release, straighten wrist and switch sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep elbow soft; Do not pull the fingers or hand
Quality criteria: Keep elbow soft. Do not pull the fingers or hand.
Common mistakes and corrections: Control is lost. → Keep elbow soft. Let fingers drop without contact.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not pull the fingers or hand.
Prerequisites: Understand the stop signal. Do not pull the fingers or hand.
Fallback: Let fingers drop without contact
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/sidereach-v1.png','895b97ac9430ee40640b6a829aafaa6cde4e0369fcdb4bb057b185c57c73e2e7',2172,724,'side-to-side toe touch (male)','3213','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: db04ae8c-f526-402c-b8a5-2901d70610d0

Category and type: warmup; drill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Hüfte / Hips, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Mobilisieren / Mobility

German exercise reference
Name: Seitliches Greifen zum Knie
Summary: Rechts und links unterscheiden
Purpose: Rechts und links unterscheiden
Setup: Mit viel seitlichem Platz breit stehen und beide Arme seitlich öffnen.
Starting position: Mit viel seitlichem Platz breit stehen und beide Arme seitlich öffnen.
Ordered execution: 1. Mit viel seitlichem Platz breit stehen und beide Arme seitlich öffnen.
2. Rechte Hand zum rechten Knie führen, linke Hand bleibt seitlich ausgestreckt, beide Füße am Boden.
3. Zur Mitte zurückkehren und zur anderen Seite greifen.
Finish and reset: Zur Mitte zurückkehren und zur anderen Seite greifen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Blick nach vorn; Nur leicht neigen und nicht bis zum Fuß greifen
Quality criteria: Blick nach vorn. Nur leicht neigen und nicht bis zum Fuß greifen.
Common mistakes and corrections: Kontrolle geht verloren. → Blick nach vorn. Nur den Oberschenkel berühren.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur leicht neigen und nicht bis zum Fuß greifen.
Prerequisites: Stoppsignal verstehen. Nur leicht neigen und nicht bis zum Fuß greifen.
Fallback: Nur den Oberschenkel berühren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating side reach to knee
Summary: Distinguish left and right
Purpose: Distinguish left and right
Setup: Stand wide with clear space on each side and arms open sideways.
Starting position: Stand wide with clear space on each side and arms open sideways.
Ordered execution: 1. Stand wide with clear space on each side and arms open sideways.
2. Reach right hand towards right knee with left arm out to the side and both feet planted.
3. Return to centre and reach to the other side.
Finish and reset: Return to centre and reach to the other side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Look forward; Lean slightly without reaching for the foot
Quality criteria: Look forward. Lean slightly without reaching for the foot.
Common mistakes and corrections: Control is lost. → Look forward. Touch only the thigh.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Lean slightly without reaching for the foot.
Prerequisites: Understand the stop signal. Lean slightly without reaching for the foot.
Fallback: Touch only the thigh
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/seatedturn-v1.png','aca11f631897b5518625677c9f19c0b448088789b8ba4e5cdc9e87f581618ebd',2172,724,'spine twist','2329','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3031d06b-1af6-44e8-bb00-cbd32be70989

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Core / Core, secondary: Seitlicher Core / Obliques

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Brustkorb drehen im Sitz
Summary: Oberkörper unabhängig vom Becken drehen
Purpose: Oberkörper unabhängig vom Becken drehen
Setup: Auf trockenem Boden mit aufgestellten Füßen sitzen, Arme locker vor der Brust kreuzen.
Starting position: Auf trockenem Boden mit aufgestellten Füßen sitzen, Arme locker vor der Brust kreuzen.
Ordered execution: 1. Auf trockenem Boden mit aufgestellten Füßen sitzen, Arme locker vor der Brust kreuzen.
2. Brustkorb leicht zu einer Seite drehen, Knie zeigen weiter nach vorn.
3. Zur Mitte zurückkommen und zur anderen Seite drehen.
Finish and reset: Zur Mitte zurückkommen und zur anderen Seite drehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Aufrecht sitzen; Beide Füße und Sitzbeinhöcker am Boden lassen
Quality criteria: Aufrecht sitzen. Beide Füße und Sitzbeinhöcker am Boden lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Aufrecht sitzen. Kleine Drehung im Stand.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beide Füße und Sitzbeinhöcker am Boden lassen.
Prerequisites: Stoppsignal verstehen. Beide Füße und Sitzbeinhöcker am Boden lassen.
Fallback: Kleine Drehung im Stand
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated chest turn
Summary: Turn the chest independently of the pelvis
Purpose: Turn the chest independently of the pelvis
Setup: Sit tall on dry ground, knees bent, feet flat and arms loosely crossed on the chest.
Starting position: Sit tall on dry ground, knees bent, feet flat and arms loosely crossed on the chest.
Ordered execution: 1. Sit tall on dry ground, knees bent, feet flat and arms loosely crossed on the chest.
2. Turn the chest slightly to one side with knees pointing forwards.
3. Return to centre and turn to the other side.
Finish and reset: Return to centre and turn to the other side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Sit tall; Keep both feet and sitting bones grounded
Quality criteria: Sit tall. Keep both feet and sitting bones grounded.
Common mistakes and corrections: Control is lost. → Sit tall. Small turn standing.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep both feet and sitting bones grounded.
Prerequisites: Understand the stop signal. Keep both feet and sitting bones grounded.
Fallback: Small turn standing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: Clear front view. Frame 1 look straight ahead, frame 2 face and chest turn to the LEFT side of the image, frame 3 face and chest turn the opposite way to the RIGHT side of image. Both knees remain still.'),
  ('named/field/star-v1.png','5099ab2c35f82ae8401dce112e3394006e2f460c1f2ddbfa4a59d6d8ab56a913',2172,724,'star jump (male)','3223','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7bdb9154-36ed-421a-98fc-2e5190034844

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 10; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Gesäß / Glutes

Movement patterns: Springen / Jump, Landen / Land

German exercise reference
Name: Kleiner Sternsprung mit Standpause
Summary: Sprung und Landung trennen
Purpose: Sprung und Landung trennen
Setup: Auf ebener griffiger Fläche mit freiem Armraum hüftbreit stehen und leicht beugen.
Starting position: Auf ebener griffiger Fläche mit freiem Armraum hüftbreit stehen und leicht beugen.
Ordered execution: 1. Auf ebener griffiger Fläche mit freiem Armraum hüftbreit stehen und leicht beugen.
2. Niedrig abspringen, Arme und Beine kurz zum Stern öffnen.
3. Auf beiden Füßen hüftbreit weich landen und still stehen, bevor es weitergeht.
Finish and reset: Auf beiden Füßen hüftbreit weich landen und still stehen, bevor es weitergeht.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Knie in Fußrichtung führen; Nur einzeln springen und Landung abwarten
Quality criteria: Knie in Fußrichtung führen. Nur einzeln springen und Landung abwarten.
Common mistakes and corrections: Kontrolle geht verloren. → Knie in Fußrichtung führen. Stern mit Seitwärtsschritt ohne Sprung.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln springen und Landung abwarten.
Prerequisites: Stoppsignal verstehen. Nur einzeln springen und Landung abwarten.
Fallback: Stern mit Seitwärtsschritt ohne Sprung
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Small star jump with pause
Summary: Separate takeoff and landing
Purpose: Separate takeoff and landing
Setup: Stand hip-width on flat non-slip ground with clear arm space and dip gently.
Starting position: Stand hip-width on flat non-slip ground with clear arm space and dip gently.
Ordered execution: 1. Stand hip-width on flat non-slip ground with clear arm space and dip gently.
2. Jump low and briefly spread arms and legs into a star in the air.
3. Land softly on both feet hip-width apart and hold still before continuing.
Finish and reset: Land softly on both feet hip-width apart and hold still before continuing.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Align knees with toes; One jump at a time with a stable landing
Quality criteria: Align knees with toes. One jump at a time with a stable landing.
Common mistakes and corrections: Control is lost. → Align knees with toes. Step sideways into a star without jumping.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. One jump at a time with a stable landing.
Prerequisites: Understand the stop signal. One jump at a time with a stable landing.
Fallback: Step sideways into a star without jumping
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/sideleg-v1.png','8d7cb4accb9b343c87d1339964e14761cd6bccb8462a41bd4c79d49bcf45a298',2172,724,'straight leg outer hip abductor','1427','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: aff38db0-91db-4076-83a7-639775f42b63

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Core / Core, secondary: Hüfte / Hips

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Oberes Bein in Seitenlage heben
Summary: Hüfte seitlich stabilisieren
Purpose: Hüfte seitlich stabilisieren
Setup: Auf trockenem weichem Boden auf der Seite liegen, Kopf auf dem unteren Arm, beide Beine lang übereinander.
Starting position: Auf trockenem weichem Boden auf der Seite liegen, Kopf auf dem unteren Arm, beide Beine lang übereinander.
Ordered execution: 1. Auf trockenem weichem Boden auf der Seite liegen, Kopf auf dem unteren Arm, beide Beine lang übereinander.
2. Oberes Bein ein kleines Stück anheben, unteres Bein bleibt am Boden.
3. Beine wieder aufeinanderlegen und Seite wechseln.
Finish and reset: Beine wieder aufeinanderlegen und Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Zehenspitzen nach vorn richten; Becken nicht nach hinten rollen
Quality criteria: Zehenspitzen nach vorn richten. Becken nicht nach hinten rollen.
Common mistakes and corrections: Kontrolle geht verloren. → Zehenspitzen nach vorn richten. Oberes Bein nur entlasten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Becken nicht nach hinten rollen.
Prerequisites: Stoppsignal verstehen. Becken nicht nach hinten rollen.
Fallback: Oberes Bein nur entlasten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Side-lying upper leg raise
Summary: Steady the side of the hip
Purpose: Steady the side of the hip
Setup: Lie on one side on soft dry ground, head on the lower arm, both straight legs stacked.
Starting position: Lie on one side on soft dry ground, head on the lower arm, both straight legs stacked.
Ordered execution: 1. Lie on one side on soft dry ground, head on the lower arm, both straight legs stacked.
2. Raise only the upper leg a little while the lower leg stays on the ground.
3. Stack the legs again and change sides.
Finish and reset: Stack the legs again and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep toes facing forward; Avoid rolling the pelvis back
Quality criteria: Keep toes facing forward. Avoid rolling the pelvis back.
Common mistakes and corrections: Control is lost. → Keep toes facing forward. Just lighten the upper leg.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid rolling the pelvis back.
Prerequisites: Understand the stop signal. Avoid rolling the pelvis back.
Fallback: Just lighten the upper leg
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/kneewalk-v1.png','3afdd16c374ac135a0ca6d1ee5db13da137020085364d1f41aa18f8197246e8b',2087,754,'walking high knees lunge','3655','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 87aa817a-4cc4-47bf-b5b9-251b715d6891

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge, Gehen / Walk

German exercise reference
Name: Ausfallschritte mit Kniehub
Summary: Einbeinstand und Schritt verbinden
Purpose: Einbeinstand und Schritt verbinden
Setup: In einer eigenen freien Bahn stehen und ein Knie vor dem Körper anheben.
Starting position: In einer eigenen freien Bahn stehen und ein Knie vor dem Körper anheben.
Ordered execution: 1. In einer eigenen freien Bahn stehen und ein Knie vor dem Körper anheben.
2. Den angehobenen Fuß nach vorn setzen und beide Knie in einen kurzen Ausfallschritt beugen.
3. Über den vorderen Fuß aufrichten und das hintere Knie für den nächsten Schritt anheben.
Finish and reset: Über den vorderen Fuß aufrichten und das hintere Knie für den nächsten Schritt anheben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Oberkörper aufrecht halten; Abstand halten und nur in eine Richtung gehen
Quality criteria: Oberkörper aufrecht halten. Abstand halten und nur in eine Richtung gehen.
Common mistakes and corrections: Kontrolle geht verloren. → Oberkörper aufrecht halten. Langsam marschieren.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Abstand halten und nur in eine Richtung gehen.
Prerequisites: Stoppsignal verstehen. Abstand halten und nur in eine Richtung gehen.
Fallback: Langsam marschieren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Walking lunges with knee lift
Summary: Combine single-leg balance with stepping
Purpose: Combine single-leg balance with stepping
Setup: Stand in a clear lane of your own and lift one knee in front.
Starting position: Stand in a clear lane of your own and lift one knee in front.
Ordered execution: 1. Stand in a clear lane of your own and lift one knee in front.
2. Plant that foot ahead and bend both knees into a shallow lunge.
3. Rise over the front foot and lift the rear knee for the next step.
Finish and reset: Rise over the front foot and lift the rear knee for the next step.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep torso upright; Keep spacing and travel one way
Quality criteria: Keep torso upright. Keep spacing and travel one way.
Common mistakes and corrections: Control is lost. → Keep torso upright. March slowly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep spacing and travel one way.
Prerequisites: Understand the stop signal. Keep spacing and travel one way.
Fallback: March slowly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: Use a front view to show alternating knees. Frame 1 raise athlete''s right knee (image left), frame 2 that right foot planted ahead in a shallow lunge, frame 3 the right foot stays planted and athlete''s LEFT knee now rises (image right).'),
  ('named/field/widepull-v1.png','57efea9e47115bbf1bb9941d48119e6fe4432803b606726da00fbc9ea96cbc56',2172,724,'wide grip pull-up','1367','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 51be4c68-840b-40b1-a694-d016b7d67aa2

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Klimmzug mit etwas breiterem Obergriff
Summary: Zugtechnik am Reck festigen
Purpose: Zugtechnik am Reck festigen
Setup: Unter direkter Aufsicht eine geprüfte erreichbare Reckstange im Obergriff etwas weiter als schulterbreit fassen, ohne Sprung aktiv aushängen.
Starting position: Unter direkter Aufsicht eine geprüfte erreichbare Reckstange im Obergriff etwas weiter als schulterbreit fassen, ohne Sprung aktiv aushängen.
Ordered execution: 1. Unter direkter Aufsicht eine geprüfte erreichbare Reckstange im Obergriff etwas weiter als schulterbreit fassen, ohne Sprung aktiv aushängen.
2. Brust kontrolliert zur Stange ziehen, Kinn bei neutralem Kopf knapp über die Stange bringen.
3. Langsam absenken, Füße sicher aufsetzen und erst dann loslassen.
Finish and reset: Langsam absenken, Füße sicher aufsetzen und erst dann loslassen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Ohne Schwung ziehen; Nur bei sicherem Klimmzug und schmerzfreiem Griff starten
Quality criteria: Ohne Schwung ziehen. Nur bei sicherem Klimmzug und schmerzfreiem Griff starten.
Common mistakes and corrections: Kontrolle geht verloren. → Ohne Schwung ziehen. Im Stand Schulterblätter zusammenziehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur bei sicherem Klimmzug und schmerzfreiem Griff starten.
Prerequisites: Stoppsignal verstehen. Nur bei sicherem Klimmzug und schmerzfreiem Griff starten.
Fallback: Im Stand Schulterblätter zusammenziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Moderately wide overhand pull-up
Summary: Practise controlled pulling on a horizontal bar
Purpose: Practise controlled pulling on a horizontal bar
Setup: Under direct supervision take a slightly wider than shoulder-width overhand grip on a checked reachable bar and enter an active hang without jumping.
Starting position: Under direct supervision take a slightly wider than shoulder-width overhand grip on a checked reachable bar and enter an active hang without jumping.
Ordered execution: 1. Under direct supervision take a slightly wider than shoulder-width overhand grip on a checked reachable bar and enter an active hang without jumping.
2. Pull chest towards the bar under control until chin just clears it with head neutral.
3. Lower slowly, plant feet securely and only then release.
Finish and reset: Lower slowly, plant feet securely and only then release.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Pull without swinging; Only start with a controlled pull-up and pain-free grip
Quality criteria: Pull without swinging. Only start with a controlled pull-up and pain-free grip.
Common mistakes and corrections: Control is lost. → Pull without swinging. Draw shoulder blades together standing.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Only start with a controlled pull-up and pain-free grip.
Prerequisites: Understand the stop signal. Only start with a controlled pull-up and pain-free grip.
Fallback: Draw shoulder blades together standing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/field/wind-v1.png','f2fe77ea8741c618d0825833b13be53c227e8a192c97ab500dba5dcb8cbcb597',2172,724,'wind sprints','0858','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 425e373e-b7bb-44d0-810a-6b9e29d3b5f5

Category and type: running; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Waden / Calves, secondary: Gesäß / Glutes

Movement patterns: Laufen / Run

German exercise reference
Name: Kurze Tempoläufe mit Gehpause
Summary: Lauftempo kontrolliert wechseln
Purpose: Lauftempo kontrolliert wechseln
Setup: Nach dem Aufwärmen auf einer freien geraden Laufbahn mit genügend Auslauf locker anlaufen.
Starting position: Nach dem Aufwärmen auf einer freien geraden Laufbahn mit genügend Auslauf locker anlaufen.
Ordered execution: 1. Nach dem Aufwärmen auf einer freien geraden Laufbahn mit genügend Auslauf locker anlaufen.
2. Auf kurzer Strecke zügig und kontrolliert laufen, Arme locker mitnehmen.
3. Über mehrere Schritte auslaufen, gehen und erst vollständig erholt erneut starten.
Finish and reset: Über mehrere Schritte auslaufen, gehen und erst vollständig erholt erneut starten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Keine Maximalsprints; Eine Person je Bahn und freier Auslauf
Quality criteria: Keine Maximalsprints. Eine Person je Bahn und freier Auslauf.
Common mistakes and corrections: Kontrolle geht verloren. → Keine Maximalsprints. Locker traben und gehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Eine Person je Bahn und freier Auslauf.
Prerequisites: Stoppsignal verstehen. Eine Person je Bahn und freier Auslauf.
Fallback: Locker traben und gehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short fast runs with walk recovery
Summary: Practise controlled pace changes
Purpose: Practise controlled pace changes
Setup: After warming up jog into a clear straight track lane with ample run-out space.
Starting position: After warming up jog into a clear straight track lane with ample run-out space.
Ordered execution: 1. After warming up jog into a clear straight track lane with ample run-out space.
2. Run briskly under control for a short stretch with relaxed arm drive.
3. Ease off over several steps, walk and only start again when fully recovered.
Finish and reset: Ease off over several steps, walk and only start again when fully recovered.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: No all-out sprints; One person per lane with a clear run-out
Quality criteria: No all-out sprints. One person per lane with a clear run-out.
Common mistakes and corrections: Control is lost. → No all-out sprints. Easy jog and walk.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. One person per lane with a clear run-out.
Prerequisites: Understand the stop signal. One person per lane with a clear run-out.
Fallback: Easy jog and walk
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
INSERT INTO schema_migrations(version,name) VALUES (101,'field_movements');
