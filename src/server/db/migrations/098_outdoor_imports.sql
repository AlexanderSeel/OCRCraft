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
  AND e.suitable_for_kids AND e.suitable_for_youth AND e.suitable_for_adults
  AND de.level_1='Übersetzung ausstehend: Bewegungsweg verkürzen oder Last reduzieren.'
  AND en.level_1='Shorten the range of motion or reduce the load.'
  AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
    AND r.source_type='dataset' AND r.provider IN ('hasaneyldrm/exercises-dataset','exercisedb.dev'))
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=e.id::VARCHAR)
  AND NOT EXISTS (SELECT 1 FROM exercise_training_goals g WHERE g.exercise_id=e.id);

UPDATE exercises SET suitable_for_kids=NULL,suitable_for_youth=NULL,suitable_for_adults=NULL
WHERE id IN (SELECT id FROM raw_imports);

-- Proposed club thresholds, never a content release. Bind by original source,
-- canonical name and both original translations. Skip edited and archived rows.
CREATE TEMP TABLE import_proposals AS
SELECT e.id,p.*,IF(p.risk='medium','direct','increased') AS supervision,
  IF(p.risk='medium','intermediate','beginner') AS difficulty,
  IF(p.laterality='locomotion' OR p.risk='medium','large','medium') AS space_requirement,
  IF(p.material='',30,60) AS setup_seconds
FROM (VALUES
  ('ankle','1368','ankle circles','12b2cca404c2e00826d6e5ad6927489374ef93e6c89bfdda732b26df67cd0031',6,'warmup','mobility','mobility','mobility,coordination','mobility','ankles-feet,calves','alternating','multiplanar',4,'','low','low'),
  ('reach','1685','squat to overhead reach','44a5e42a884da17ba27abcf4ba7479bbc0da2abfb1dc50ddbe4d3431c35689da',6,'main','strength','strength','coordination,strength','squat,brace','glutes,quadriceps,shoulders','bilateral','sagittal',4,'','low','low'),
  ('abduction','0710','side hip abduction','bc116efc9e09b15b3ab07bafad0d629f57e2e50971db3d5d141eb1e477c19e5c',6,'main','skill','balance-agility','balance,coordination','balance,brace','glutes,hips,ankles-feet','alternating','frontal',4,'','low','low'),
  ('archer','3669','standing archer','ebc0072f74e620d4c537dd4aba3b7e25f84adf6ab81be400d2e242b463f3e287',6,'warmup','mobility','mobility','mobility,coordination','rotate,brace','upper-back,shoulders,core','alternating','transverse',4,'','low','low'),
  ('side','0794','standing lateral stretch','8cf55143a1d1f8b03bd4ef641451b29c9295773f689fa9e7018e52718019499d',6,'cooldown','mobility','cooldown','mobility,recovery','stretch','obliques,core','alternating','frontal',4,'','low','low'),
  ('butterfly','1494','butterfly yoga pose','3ebb928e924b52380e534c6d1fd3cc13bc59ddf3c7d46f46fadb82e9c5f4e57b',6,'cooldown','mobility','cooldown','mobility,recovery','stretch','adductors,hips','bilateral','frontal',4,'','low','low'),
  ('wrist','1428','wrist circles','2a935a337f7a4f1087ad6a9bb4f30ad9cb743841083aead52a4c6403b142f90b',6,'warmup','mobility','mobility','mobility,coordination','mobility','forearms-grip','bilateral','multiplanar',4,'','low','low'),
  ('stride','3656','short stride run','986bff00f3496c6797e579c0110d0ce4e6ff927968bccc5deda35acfb1230b6d',8,'main','endurance','running','endurance,coordination','run','calves,quadriceps,ankles-feet','locomotion','sagittal',4,'','moderate','low'),
  ('stretch','1576','leg up hamstring stretch','0d2a95363bc93232d6f9f097150b26b68e778e7574ff7ede5478cf7a0a5c2fe1',8,'cooldown','mobility','cooldown','mobility,recovery','stretch','hamstrings,hips','alternating','sagittal',4,'','low','low'),
  ('deadbug','0276','dead bug','da7ae2836a8cb3f68c344416248393f08b22724c340b561edfb607901fdaac75',8,'main','strength','core','coordination,strength','brace','core,hip-flexors,shoulders','alternating','sagittal',4,'','low','low'),
  ('bear','3360','bear crawl','50393cb347161800e24c01ec6c53ae397d1c73ea405d0de74b9a5edd984c2b40',8,'main','skill','ocr-skill','ocr_technique,coordination','crawl,brace','shoulders,core,hips','locomotion','sagittal',4,'','low','low'),
  ('incline','0493','incline push-up','46f30dc8c3927eeebf65e91ebbcd621b7b8451d8dd5354a9aa90077a4f3e0b5e',8,'main','strength','strength','strength,strength_endurance','push,brace','chest,triceps,core','bilateral','sagittal',1,'box','low','low'),
  ('worm','3698','inchworm v. 2','82a3b87fa1ccfce1e0f0508dadbff4748c8fdd0ff0e3d7b25b2dd0040ba2b2bc',8,'warmup','drill','warmup','coordination,mobility','crawl,hinge,brace','core,shoulders,hamstrings','locomotion','sagittal',4,'','low','low'),
  ('skip','2612','jump rope','8b2a2eebc0205fda7f235c2fed2c6c653a13b4b1fe93b8c78b63b919997f532e',9,'main','endurance','balance-agility','coordination,endurance','jump,land','calves,ankles-feet,forearms-grip','bilateral','sagittal',1,'rope','moderate','medium'),
  ('calf','1387','one leg floor calf raise','aeab14f6866ae304bc653befcf305c86cbdd971a5431c6a5e7fd2b3fe037c413',9,'main','strength','strength','strength,balance','balance','calves,ankles-feet','alternating','sagittal',1,'wall','low','low'),
  ('lunge','3470','forward lunge (male)','d1a2e19be1eef1a4033ab11b21559c026308bf935a03e6a1c15efc6a5c8d2db3',10,'main','strength','strength','strength,balance','lunge,brace','quadriceps,glutes,core','alternating','sagittal',4,'','low','low'),
  ('climber','0630','mountain climber','e189e908efee48b2b3dcbd78ca80e8ac482f320dc3089f5d3de04c8461c94561',10,'main','strength','core','strength_endurance,coordination','brace,run','core,shoulders,hip-flexors','alternating','sagittal',4,'','low','low'),
  ('monster','0628','monster walk','90abc96712708030fbac26f8bae1f12acb2d200363bdb6feabdb843b32e413f9',10,'main','strength','strength','strength,balance','walk,brace','glutes,hips','locomotion','frontal',1,'resistance-band','low','medium'),
  ('twist','1686','squat to overhead reach with twist','dc9af0401ae4b7773107d4f909e9ebdc064514b223df1806b1eb5fd3a0297633',10,'main','drill','balance-agility','coordination,balance','squat,rotate','glutes,obliques,shoulders','alternating','multiplanar',4,'','low','low'),
  ('wall','3636','high knee against wall','3a65f55750675f09075da3e7efe2bf98b640b5c20f1b99967ee91121e4cb5e43',10,'warmup','drill','warmup','coordination,ocr_technique','run,brace','hip-flexors,core,calves','alternating','sagittal',1,'wall','moderate','low'),
  ('broad','1472','forward jump','16f07184e80c6b19eaabfa1b872fd61a83972760c47c04e62041a543e58a32b8',10,'main','skill','balance-agility','coordination,balance','jump,land','glutes,quadriceps,ankles-feet','bilateral','sagittal',2,'','moderate','medium'),
  ('skater','3361','skater hops','1307aef43c4b5f4290ea166d5736428ac14dd6e63870f8b5a0dada5b4bb640a3',12,'main','skill','balance-agility','coordination,balance','jump,land','glutes,quadriceps,ankles-feet','alternating','frontal',2,'','moderate','medium'),
  ('reverse','1687','posterior step to overhead reach','5deff2555799d06236631e6834f00f83c9018d4804b29245f0fd8edcf1f1108f',10,'main','strength','strength','balance,strength','lunge,brace','glutes,quadriceps,shoulders','alternating','sagittal',4,'','low','low'),
  ('curl','0872','reverse crunch','dfc6983f569f06a626d01dc73c0184805d835ecfadca28d768695d86ef247050',12,'main','strength','core','strength,coordination','brace','abs,core','bilateral','sagittal',4,'','low','low'),
  ('situp','3679','sit-up with arms on chest','9ee4541cd88311af90934f3ef36405942f20168543a327a28ef01debbd700c14',12,'main','strength','core','strength_endurance,coordination','brace','abs,hip-flexors','bilateral','sagittal',4,'','low','low'),
  ('wide','1311','wide hand push up','c51b5377d09b5cbdceea2058ac896167fcea1e5e8f848f7d5b35b720140f66f4',12,'main','strength','strength','strength,strength_endurance','push,brace','chest,triceps,shoulders','bilateral','sagittal',4,'','low','medium'),
  ('pushside','0664','push-up to side plank','2bc335ca003f62a278e762ff24f245b8af9d4841a0328cd29c6152108de1e8b1',14,'main','strength','core','strength,balance','push,rotate,brace','core,shoulders,chest','alternating','multiplanar',2,'','low','medium'),
  ('neutral','0651','pull up (neutral grip)','a2adf5508b97ea3b7dedfe6de408b7f12612254dd7a94f9b8e4c77ce885a08a5',14,'main','strength','grip-rig','strength,grip','pull,hang','lats,forearms-grip,biceps','bilateral','sagittal',1,'pullup-bar','low','medium'),
  ('jump','0513','jump squat v. 2','60379868bf7d33938be6849e067088a5f9442ae6307eecf12d437e06d9507123',14,'main','strength','strength','strength,coordination','jump,land,squat','glutes,quadriceps,calves','bilateral','sagittal',2,'','high','medium')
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
  ('ankle','de','Fußkreisen im Sitz','Fußgelenke mobilisieren','Auf trockenem Boden sitzen, Beine lang, Hände hinter dem Körper abstützen.','Eine Ferse leicht lösen und mit dem Fuß kleine Kreise zeichnen.','Richtung wechseln, absetzen und die andere Seite bewegen.','Knie ruhig halten','Kein Druck am Endpunkt','Fußspitze heben und senken','Etwas größere Kreise'),
  ('ankle','en','Seated ankle circles','Mobilise ankles','Sit on dry ground with legs long and hands supporting you from behind.','Lift one heel slightly and draw small circles with the foot.','Reverse, lower the heel and switch feet.','Keep the knee still','Never force the end range','Point and flex the foot','Slightly larger circles'),
  ('reach','de','Kniebeuge mit Hochstrecken','Beine und Arme koordinieren','Schulterbreit stehen, Raum über dem Kopf prüfen.','Hüfte leicht nach hinten unten führen, dann aufstehen und beide Arme anheben.','Arme senken, Füße am Boden lassen und neu ausrichten.','Knie folgen den Fußspitzen','Ohne Hohlkreuz strecken','Mini-Kniebeuge ohne Armhub','Beim Aufrichten kurz innehalten'),
  ('reach','en','Squat to overhead reach','Coordinate legs and arms','Stand shoulder-width with clear space overhead.','Sit back into a shallow squat, stand and reach both arms up.','Lower arms, keep feet down and reset.','Track knees over toes','Reach without arching','Mini squat without reaching','Pause briefly when upright'),
  ('abduction','de','Seitliches Beinheben im Stand','Standbein stabilisieren','Mit seitlichem Abstand stehen, Hände an den Hüften.','Gewicht auf links verlagern und das rechte Bein ein Stück seitlich anheben.','Fuß leise absetzen und wechseln.','Becken waagerecht halten','Oberkörper bleibt aufrecht','Fuß seitlich auftippen','Bein kurz ruhig halten'),
  ('abduction','en','Standing side leg raise','Steady the supporting leg','Stand with lateral clearance and hands on hips.','Shift onto the left foot and lift the right leg slightly sideways.','Lower quietly and change sides.','Keep hips level','Stay upright','Tap to the side','Hold the leg steady briefly'),
  ('archer','de','Bogenschütze ohne Gerät','Brustkorb sanft drehen','Mit beidseitig freiem Armraum stehen, beide Arme nach vorne strecken.','Eine Hand nach hinten öffnen und den Brustkorb sanft mitdrehen.','Beide Hände nach vorne führen und die Seite wechseln.','Becken ruhig halten','Ohne Schwung öffnen','Nur einen Arm leicht öffnen','Geöffnet ruhig ausatmen'),
  ('archer','en','Standing archer reach','Mobilise the upper trunk','Stand with clear space to each side and reach forward with both arms.','Open one arm back and turn the chest gently with it.','Bring hands forward and alternate sides.','Keep hips still','Open without momentum','Open one arm slightly','Breathe out while open'),
  ('side','de','Seitneigung im Stand','Flanke locker dehnen','Mit Platz für beide Arme stehen, Knie locker, Arme seitwärts öffnen.','Oberkörper leicht nach rechts neigen, beide Füße belastet lassen.','Langsam aufrichten und links wiederholen.','Brust zeigt nach vorn','Nicht federn','Hände an die Hüften legen','Seitlich einen Atemzug verweilen'),
  ('side','en','Standing side bend','Ease into a side stretch','Stand with knees soft and arms open in clear space.','Lean slightly right with weight on both feet.','Return slowly and repeat left.','Keep chest forward','Do not bounce','Place hands on hips','Stay for one easy breath'),
  ('butterfly','de','Schmetterlingssitz','Innenseiten der Oberschenkel entspannen','Auf trockenem Boden sitzen, Fußsohlen zusammenführen.','Füße locker halten, Knie ohne Druck zur Seite sinken lassen.','Knie zusammenführen und Beine locker ausstrecken.','Wirbelsäule lang lassen','Nie auf die Knie drücken','Füße weiter vorn abstellen','Zwei ruhige Atemzüge halten'),
  ('butterfly','en','Seated butterfly','Relax the inner thighs','Sit on dry ground with soles together.','Hold feet lightly and allow knees to open without pressure.','Bring knees together and relax the legs.','Sit tall','Never press on knees','Move feet farther forward','Hold for two easy breaths'),
  ('wrist','de','Handgelenkkreisen','Hände auf Stütz und Griff vorbereiten','Aufrecht stehen und Arme locker nach vorne führen.','Mit lockeren Fäusten kleine Kreise aus den Handgelenken zeichnen.','Richtung wechseln, dann Finger entspannen.','Unterarme ruhig halten','Fäuste nicht fest pressen','Finger öffnen und schließen','In beide Richtungen gleichmäßig kreisen'),
  ('wrist','en','Wrist circles','Prepare wrists for support and grip','Stand upright and hold arms loosely in front.','With loose fists draw small circles from the wrists.','Reverse direction and relax fingers.','Keep forearms still','Do not clench','Open and close fingers','Circle evenly both ways'),
  ('stride','de','Kurzer Schritt auf der Laufbahn','Schrittfrequenz kontrollieren','Auf einer ebenen freien Bahn mit Auslauf locker am Platz anlaufen.','In kurzen leichten Schritten vorwärts laufen, Arme locker mitnehmen.','Zum Gehen abbremsen und außen zurückgehen.','Leise unter dem Körper aufsetzen','Getrennte Bahnen, kein Überholen','Kurze Gehschritte','Rhythmus etwas länger halten'),
  ('stride','en','Short-stride run','Control stride rhythm','Jog gently in place on a clear level lane with space to slow down.','Run forward with short light steps and relaxed arms.','Ease into walking and return outside the lane.','Land quietly under the body','Separate lanes and no overtaking','Short walking steps','Maintain rhythm slightly longer'),
  ('stretch','de','Beinrückseite in Rückenlage dehnen','Oberschenkelrückseite entspannen','Auf weichem trockenem Boden auf dem Rücken liegen, ein Bein aufstellen.','Anderen Oberschenkel von hinten halten und das Knie sanft öffnen.','Wieder beugen, Fuß abstellen und wechseln.','Kopf ablegen','Nie am Knie ziehen','Knie deutlich gebeugt lassen','Kurz ruhig in der Position atmen'),
  ('stretch','en','Supine hamstring stretch','Ease hamstring tension','Lie on your back on dry soft ground with one foot planted.','Support the other thigh from behind and gently extend the knee.','Bend again, lower the foot and switch.','Rest the head','Never pull on the knee','Keep the knee bent','Breathe easily in position'),
  ('deadbug','de','Dead Bug diagonal','Rumpf bei Arm- und Beinbewegung stabilisieren','Auf trockenem Boden in Rückenlage Arme anheben und Beine rechtwinklig beugen.','Einen Arm und das gegenüberliegende Bein langsam Richtung Boden strecken.','Zur Mitte zurückkehren und diagonal wechseln.','Rippen ruhig halten','Bei abhebendem Rücken Weg kürzen','Nur eine Ferse auftippen','Kurz vor der Rückkehr halten'),
  ('deadbug','en','Contralateral dead bug','Steady the trunk as limbs move','Lie on dry ground with arms up and legs bent at right angles.','Slowly extend one arm and the opposite leg towards the ground.','Return to centre and alternate diagonals.','Keep ribs steady','Shorten reach if back arches','Tap one heel only','Pause before returning'),
  ('bear','de','Bärengang diagonal','Gegengleiche Schritte unter Last koordinieren','Auf einer freien weichen Bahn im Vierfüßlerstand beginnen, Hände unter den Schultern.','Knie knapp anheben und mit gegenüberliegender Hand und Fuß klein vorgehen.','Nach wenigen Schritten Knie ablegen und Bahn seitlich räumen.','Rücken lang halten','Keine Steine, Abstand nach vorn','Auf Händen und Knien krabbeln','Einen ruhigen Schritt ergänzen'),
  ('bear','en','Diagonal bear crawl','Coordinate opposite limbs in support','Start on all fours on a clear soft lane with hands below shoulders.','Hover knees low and advance opposite hand and foot together in small steps.','After a few steps lower knees and exit to the side.','Keep back long','Check for stones and leave space ahead','Crawl on hands and knees','Add a controlled step'),
  ('incline','de','Liegestütz an fester Box','Druckkraft am erhöhten Stütz üben','Eine rutschfeste kippsichere Box prüfen, Hände schulterbreit auflegen und zurücktreten.','Körper in einer Linie zur Box senken und gleichmäßig wegdrücken.','Zur Box gehen und Hände lösen.','Ellbogen schräg zurückführen','Nur einzeln an geprüfter Box','Im Stand an der Wand drücken','Absenken verlangsamen'),
  ('incline','en','Incline box push-up','Practise pressing from elevated support','Check a fixed non-slip box, set hands shoulder-width and step back.','Lower in a straight line towards the box and press away evenly.','Step towards the box and release hands.','Angle elbows back','One person per checked box','Press against a wall while standing','Slow the lowering phase'),
  ('worm','de','Raupengang','Vom Hüftknick in den Stütz wechseln','Auf einer sauberen freien Bahn stehen, Knie locker, Hüfte beugen und Hände absetzen.','Mit den Händen vorwandern, nur bis zum stabilen hohen Stütz.','Füße in kleinen Schritten heranführen und langsam aufrichten.','Knie bei Bedarf beugen','Kein Hohlkreuz im Stütz','Nur Hüftknick im Stand','Im Stütz kurz stabilisieren'),
  ('worm','en','Walking inchworm','Practise moving from hinge to support','Stand on a clear clean lane, soften knees, hinge and place hands down.','Walk hands forward only as far as a steady high plank.','Step feet in and rise slowly.','Bend knees as needed','Avoid arching in support','Standing hinge only','Pause in stable support'),
  ('skip','de','Seilspringen mit Grundsprung','Seildrehung und Landung abstimmen','Passendes Springseil hinter den Füßen, rundum und oben einen vollen Seilkreis freihalten.','Seil aus den Handgelenken vorwärts drehen, mit beiden Füßen knapp überspringen.','Leise landen, Seil anhalten und neu beginnen.','Knie weich lassen','Nur Springseil, keine Kletterseile','Ohne Seil im Takt steigen','Zwei ruhige Sprünge verbinden'),
  ('skip','en','Basic jump rope','Coordinate rope and landing','Use a fitted skipping rope behind the feet with a full clear arc all around and overhead.','Turn the rope forward from the wrists and hop just high enough with both feet.','Land softly, stop the rope and reset.','Keep knees soft','Skipping rope only, no climbing ropes','Step in rhythm without rope','Connect two gentle hops'),
  ('calf','de','Wadenheben einbeinig mit Wandstütz','Fußgelenk unter Last stabilisieren','Vor einer festen Wand stehen, Hände auflegen und einen Fuß leicht lösen.','Ferse des Standbeins langsam anheben, Ballen am Boden lassen.','Ferse kontrolliert senken, dann Seite wechseln.','Fuß nicht nach außen kippen','Nur auf ebener Fläche','Beidbeinig heben','Ferse langsamer absenken'),
  ('calf','en','Supported single-leg calf raise','Steady the loaded ankle','Stand facing a stable wall, place hands on it and lift one foot slightly.','Slowly lift the standing heel while keeping the forefoot grounded.','Lower the heel smoothly and change sides.','Keep the ankle from rolling out','Use level ground only','Lift both heels together','Lower the heel more slowly'),
  ('lunge','de','Ausfallschritt vorwärts','Vorwärtsschritt kontrolliert abbremsen','Aufrecht mit einer freien Schrittlänge vor dem Körper stehen.','Auf zwei gedachten Schienen vortreten und beide Knie leicht beugen.','Über den vorderen Fuß zurückdrücken und wechseln.','Vordere Ferse unten lassen','Knie in Fußrichtung führen','Nur vorwärts tippen','In der Schrittstellung kurz halten'),
  ('lunge','en','Alternating forward lunge','Control forward deceleration','Stand tall with a clear stride ahead.','Step forward on two imaginary tracks and soften both knees.','Push back through the front foot and switch.','Keep front heel down','Track knee over the foot','Tap forward only','Pause in the split stance'),
  ('climber','de','Bergsteiger im Wechsel','Schritte im Stütz koordinieren','Hohen Stütz auf griffigem Boden einnehmen, Hände unter den Schultern.','Ein Knie kontrolliert nach vorne führen und den Fuß wieder zurücksetzen.','Seite wechseln und bei nachlassender Spannung Knie absetzen.','Becken ruhig halten','Ohne Sprung wechseln','Im Stand marschieren','Zwei Wechsel fließend verbinden'),
  ('climber','en','Controlled mountain climber','Coordinate steps in support','Set a high plank on firm ground with hands under shoulders.','Bring one knee forward under control and step the foot back.','Alternate and lower knees when tension fades.','Keep hips steady','Switch without jumping','March in place','Link two smooth switches'),
  ('monster','de','Seitgang mit Miniband','Hüfte seitlich stabilisieren','Intaktes leichtes Miniband um beide Knöchel legen, Knie locker, seitlich Platz schaffen.','Kleinen Seitwärtsschritt machen und den anderen Fuß kontrolliert nachsetzen.','Richtung wechseln, zum Abnehmen des Bands hinsetzen.','Füße parallel lassen','Bei Stolpern sofort stoppen','Ohne Band seitwärts gehen','Zwei kleine Schritte verbinden'),
  ('monster','en','Lateral mini-band walk','Stabilise hips laterally','Fit an intact light loop around both ankles, soften knees and clear the side path.','Take a small side step then bring the other foot along under control.','Change direction and sit down to remove the band.','Keep feet parallel','Stop immediately if stumbling','Side step without band','Link two small steps'),
  ('twist','de','Kniebeuge mit Strecken und Drehen','Aufrichten und Drehen trennen','Mit freiem Armraum schulterbreit stehen.','Flach beugen, aufstehen, Arme heben und den Brustkorb leicht zur Seite drehen.','Zur Mitte zurückkehren, Arme lösen und die Richtung wechseln.','Erst im Stand drehen','Knie nicht verdrehen','Nur aufrichten und strecken','Kurz in der Mitte stoppen'),
  ('twist','en','Squat with reach and turn','Separate rising and turning','Stand shoulder-width with clear arm space.','Squat shallowly, stand, raise arms and turn the chest slightly to one side.','Return to centre, lower arms and change direction.','Turn only when standing','Never twist the knees','Rise and reach only','Pause briefly in the middle'),
  ('wall','de','Kniehub an der Wand','Kniehub bei stabilem Stütz üben','Beide Hände an eine feste Wand legen und etwas zurücktreten.','Ein Knie anheben, den Fuß absetzen und den anderen Fuß lösen.','Ruhig in den Stand kommen und Abstand zur Wand lösen.','Hände rutschfest aufsetzen','Nicht abspringen','Im freien Stand marschieren','Wechsel gleichmäßiger verbinden'),
  ('wall','en','Wall knee drive','Practise knee drive with stable support','Place hands against a solid wall and step back slightly.','Drive one knee up, place the foot down and lift the other.','Come to a stop and step up to the wall.','Use a secure hand position','Do not jump','March upright','Connect the changes smoothly'),
  ('broad','de','Standweitsprung mit Stopp','Nach vorn springen und stabil landen','Eigene freie Landebahn prüfen, aus dem Stand leicht beugen und Arme zurücknehmen.','Kurz nach vorne springen und auf beiden Füßen weich landen.','Gleichgewicht halten, dann seitlich austreten.','Landung zuerst ohne Sprung zeigen','Kein Weitenvergleich oder Folgesprung','Vorsteigen und stoppen','Landeposition länger halten'),
  ('broad','en','Standing broad jump and stick','Practise a stable forward landing','Check a separate landing lane, dip gently and take arms back.','Jump a short distance forward and land softly on both feet.','Hold balance then step out to the side.','Demonstrate the landing without a jump first','No distance contests or rebound jumps','Step forward and stop','Hold the landing longer'),
  ('skater','de','Skatersprung mit Pause','Seitliche Landung stabilisieren','Mit freiem Raum zu beiden Seiten leicht in die Knie gehen.','Kurz seitlich springen und auf dem äußeren Bein weich landen, andere Fußspitze hinten auftippen.','Erst stabilisieren, dann zurückwechseln.','Knie über dem Fuß ausrichten','Kein schneller Rücksprung','Seitlich steigen und tippen','Vor dem Wechsel kurz balancieren'),
  ('skater','en','Skater hop and stick','Steady a lateral landing','Soften knees with space clear on both sides.','Hop a short distance sideways and land softly on the outside leg, tapping the other toes behind.','Stabilise first then change direction.','Track knee over foot','No rapid rebound','Step and tap sideways','Balance briefly before switching'),
  ('reverse','de','Rückwärtsschritt mit Armheben','Rückwärtsschritt und Armhub abstimmen','Platz hinter dem Körper und über Kopf prüfen, aufrecht stehen.','Auf einem Fuß nach hinten treten, Knie flach beugen und Arme bequem anheben.','Vorderen Fuß belasten, zurückkommen und wechseln.','Becken nach vorn ausrichten','Rippen nicht hochschieben','Rückwärts tippen ohne Armhub','In Schrittstellung kurz halten'),
  ('reverse','en','Reverse lunge and reach','Coordinate stepping back and reaching','Check space behind and overhead, then stand tall.','Step one foot back, bend knees slightly and raise arms comfortably.','Press through the front foot, return and alternate.','Face hips forward','Keep ribs down','Tap back without reaching','Pause briefly in the split stance'),
  ('curl','de','Umgekehrter Crunch','Becken kontrolliert einrollen','Auf trockenem weichem Boden liegen, Arme seitlich, Beine im rechten Winkel anheben.','Ausatmen und das Becken nur leicht von der Unterlage rollen.','Langsam ablegen und Füße nacheinander abstellen.','Nacken locker lassen','Beine nicht schwingen','Becken kippen, Füße aufgestellt','Langsamer abrollen'),
  ('curl','en','Reverse crunch','Practise a controlled pelvic curl','Lie on soft dry ground, arms by sides and legs bent at right angles.','Exhale and curl the pelvis just off the ground.','Lower slowly and put one foot down at a time.','Relax the neck','Never swing the legs','Tilt pelvis with feet planted','Uncurl more slowly'),
  ('situp','de','Aufrollen mit gekreuzten Armen','Rumpf kontrolliert aufrichten','In Rückenlage Füße aufstellen, Arme vor der Brust kreuzen.','Ausatmen und Oberkörper langsam in Richtung Knie aufrollen.','Ohne Schwung zurückrollen und Kopf ablegen.','Füße nicht festhalten lassen','Bei Rückenbeschwerden abbrechen','Nur Schultern leicht lösen','Absenken bewusst verlangsamen'),
  ('situp','en','Cross-arm sit-up','Control trunk flexion','Lie on your back with feet planted and arms crossed at chest.','Exhale and roll the torso slowly towards the knees.','Roll down without momentum and rest the head.','Keep feet unrestrained','Stop for back discomfort','Lift shoulders slightly only','Slow the lowering phase'),
  ('wide','de','Breiter Liegestütz','Druckkraft mit breiterem Stütz üben','Im hohen Stütz Hände auf griffigem Boden etwas breiter als die Schultern setzen.','Brust kontrolliert nur bis zur stabilen Tiefe absenken.','In einer Linie hochdrücken und Knie absetzen.','Schultern nicht hochziehen','Keine extreme Griffbreite','Liegestütz an der Wand','Absenken leicht verlangsamen'),
  ('wide','en','Wide push-up','Practise pressing with wider support','Start in a high plank with hands slightly beyond shoulders on non-slip ground.','Lower the chest only as far as stable control allows.','Press up as a unit and lower knees.','Keep shoulders away from ears','Avoid an extreme hand width','Wall push-up','Lower a little slower'),
  ('pushside','de','Liegestütz zum Seitstütz','Druck und seitlichen Stütz verbinden','Auf griffigem Boden in den hohen Stütz gehen, seitlichen Armraum prüfen.','Einen kontrollierten Liegestütz ausführen, dann auf eine Hand verlagern und seitlich öffnen.','Beide Hände aufsetzen und erst stabil die Seite wechseln.','Stützschulter aktiv halten','Nur mit sicherem Liege- und Seitstütz','Seitstütz mit unterem Knie am Boden','Seitposition kurz halten'),
  ('pushside','en','Push-up to side plank','Combine pressing with lateral support','Set a high plank on firm ground with clear space to each side.','Complete a controlled push-up, shift onto one hand and open sideways.','Replace both hands and steady yourself before alternating.','Keep the supporting shoulder active','Require a steady push-up and side plank first','Side support with lower knee grounded','Pause in side support'),
  ('neutral','de','Klimmzug im Parallelgriff','Zugkraft an parallelen Griffen üben','Niedrige feste Parallelgriffe und freien Boden prüfen. Ohne Sprung greifen, Handflächen zueinander.','Aus aktivem Hang kontrolliert hochziehen, Kinn ohne Vorstrecken über Griffhöhe bringen.','Langsam absenken und erst mit sicherem Bodenkontakt lösen.','Kein Kipping oder Abspringen','Nur einzeln mit direkter Aufsicht und sicherem Aktivhang','Fußunterstützt ziehen','Oben kurz stabil halten'),
  ('neutral','en','Neutral-grip pull-up','Train pulling on parallel handles','Check low fixed parallel handles and clear ground. Grip without jumping, palms facing.','Pull smoothly from an active hang until chin clears the handles without reaching the neck.','Lower slowly and release only once feet are secure.','No kipping or dropping','One at a time with direct supervision and a stable active hang','Pull with foot support','Pause briefly at the top'),
  ('jump','de','Kniebeugensprung mit Landestopp','Absprung und Landung kontrollieren','Ebene griffige Fläche und Kopffreiheit prüfen, Knie leicht beugen.','Beidbeinig niedrig abspringen und in einer weichen Kniebeuge landen.','Landung halten, aufstehen und neu ansetzen.','Knie folgen den Füßen','Keine Seriensprünge unter Ermüdung','Ohne Sprung aufrichten','Landung länger halten'),
  ('jump','en','Squat jump and stick','Control take-off and landing','Check level ground, traction and overhead clearance, then dip gently.','Jump low off both feet and land in a soft squat.','Hold the landing, stand up and reset.','Track knees over feet','No repeated jumps under fatigue','Stand without jumping','Hold the landing longer')
) t(code,locale,title,aim,start_pose,action_text,finish,cue1,cue2,easy,challenge) USING(code);

-- The original canonical ID, source records, media and session references stay intact.
UPDATE exercises e SET category=p.category,default_phase=p.phase,min_age=p.age,
  risk_level=p.risk,exercise_type=p.kind,difficulty=p.difficulty,impact_level=p.impact,
  coordination_complexity=IF(p.risk='medium','complex','moderate'),progression_required=true,
  laterality=p.laterality,movement_plane=p.plane,supervision=p.supervision,
  space_requirement=p.space_requirement,setup_seconds=p.setup_seconds,transition_seconds=30,
  station_capacity=p.capacity,max_simultaneous_participants=p.capacity,
  supports_reps=true,supports_seconds=true,supports_minutes=true,supports_rounds=true,
  supports_metres=p.code IN ('stride','bear'),default_duration_seconds=60,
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

INSERT OR IGNORE INTO exercise_training_phases SELECT id,phase FROM import_proposals;
INSERT OR IGNORE INTO exercise_training_goals SELECT id,unnest(string_split(goals,',')) FROM import_proposals;
INSERT OR IGNORE INTO exercise_movement_patterns SELECT id,unnest(string_split(patterns,',')) FROM import_proposals;
DELETE FROM exercise_body_regions WHERE exercise_id IN (SELECT id FROM import_proposals);
INSERT INTO exercise_body_regions SELECT id,region,IF(region=split_part(regions,',',1),'primary','secondary')
  FROM import_proposals,unnest(string_split(regions,',')) v(region);
INSERT OR IGNORE INTO exercise_ocr_skills SELECT id,
  CASE WHEN code='neutral' THEN 'grip-hang' WHEN code IN ('bear','stride','worm') THEN 'locomotion-transition'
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

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE import_coaching;
DROP TABLE import_proposals;
DROP TABLE raw_imports;
COMMIT;
-- DuckDB requires the data changes to be committed before recreating indexes.
CREATE INDEX IF NOT EXISTS exercises_category_idx ON exercises(category);
CREATE INDEX IF NOT EXISTS exercises_default_phase_idx ON exercises(default_phase);
INSERT INTO schema_migrations(version,name) VALUES (98,'outdoor_imports');
