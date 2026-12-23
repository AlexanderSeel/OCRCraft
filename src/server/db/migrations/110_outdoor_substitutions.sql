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
-- Proposed club thresholds, never a content release. Bind by original source,
-- canonical name and both original translations. Skip edited and archived rows.
CREATE TEMP TABLE import_proposals AS
SELECT e.id,p.*,IF(p.risk='medium','direct','increased') AS supervision,
  IF(p.risk='medium','intermediate','beginner') AS difficulty,
  IF(p.laterality='locomotion' OR p.risk='medium','large','medium') AS space_requirement,
  IF(p.material='',30,60) AS setup_seconds
FROM (VALUES
  ('sidecurl','1769','bodyweight side lying biceps curl','36d9bb9f2f304a88eb3eac164e7a6ca83f5fbf53294ec75ad409bc5a62417791',6,'warmup','mobility','mobility','mobility,coordination','mobility','biceps,forearms-grip','unilateral','sagittal',1,'mat','low','low'),
  ('crossreach','1405','back pec stretch','6bd4601e7e2ea6cd9bdd850f2ef38f76fecab88d34b0bd15e40ef29757b9413a',6,'warmup','mobility','mobility','mobility,coordination','mobility','upper-back,shoulders','bilateral','sagittal',4,'','low','low'),
  ('hipwall','3292','elevator','11a74143dc8c130b7efb9a8393a4ffc1fc88be8eb5b85863654ccef12921d2c9',6,'warmup','skill','balance-agility','coordination,balance','hinge','hamstrings,glutes,core','bilateral','sagittal',1,'wall','low','low'),
  ('sphinxlow','1362','sphinx','4408e5ec029926efc6364427faef098649f5fb5b38c669fd9ef9ea1a1fc089fe',8,'cooldown','mobility','cooldown','mobility,recovery','mobility','upper-back,lower-back,shoulders','bilateral','sagittal',1,'mat','low','low'),
  ('seatedlean','1363','spine stretch','007d202ada23fa42861eb4a306b17250599b2971964af79ebcd1735ce295969f',8,'warmup','skill','core','coordination,strength_endurance','brace','abs,hip-flexors,core','bilateral','sagittal',1,'mat','low','low'),
  ('rollbridge','1422','inclined style pelvic tilt into bridge','c18f6de9b5f0640e9fa5ffb996fd2d42e664f8e28a4e5624b177f92140fc0339',9,'main','strength','core','coordination,strength_endurance','hinge,brace','glutes,hamstrings,abs','bilateral','sagittal',1,'mat','low','low'),
  ('diagonalleg','3214','arms apart circular toe touch (male)','4e6be4000c4c4305b3a395795ed2f5aa88fb88772eb00c146aa920209260cd51',6,'warmup','mobility','mobility','mobility,coordination','hinge,rotate','hamstrings,obliques,upper-back','alternating','multiplanar',4,'','low','low'),
  ('softjog','0684','run (equipment)','fa65d2c2207ba9548f33a6ac59fc41f8f0c97e89b9144499e6de8bbb9bf9cedc',6,'warmup','endurance','running','endurance,coordination','run','calves,quadriceps,hip-flexors','alternating','sagittal',4,'','moderate','low'),
  ('wallsplit','2368','split squats','3e324c291d94dadcb0087940fc1fece5ce2ac7ac92efd1c6fb019fad69ae7a4b',10,'main','strength','strength','strength,balance','lunge,balance','quadriceps,glutes,calves,core','unilateral','sagittal',1,'wall','low','low'),
  ('tuck','0871','tuck crunch','ea120236c788e9fada6bff9d10b230c351ce96a5d06dd1cb37d6e78bea29d02e',12,'main','strength','core','strength_endurance,coordination','brace','abs,hip-flexors,core','bilateral','sagittal',1,'mat','low','medium'),
  ('bearhinge','0044','barbell good morning','bf36351f4817a47ca4b5bb446e867e943787408a4020c1a8542b900c3fa18fda',14,'main','strength','strength','strength,coordination','hinge,brace','hamstrings,glutes,core,lower-back','bilateral','sagittal',1,'sandbag','low','medium'),
  ('backbell','0381','dumbbell rear lunge','e6679ce2417a36355f1b03a059fa40fbd3f74146729aef28bf94d3966511e7b4',14,'main','strength','strength','strength,balance','lunge,balance','quadriceps,glutes,calves,core','alternating','sagittal',1,'kettlebell','low','medium'),
  ('bagrow','0027','barbell bent over row','c1ff6d7828f816167ddcf64d037b3bd988903e7eb952c7da723f5754f928d9ae',14,'main','strength','strength','strength,grip','pull,hinge,brace','upper-back,lats,biceps,forearms-grip,core','bilateral','sagittal',1,'sandbag','low','medium'),
  ('boxbell','0291','dumbbell bench squat','47ec839a74ac6219481416e61205fdcf0069a4c3ecf7b58e451a851294d6f919',14,'main','strength','strength','strength,coordination','squat,brace','quadriceps,glutes,hamstrings,core','bilateral','sagittal',1,'kettlebell','low','medium'),
  ('kickstand','1757','dumbbell single leg deadlift','4712a327bf189cc15c90b8113cd2e90d394fcc5d476036439a0584866f29631b',16,'main','strength','strength','strength,balance','hinge,balance','hamstrings,glutes,core,forearms-grip','unilateral','sagittal',1,'kettlebell','low','medium'),
  ('boxstep','0431','dumbbell step-up','181ab47dc68a8ce09d0dc133a9f73e03dc2a88d68d15c1f3031a195b58c883f7',16,'main','strength','strength','strength,balance','balance,lunge','quadriceps,glutes,calves,core','unilateral','sagittal',1,'kettlebell','low','medium'),
  ('twocurl','0868','cable curl','1f1e0dc405d9add86762b1ff105f5bdbdcaddbeba40afd393050e231f64f680a',12,'main','strength','strength','strength,grip','pull','biceps,forearms-grip','bilateral','sagittal',1,'resistance-band','low','medium'),
  ('bandlateral','0178','cable lateral raise','aed5df079bb5655017d11ec50c0aec7103d697c156ed27190668686f1a8adb1d',14,'main','strength','strength','strength_endurance,coordination','push','shoulders,upper-back,core','bilateral','frontal',1,'resistance-band','low','medium'),
  ('overcurl','0206','cable reverse curl','de4925dedf25b9902c9ac843d64d91add1d4deb2dad7d8f7ad391c417fb9c42d',14,'main','strength','grip-rig','strength,grip','pull','forearms-grip,biceps','bilateral','sagittal',1,'resistance-band','low','medium'),
  ('bandrow','0189','cable one arm bent over row','e5596d890ebc35917bbea90312a27e875a88ff3d496b46028d73f2c884282acc',14,'main','strength','strength','strength,grip','pull,hinge','lats,upper-back,biceps,forearms-grip,core','unilateral','sagittal',1,'resistance-band','low','medium')
) p(code,source_id,original,digest,age,phase,kind,category,goals,patterns,regions,laterality,plane,capacity,material,impact,risk)
JOIN raw_imports e ON p.original=e.canonical_name
JOIN exercise_environment_reviews env ON env.exercise_id=e.id AND ((env.review_status='catalog' AND env.reviewed_by IS NULL) OR (p.material IN ('kettlebell','sandbag','resistance-band') AND env.review_status='approved' AND env.reason LIKE 'Studio-/Provider-Gerät%'))
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||instructions,'' ORDER BY locale)) AS digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=e.id AND t.digest=p.digest
WHERE EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
  AND r.source_url='https://github.com/hasaneyldrm/exercises-dataset#'||p.source_id)
  AND (p.code NOT IN ('boxbell','boxstep') OR EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key='box' AND NOT eq.archived))
  AND (p.material='' OR EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key=p.material AND NOT eq.archived))
  AND NOT EXISTS (SELECT 1 FROM exercise_equipment m JOIN equipment q ON q.id=m.equipment_id
    WHERE m.exercise_id=e.id AND q.seed_key NOT IN ('external-body-weight',p.material))
  AND NOT EXISTS (SELECT 1 FROM exercise_outdoor_variant_equipment m JOIN equipment q ON q.id=m.equipment_id
    WHERE m.exercise_id=e.id AND q.seed_key NOT IN ('external-body-weight',p.material))
QUALIFY count(*) OVER (PARTITION BY p.code)=1;

CREATE TEMP TABLE import_coaching AS
SELECT p.*,t.* EXCLUDE(code),
  CASE WHEN p.material='resistance-band' THEN IF(locale='de','Band auf Schäden prüfen und unter der ganzen Schuhsohle sichern. ','Inspect the band and secure it beneath the entire sole. ') WHEN p.material IN ('kettlebell','sandbag') THEN IF(locale='de','Zuerst ohne Last üben. Nur mit leichter Last unter direkter Aufsicht. ','Rehearse unloaded first. Only use a light load under direct supervision. ') ELSE '' END||IF(locale='de','Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. ',
    'Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. ')||cue2||'.' AS safety,
  IF(locale='de','Kurze Versuche im eigenen Tempo. Vor dem Wechsel vollständig erholen.',
    'Use short attempts at your own pace. Recover fully before rotating.') AS rest
FROM import_proposals p JOIN (VALUES
  ('sidecurl','de','Armbeugen in Seitenlage','Den Ellenbogen ohne Last bewegen','Auf der linken Seite liegen, Kopf auf dem linken Arm, rechter Arm lang am Körper.','Die rechte Hand zur Schulter führen, der Oberarm bleibt an der Seite.','Den Arm langsam strecken und danach die Seite wechseln.','Nacken locker lassen','Ellenbogen am Rumpf halten','Im Sitzen beugen','Beim Strecken langsam bis drei zählen'),
  ('sidecurl','en','Side-lying elbow bend','Move the elbow without a weight','Lie on the left side with the head on the left arm and the right arm straight along the body.','Bend the right elbow to bring the hand toward the shoulder, upper arm still at the side.','Straighten the arm slowly and then change sides.','Relax the neck','Keep elbow against torso','Bend the arm while seated','Count slowly to three as the arm straightens'),
  ('crossreach','de','Überkreuz nach vorne greifen','Schulterblätter gleiten lassen','Aufrecht stehen und die Arme vor der Brust nach vorne strecken.','Die Unterarme locker kreuzen und die Hände nach vorne schieben, der obere Rücken wird leicht rund.','Die Arme lösen und mit dem anderen Arm oben wiederholen.','Die Schultern tief lassen','Finger nicht verschränken','Hände parallel lassen','Am Ende des Greifens ruhig ausatmen'),
  ('crossreach','en','Crossed forearm reach','Let the shoulder blades glide','Stand tall with arms extended forward at chest height.','Loosely cross the forearms and reach forward, gently rounding the upper back.','Uncross and repeat with the other arm on top.','Keep shoulders low','Leave fingers unlocked','Keep hands parallel','Exhale slowly at the end of the reach'),
  ('hipwall','de','Hüftknick zur Wand','Die Hüfte gezielt zurückführen','Mit dem Rücken eine Handbreit vor einer festen Wand stehen, Hände an der Hüfte.','Die Knie leicht beugen und das Gesäß zurückführen, bis es die Wand sacht berührt. Der Oberkörper neigt sich mit.','Mit beiden Füßen am Boden wieder aufrichten.','Rücken lang lassen','Wand nur leicht berühren','Näher an die Wand rücken','Den Kontakt einen Atemzug halten'),
  ('hipwall','en','Hip hinge to wall','Learn to send the hips back','Stand a hand width in front of a solid wall facing away from it, hands on hips.','Soften the knees and send hips back until the buttocks lightly touch the wall as the torso tips forward.','Stand tall with both feet grounded.','Keep spine long','Touch the wall lightly','Start closer to the wall','Pause in contact for one breath'),
  ('sphinxlow','de','Kleine Sphinx auf den Unterarmen','Den Brustkorb aus der Bauchlage anheben','In Bauchlage auf der Matte beide Unterarme parallel ablegen, Ellenbogen etwas vor den Schultern.','Unterarme leicht in den Boden drücken und das Brustbein ein wenig vor und hoch führen.','Die Brust langsam wieder ablegen.','Blick schräg zum Boden','Becken am Boden lassen','Die Brust nur nach vorne schieben','Oben einen Atemzug bleiben'),
  ('sphinxlow','en','Low sphinx on forearms','Raise the chest from prone','Lie face down on a mat, forearms parallel with elbows slightly forward of shoulders.','Press forearms lightly into the ground and draw the breastbone slightly forward and up.','Slowly lower the chest back down.','Gaze diagonally down','Keep pelvis grounded','Only reach the chest forward','Pause at the top for one breath'),
  ('seatedlean','de','Zurücklehnen im Langsitz mit Handstütz','Das Zurücklehnen kontrollieren','Aufrecht auf der Matte sitzen, Beine vorne lang und Hände hinter der Hüfte aufstützen.','Mit langem Rücken langsam ein kleines Stück nach hinten lehnen und dabei die Ellenbogen leicht beugen.','Über die Hände wieder in den aufrechten Sitz finden.','Brustbein angehoben lassen','Nicht in die Schultern sinken','Die Knie etwas beugen','Kurz vor dem Aufrichten innehalten'),
  ('seatedlean','en','Supported lean back in long sitting','Control a small backward lean','Sit upright on the mat, legs long in front and hands planted behind the hips.','Lean back a small distance with a long spine, allowing a slight bend in the elbows.','Use the hands to return to tall sitting.','Keep the chest lifted','Do not sink into the shoulders','Bend the knees slightly','Pause briefly before sitting up'),
  ('rollbridge','de','Vom Beckenkippen zur kleinen Brücke','Becken und Hüfte nacheinander bewegen','Auf der Matte in Rückenlage beide Füße aufstellen und die Arme seitlich ablegen.','Beim Ausatmen das Becken erst leicht kippen und dann die Hüfte in eine niedrige Brücke heben.','Die Hüfte langsam absenken und die Beckenkippung lösen.','Die Rippen unten halten','Kopf ruhig ablegen','Nur das Becken kippen','Die beiden Bewegungen durch eine kurze Pause trennen'),
  ('rollbridge','en','Pelvic tilt into a low bridge','Sequence the pelvic tilt and hip lift','Lie on the back on a mat with knees bent, feet flat and arms by the sides.','Exhale, gently tilt the pelvis first, then lift the hips into a low bridge.','Lower the hips slowly and release the tilt.','Keep ribs down','Let the head rest still','Only tilt the pelvis','Pause between the tilt and lift'),
  ('diagonalleg','de','Diagonal zum Schienbein greifen','Hüftknick und kleine Drehung verbinden','Im breiten Stand die Arme seitlich ausbreiten und die Knie weich lassen.','Die Hüfte zurückschieben und mit der rechten Hand zum linken Schienbein greifen, der linke Arm bleibt seitlich.','Wieder aufrichten, dann die andere Seite üben.','Nur so weit greifen wie angenehm','Ohne Schwung drehen','Nur bis zum Oberschenkel greifen','Beim Aufrichten langsam bis drei zählen'),
  ('diagonalleg','en','Diagonal reach toward shin','Combine a hip hinge with a small turn','Stand wide with arms out to the sides and knees soft.','Send hips back and reach the right hand toward the left shin, keeping the left arm out to the side.','Stand up again before changing sides.','Reach only as far as comfortable','Turn without bouncing','Reach only to the thigh','Count to three while returning upright'),
  ('softjog','de','Locker auf der Stelle traben','Im eigenen Rhythmus warm werden','Mit Platz zu den Nachbarn aufrecht stehen und beide Ellenbogen beugen.','Locker auf der Stelle traben, dabei das rechte Knie leicht anheben und den linken Arm vorführen.','Sanft aufsetzen und mit linkem Knie und rechtem Arm wechseln.','Schultern locker lassen','Leise aufsetzen','Auf der Stelle gehen','Das Tempo auf ein Zeichen leicht wechseln'),
  ('softjog','en','Easy jog in place','Warm up at an individual rhythm','Stand with space around you and both elbows bent.','Jog gently in place with a small right knee lift and the left arm forward.','Land softly and alternate to left knee and right arm forward.','Let shoulders relax','Make quiet foot contacts','March in place','Vary the pace slightly on a signal'),
  ('wallsplit','de','Kniebeuge im Schrittstand mit Wandstütz','Kraft im Schrittstand aufbauen','Mit der linken Hand eine feste Wand berühren, rechter Fuß vorn und linke Ferse angehoben.','Beide Knie ein Stück beugen und die Hüfte senkrecht absenken. Beide Füße bleiben an ihrem Platz.','Wieder hochdrücken und nach dem Durchgang die Seite wechseln.','Vordere Ferse am Boden halten','Vorderes Knie folgt der Fußrichtung','Weniger tief gehen','Das Absenken verlangsamen'),
  ('wallsplit','en','Wall-supported split squat','Build strength in a split stance','Touch a solid wall with the left hand, right foot forward and left heel lifted.','Bend both knees a little and lower the hips vertically with both feet staying in place.','Press back up and switch sides after the set.','Ground the front heel','Track front knee over toes','Reduce the depth','Slow down the descent'),
  ('tuck','de','Kompakter Crunch mit Kniezug','Rumpf und Beine kontrolliert annähern','Auf der Matte in Rückenlage die Füße aufstellen, beide Arme zeigen neben den Oberschenkeln nach vorne.','Beim Ausatmen beide Knie heranziehen und die Schulterblätter wenig abheben, die Hände greifen zu den Knien.','Füße und Schultern ruhig ablegen.','Nacken lang lassen','Keinen Schwung holen','Füße am Boden lassen','Das Absenken auf drei Zählzeiten verteilen'),
  ('tuck','en','Compact crunch with knee tuck','Bring torso and legs closer under control','Lie on the back on a mat, feet flat and arms reaching forward beside the thighs.','Exhale, draw both knees in and lift the shoulder blades slightly, reaching toward the knees.','Set feet and shoulders down softly.','Keep neck long','Avoid momentum','Keep feet down','Take three counts to lower'),
  ('bearhinge','de','Hüftknick mit Sandsack vor der Brust','Die Hüfte unter leichter Last beugen','Aufrecht stehen und einen leichten Sandsack mit beiden Armen dicht vor der Brust halten.','Bei weichen Knien das Gesäß zurückführen und den langen Oberkörper etwas vorneigen.','Die Füße in den Boden drücken und aus der Hüfte aufrichten.','Den Sandsack am Körper lassen','Den Rücken lang halten','Die Hände ohne Last vor der Brust kreuzen','Bei der Vorneigung kurz innehalten'),
  ('bearhinge','en','Bear-hug sandbag hinge','Hinge at the hips under light load','Stand tall hugging a light sandbag horizontally against the chest with both arms.','With knees soft, send the hips back and tip the long torso slightly forward.','Press feet into the ground and stand tall from the hips.','Keep the bag close','Keep the spine long','Cross arms at the chest without a load','Pause briefly in the hinge'),
  ('backbell','de','Rückwärtsschritt mit Kettlebell vor der Brust','Einen Schritt zurück kontrolliert abbremsen','Mit freiem Platz nach hinten aufrecht stehen, eine leichte Kettlebell mit beiden Händen vor der Brust halten.','Mit dem rechten Fuß zurücktreten und beide Knie etwas beugen, die linke Ferse bleibt unten.','Über den linken Fuß zurück in den Stand drücken und danach wechseln.','Die Last nahe der Brust halten','Vorderes Knie folgt der Fußrichtung','Ohne Last nur nach hinten tippen','In der Schrittstellung kurz pausieren'),
  ('backbell','en','Goblet reverse lunge','Control the landing of a backward step','Stand with clear space behind, holding one light kettlebell by the horns at the chest.','Step back with the right foot and bend both knees a little, keeping the left heel down.','Push through the left foot to stand again before switching sides.','Keep the load near the chest','Track the front knee over the foot','Tap back without weight','Pause briefly in the split stance'),
  ('bagrow','de','Vorgebeugtes Rudern mit Sandsack','Mit stabiler Hüfte zur Körpermitte ziehen','Mit weichen Knien nach vorne neigen und einen leichten Sandsack mit beiden Händen an den Griffen unter den Schultern halten.','Beide Ellenbogen nach hinten führen und den Sandsack zum Bauch ziehen.','Den Sandsack langsam absenken, die Hüfte bleibt hinten.','Keine Schwungbewegung','Griffe und Nähte vorher prüfen','Die Bewegung ohne Last üben','Oben kurz halten'),
  ('bagrow','en','Bent-over sandbag row','Pull toward the torso with steady hips','Hinge forward with knees soft, holding a light sandbag by its two handles below the shoulders.','Drive both elbows back to draw the bag toward the abdomen.','Lower the bag slowly while keeping the hips back.','Avoid swinging','Check the handles and seams first','Rehearse empty-handed','Pause briefly at the top'),
  ('boxbell','de','Kniebeuge mit Kettlebell bis zur Box','Die Tiefe der Kniebeuge kontrollieren','Mit einer standsicheren hohen Box direkt hinter den Beinen eine leichte Kettlebell beidhändig vor der Brust halten.','Knie und Hüfte beugen, bis das Gesäß die Box leicht berührt. Auf den Füßen bleiben.','Mit beiden Füßen gleichmäßig in den Boden drücken und aufstehen.','Nicht auf die Box fallen lassen','Die Box gegen Verrutschen sichern','Ohne Last eine höhere Box verwenden','Die Abwärtsbewegung verlangsamen'),
  ('boxbell','en','Kettlebell box touch squat','Control squat depth','Stand with a stable high box directly behind the legs, holding one light kettlebell at the chest in both hands.','Bend knees and hips until the buttocks lightly touch the box, keeping weight on the feet.','Press through both feet evenly to stand up.','Avoid dropping onto the box','Secure the box against sliding','Use a higher box with no load','Slow the lowering phase'),
  ('kickstand','de','Hüftknick mit Kettlebell und Stützfuß','Die Beinrückseite einseitig belasten','Den linken Fuß flach aufstellen und die rechte Fußspitze knapp dahinter absetzen. Eine leichte Kettlebell rechts halten.','Die Hüfte nach hinten führen, die Kettlebell bis auf Kniehöhe sinken lassen. Der linke Fuß trägt das meiste Gewicht.','Aus der Hüfte wieder aufrichten. Vor dem Seitenwechsel die Last abstellen.','Becken gerade halten','Hintere Fußspitze bleibt am Boden','Ohne Last beginnen','Beim Absenken bis drei zählen'),
  ('kickstand','en','Kickstand kettlebell hinge','Load one side of the posterior chain','Stand on a flat left foot with the right toes just behind it, holding a light kettlebell in the right hand.','Send the hips back and lower the bell to knee height with most of the weight over the left foot.','Stand tall from the hips. Set the bell down before changing sides.','Keep hips square','Keep rear toes grounded','Begin without a load','Lower over three counts'),
  ('boxstep','de','Niedriger Aufstieg mit Kettlebell','Einen niedrigen Aufstieg mit Zusatzlast beherrschen','Den rechten Fuß ganz auf eine niedrige rutschfeste Box setzen, eine leichte Kettlebell beidhändig vor der Brust halten.','Über den rechten Fuß hochdrücken und den linken Fuß sicher danebenstellen.','Mit dem linken Fuß langsam zurück auf den Boden steigen. Nach dem Satz wechseln.','Die ganze Sohle aufsetzen','Vorher Stand und Tragfähigkeit der Box prüfen','Ohne Last eine flache Stufe verwenden','Auf der Box kurz stabil stehen'),
  ('boxstep','en','Low kettlebell step-up','Control a low loaded step-up','Place the entire right foot on a low non-slip box, holding one light kettlebell at the chest in both hands.','Press up through the right foot to place the left foot safely alongside it.','Step the left foot slowly back to the ground. Switch after the set.','Use the whole foot','Check box stability and load rating first','Practise on a shallow step without load','Pause in a stable stance on top'),
  ('twocurl','de','Beidarmiger Bizepscurl mit Band','Beide Arme gleichzeitig gegen leichten Zug beugen','Mit beiden Schuhen mittig auf einem leichten langen Band stehen. In jeder Hand ein Ende halten, Handflächen nach vorne.','Beide Ellenbogen gleichzeitig beugen und die Hände in Richtung Schultern führen.','Die Hände langsam wieder zu den Oberschenkeln senken.','Die Oberarme neben dem Körper lassen','Handgelenke gerade halten','Ohne Band beugen','Langsam über drei Zählzeiten absenken'),
  ('twocurl','en','Two-arm resistance band curl','Bend both elbows together against light tension','Stand with both shoes on the middle of one long light band. Hold one end per hand with palms forward.','Bend both elbows together to bring the hands toward the shoulders.','Slowly lower the hands back to the thighs.','Keep upper arms at the sides','Keep wrists straight','Bend elbows without a band','Lower over three counts'),
  ('bandlateral','de','Seitliches Armheben mit leichtem Band','Die Arme seitlich kontrolliert anheben','Mit beiden Schuhen mittig auf einem langen leichten Band stehen und je ein Ende außen neben den Oberschenkeln halten.','Beide Arme mit leicht gebeugten Ellenbogen seitlich bis knapp unter Schulterhöhe anheben.','Beide Hände langsam zu den Oberschenkeln zurückführen.','Schultern tief lassen','Nur in angenehmer Höhe arbeiten','Die Bewegung ohne Band üben','Am oberen Punkt kurz halten'),
  ('bandlateral','en','Light band lateral raise','Control a sideways arm lift','Stand with both shoes over the centre of one long light band and one end in each hand beside the thighs.','Lift both arms out to the sides with soft elbows to just below shoulder height.','Bring both hands slowly back to the thighs.','Keep shoulders low','Use a comfortable height','Rehearse without a band','Pause briefly at the top'),
  ('overcurl','de','Armbeugen mit Band im Obergriff','Den Obergriff bei der Armbeugung stabil halten','Mit beiden Füßen mittig auf einem langen leichten Band stehen. Beide Enden im Obergriff vor den Oberschenkeln halten, Handrücken nach vorne.','Beide Ellenbogen bis zum rechten Winkel beugen. Die Handflächen zeigen jetzt zum Boden.','Die Unterarme langsam wieder absenken, ohne die Hände zu drehen.','Die Oberarme bleiben ruhig','Die Handgelenke nicht abknicken','Den Obergriff ohne Band üben','Mit waagerechten Unterarmen kurz halten'),
  ('overcurl','en','Overhand band curl','Keep a stable overhand grip while curling','Stand on the centre of one long light band with both feet. Hold its ends in front of the thighs with backs of hands facing forward.','Bend both elbows to a right angle, palms now facing the floor.','Slowly lower the forearms without rotating the hands.','Keep upper arms still','Keep wrists straight','Practise the overhand grip without a band','Pause with forearms horizontal'),
  ('bandrow','de','Einarmiges Rudern mit Band unter dem Fuß','Einseitig ziehen und den Rumpf ruhig halten','Im Schrittstand mit dem linken Fuß vorn die Bandmitte sicher unter der linken Sohle fixieren. Vorgebeugt beide Enden rechts greifen, linke Hand am linken Oberschenkel.','Den rechten Ellenbogen dicht am Körper nach hinten ziehen, bis die Hand neben den unteren Rippen ist.','Den Arm langsam strecken. Vor dem Seitenwechsel den Zug lösen.','Den Oberkörper nicht aufdrehen','Stand und Bandverlauf vor jeder Seite prüfen','Ohne Widerstand rudern','Die Hand kurz neben den Rippen halten'),
  ('bandrow','en','Single-arm underfoot band row','Pull on one side with the torso still','In a left foot forward split stance pin the band centre under the left sole. Hinge forward with both ends in the right hand, left hand resting on the left thigh.','Draw the right elbow back close to the body until the hand reaches the lower ribs.','Slowly extend the arm. Release tension before switching sides.','Do not twist the torso','Check footing and band path on each side','Row without resistance','Pause with hand beside the ribs')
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
  CASE WHEN code='softjog' THEN 'locomotion-transition'
    WHEN kind='mobility' THEN 'mobility-coordination' WHEN kind='skill' THEN 'balance-precision'
    ELSE 'strength-conditioning' END,'primary' FROM import_proposals;
-- Body weight is not a piece of equipment. Apply the same stock check indoors and outdoors.
DELETE FROM exercise_equipment WHERE exercise_id IN (SELECT id FROM import_proposals)
  AND equipment_id IN (SELECT id FROM equipment WHERE seed_key='external-body-weight');
INSERT OR IGNORE INTO exercise_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1 FROM import_proposals p JOIN equipment q ON q.seed_key=p.material OR (p.code IN ('boxbell','boxstep') AND q.seed_key='box');
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM import_proposals)
  AND equipment_id IN (SELECT id FROM equipment WHERE seed_key='external-body-weight');
INSERT OR IGNORE INTO exercise_outdoor_variant_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,q.id,1 FROM import_proposals p JOIN equipment q ON q.seed_key=p.material OR (p.code IN ('boxbell','boxstep') AND q.seed_key='box');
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
  ('named/meadow/diagonalleg-v1.png','dd4d73e514f451c16939fad60ac68e2ddad08321b9de857720aa26747527c953',2079,756,'arms apart circular toe touch (male)','3214','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d58fb474-cc61-4fa3-a7df-8d39b437c259

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Seitlicher Core / Obliques, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Rotieren / Rotate

German exercise reference
Name: Diagonal zum Schienbein greifen
Summary: Hüftknick und kleine Drehung verbinden
Purpose: Hüftknick und kleine Drehung verbinden
Setup: Im breiten Stand die Arme seitlich ausbreiten und die Knie weich lassen.
Starting position: Im breiten Stand die Arme seitlich ausbreiten und die Knie weich lassen.
Ordered execution: 1. Im breiten Stand die Arme seitlich ausbreiten und die Knie weich lassen.
2. Die Hüfte zurückschieben und mit der rechten Hand zum linken Schienbein greifen, der linke Arm bleibt seitlich.
3. Wieder aufrichten, dann die andere Seite üben.
Finish and reset: Wieder aufrichten, dann die andere Seite üben.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Nur so weit greifen wie angenehm; Ohne Schwung drehen
Quality criteria: Nur so weit greifen wie angenehm. Ohne Schwung drehen.
Common mistakes and corrections: Kontrolle geht verloren. → Nur so weit greifen wie angenehm. Nur bis zum Oberschenkel greifen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Schwung drehen.
Prerequisites: Stoppsignal verstehen. Ohne Schwung drehen.
Fallback: Nur bis zum Oberschenkel greifen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Diagonal reach toward shin
Summary: Combine a hip hinge with a small turn
Purpose: Combine a hip hinge with a small turn
Setup: Stand wide with arms out to the sides and knees soft.
Starting position: Stand wide with arms out to the sides and knees soft.
Ordered execution: 1. Stand wide with arms out to the sides and knees soft.
2. Send hips back and reach the right hand toward the left shin, keeping the left arm out to the side.
3. Stand up again before changing sides.
Finish and reset: Stand up again before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Reach only as far as comfortable; Turn without bouncing
Quality criteria: Reach only as far as comfortable. Turn without bouncing.
Common mistakes and corrections: Control is lost. → Reach only as far as comfortable. Reach only to the thigh.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Turn without bouncing.
Prerequisites: Understand the stop signal. Turn without bouncing.
Fallback: Reach only to the thigh
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: View athlete from directly in front. In frame 2 the arm from IMAGE LEFT crosses the midline of the athlete to reach the shin on IMAGE RIGHT, while the other arm from IMAGE RIGHT points diagonally UP. Both hands far apart. Show a true diagonal across the chest, never a side bend to the same leg.'),
  ('named/meadow/crossreach-v1.png','43b9924fdc7bf931a39a4a2a93db8cac261c8ca19f9d74957f63bbe2bdd89b10',2172,724,'back pec stretch','1405','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 23f8f5f4-8ca0-4abb-9776-11aff0946136

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Schultern / Shoulders

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Überkreuz nach vorne greifen
Summary: Schulterblätter gleiten lassen
Purpose: Schulterblätter gleiten lassen
Setup: Aufrecht stehen und die Arme vor der Brust nach vorne strecken.
Starting position: Aufrecht stehen und die Arme vor der Brust nach vorne strecken.
Ordered execution: 1. Aufrecht stehen und die Arme vor der Brust nach vorne strecken.
2. Die Unterarme locker kreuzen und die Hände nach vorne schieben, der obere Rücken wird leicht rund.
3. Die Arme lösen und mit dem anderen Arm oben wiederholen.
Finish and reset: Die Arme lösen und mit dem anderen Arm oben wiederholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Schultern tief lassen; Finger nicht verschränken
Quality criteria: Die Schultern tief lassen. Finger nicht verschränken.
Common mistakes and corrections: Kontrolle geht verloren. → Die Schultern tief lassen. Hände parallel lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Finger nicht verschränken.
Prerequisites: Stoppsignal verstehen. Finger nicht verschränken.
Fallback: Hände parallel lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Crossed forearm reach
Summary: Let the shoulder blades glide
Purpose: Let the shoulder blades glide
Setup: Stand tall with arms extended forward at chest height.
Starting position: Stand tall with arms extended forward at chest height.
Ordered execution: 1. Stand tall with arms extended forward at chest height.
2. Loosely cross the forearms and reach forward, gently rounding the upper back.
3. Uncross and repeat with the other arm on top.
Finish and reset: Uncross and repeat with the other arm on top.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders low; Leave fingers unlocked
Quality criteria: Keep shoulders low. Leave fingers unlocked.
Common mistakes and corrections: Control is lost. → Keep shoulders low. Keep hands parallel.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Leave fingers unlocked.
Prerequisites: Understand the stop signal. Leave fingers unlocked.
Fallback: Keep hands parallel
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: Use frontal view. Frame one arms forward and parallel. In frame two show forearms forming a clear X in front of the chest, with hands open, fingers visible, both reaching outward. Frame three return to parallel arms, wrists visibly separated again.'),
  ('named/meadow/bagrow-v1.png','03186f16c869571039c27413f169e781cef5429c6524c87c06248607d8b8fcf9',2172,724,'barbell bent over row','0027','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1324a29d-a59f-422a-87c4-1b8282dbbb9b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Latissimus / Lats

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Vorgebeugtes Rudern mit Sandsack
Summary: Mit stabiler Hüfte zur Körpermitte ziehen
Purpose: Mit stabiler Hüfte zur Körpermitte ziehen
Setup: Mit weichen Knien nach vorne neigen und einen leichten Sandsack mit beiden Händen an den Griffen unter den Schultern halten.
Starting position: Mit weichen Knien nach vorne neigen und einen leichten Sandsack mit beiden Händen an den Griffen unter den Schultern halten.
Ordered execution: 1. Mit weichen Knien nach vorne neigen und einen leichten Sandsack mit beiden Händen an den Griffen unter den Schultern halten.
2. Beide Ellenbogen nach hinten führen und den Sandsack zum Bauch ziehen.
3. Den Sandsack langsam absenken, die Hüfte bleibt hinten.
Finish and reset: Den Sandsack langsam absenken, die Hüfte bleibt hinten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Keine Schwungbewegung; Griffe und Nähte vorher prüfen
Quality criteria: Keine Schwungbewegung. Griffe und Nähte vorher prüfen.
Common mistakes and corrections: Kontrolle geht verloren. → Keine Schwungbewegung. Die Bewegung ohne Last üben.
Safety notes: Zuerst ohne Last üben. Nur mit leichter Last unter direkter Aufsicht. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Griffe und Nähte vorher prüfen.
Prerequisites: Stoppsignal verstehen. Griffe und Nähte vorher prüfen.
Fallback: Die Bewegung ohne Last üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bent-over sandbag row
Summary: Pull toward the torso with steady hips
Purpose: Pull toward the torso with steady hips
Setup: Hinge forward with knees soft, holding a light sandbag by its two handles below the shoulders.
Starting position: Hinge forward with knees soft, holding a light sandbag by its two handles below the shoulders.
Ordered execution: 1. Hinge forward with knees soft, holding a light sandbag by its two handles below the shoulders.
2. Drive both elbows back to draw the bag toward the abdomen.
3. Lower the bag slowly while keeping the hips back.
Finish and reset: Lower the bag slowly while keeping the hips back.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Avoid swinging; Check the handles and seams first
Quality criteria: Avoid swinging. Check the handles and seams first.
Common mistakes and corrections: Control is lost. → Avoid swinging. Rehearse empty-handed.
Safety notes: Rehearse unloaded first. Only use a light load under direct supervision. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check the handles and seams first.
Prerequisites: Understand the stop signal. Check the handles and seams first.
Fallback: Rehearse empty-handed
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/bearhinge-v1.png','bc48cc770eb591bc7f0a39cece9409327a0dea1c04f5ef3d3886697a91333f49',2172,724,'barbell good morning','0044','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 10de942d-951c-41b5-9027-9c03c5a33673

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Hüftknick mit Sandsack vor der Brust
Summary: Die Hüfte unter leichter Last beugen
Purpose: Die Hüfte unter leichter Last beugen
Setup: Aufrecht stehen und einen leichten Sandsack mit beiden Armen dicht vor der Brust halten.
Starting position: Aufrecht stehen und einen leichten Sandsack mit beiden Armen dicht vor der Brust halten.
Ordered execution: 1. Aufrecht stehen und einen leichten Sandsack mit beiden Armen dicht vor der Brust halten.
2. Bei weichen Knien das Gesäß zurückführen und den langen Oberkörper etwas vorneigen.
3. Die Füße in den Boden drücken und aus der Hüfte aufrichten.
Finish and reset: Die Füße in den Boden drücken und aus der Hüfte aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Sandsack am Körper lassen; Den Rücken lang halten
Quality criteria: Den Sandsack am Körper lassen. Den Rücken lang halten.
Common mistakes and corrections: Kontrolle geht verloren. → Den Sandsack am Körper lassen. Die Hände ohne Last vor der Brust kreuzen.
Safety notes: Zuerst ohne Last üben. Nur mit leichter Last unter direkter Aufsicht. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Den Rücken lang halten.
Prerequisites: Stoppsignal verstehen. Den Rücken lang halten.
Fallback: Die Hände ohne Last vor der Brust kreuzen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bear-hug sandbag hinge
Summary: Hinge at the hips under light load
Purpose: Hinge at the hips under light load
Setup: Stand tall hugging a light sandbag horizontally against the chest with both arms.
Starting position: Stand tall hugging a light sandbag horizontally against the chest with both arms.
Ordered execution: 1. Stand tall hugging a light sandbag horizontally against the chest with both arms.
2. With knees soft, send the hips back and tip the long torso slightly forward.
3. Press feet into the ground and stand tall from the hips.
Finish and reset: Press feet into the ground and stand tall from the hips.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the bag close; Keep the spine long
Quality criteria: Keep the bag close. Keep the spine long.
Common mistakes and corrections: Control is lost. → Keep the bag close. Cross arms at the chest without a load.
Safety notes: Rehearse unloaded first. Only use a light load under direct supervision. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep the spine long.
Prerequisites: Understand the stop signal. Keep the spine long.
Fallback: Cross arms at the chest without a load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/sidecurl-v1.png','03d6c972797098598ac9f16f3be5c2511e4c98f94205e38a4efc7c9b5ae6639a',2172,724,'bodyweight side lying biceps curl','1769','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 72d5ccf1-dcd1-4ddc-a57b-bb6d9bc5219f

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Armbeugen in Seitenlage
Summary: Den Ellenbogen ohne Last bewegen
Purpose: Den Ellenbogen ohne Last bewegen
Setup: Auf der linken Seite liegen, Kopf auf dem linken Arm, rechter Arm lang am Körper.
Starting position: Auf der linken Seite liegen, Kopf auf dem linken Arm, rechter Arm lang am Körper.
Ordered execution: 1. Auf der linken Seite liegen, Kopf auf dem linken Arm, rechter Arm lang am Körper.
2. Die rechte Hand zur Schulter führen, der Oberarm bleibt an der Seite.
3. Den Arm langsam strecken und danach die Seite wechseln.
Finish and reset: Den Arm langsam strecken und danach die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Nacken locker lassen; Ellenbogen am Rumpf halten
Quality criteria: Nacken locker lassen. Ellenbogen am Rumpf halten.
Common mistakes and corrections: Kontrolle geht verloren. → Nacken locker lassen. Im Sitzen beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ellenbogen am Rumpf halten.
Prerequisites: Stoppsignal verstehen. Ellenbogen am Rumpf halten.
Fallback: Im Sitzen beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Side-lying elbow bend
Summary: Move the elbow without a weight
Purpose: Move the elbow without a weight
Setup: Lie on the left side with the head on the left arm and the right arm straight along the body.
Starting position: Lie on the left side with the head on the left arm and the right arm straight along the body.
Ordered execution: 1. Lie on the left side with the head on the left arm and the right arm straight along the body.
2. Bend the right elbow to bring the hand toward the shoulder, upper arm still at the side.
3. Straighten the arm slowly and then change sides.
Finish and reset: Straighten the arm slowly and then change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Relax the neck; Keep elbow against torso
Quality criteria: Relax the neck. Keep elbow against torso.
Common mistakes and corrections: Control is lost. → Relax the neck. Bend the arm while seated.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep elbow against torso.
Prerequisites: Understand the stop signal. Keep elbow against torso.
Fallback: Bend the arm while seated
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/twocurl-v1.png','ee9f6da188d674e1335f2cf9736972234fed7fdaf749706181607063a0d80ad6',2172,724,'cable curl','0868','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 89daa3ba-629c-4d7b-b29c-bc22b17408b6

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Ziehen / Pull

German exercise reference
Name: Beidarmiger Bizepscurl mit Band
Summary: Beide Arme gleichzeitig gegen leichten Zug beugen
Purpose: Beide Arme gleichzeitig gegen leichten Zug beugen
Setup: Mit beiden Schuhen mittig auf einem leichten langen Band stehen. In jeder Hand ein Ende halten, Handflächen nach vorne.
Starting position: Mit beiden Schuhen mittig auf einem leichten langen Band stehen. In jeder Hand ein Ende halten, Handflächen nach vorne.
Ordered execution: 1. Mit beiden Schuhen mittig auf einem leichten langen Band stehen. In jeder Hand ein Ende halten, Handflächen nach vorne.
2. Beide Ellenbogen gleichzeitig beugen und die Hände in Richtung Schultern führen.
3. Die Hände langsam wieder zu den Oberschenkeln senken.
Finish and reset: Die Hände langsam wieder zu den Oberschenkeln senken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme neben dem Körper lassen; Handgelenke gerade halten
Quality criteria: Die Oberarme neben dem Körper lassen. Handgelenke gerade halten.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme neben dem Körper lassen. Ohne Band beugen.
Safety notes: Band auf Schäden prüfen und unter der ganzen Schuhsohle sichern. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Handgelenke gerade halten.
Prerequisites: Stoppsignal verstehen. Handgelenke gerade halten.
Fallback: Ohne Band beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Two-arm resistance band curl
Summary: Bend both elbows together against light tension
Purpose: Bend both elbows together against light tension
Setup: Stand with both shoes on the middle of one long light band. Hold one end per hand with palms forward.
Starting position: Stand with both shoes on the middle of one long light band. Hold one end per hand with palms forward.
Ordered execution: 1. Stand with both shoes on the middle of one long light band. Hold one end per hand with palms forward.
2. Bend both elbows together to bring the hands toward the shoulders.
3. Slowly lower the hands back to the thighs.
Finish and reset: Slowly lower the hands back to the thighs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep upper arms at the sides; Keep wrists straight
Quality criteria: Keep upper arms at the sides. Keep wrists straight.
Common mistakes and corrections: Control is lost. → Keep upper arms at the sides. Bend elbows without a band.
Safety notes: Inspect the band and secure it beneath the entire sole. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep wrists straight.
Prerequisites: Understand the stop signal. Keep wrists straight.
Fallback: Bend elbows without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/bandlateral-v1.png','51e22e810828d20a1eb2a35a4113dec99054b787c7d3b3f38c784f42f229d410',2172,724,'cable lateral raise','0178','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: eb9fc39b-545d-4829-ad4f-89798a9ad8d2

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Oberer Rücken / Upper Back

Movement patterns: Drücken / Push

German exercise reference
Name: Seitliches Armheben mit leichtem Band
Summary: Die Arme seitlich kontrolliert anheben
Purpose: Die Arme seitlich kontrolliert anheben
Setup: Mit beiden Schuhen mittig auf einem langen leichten Band stehen und je ein Ende außen neben den Oberschenkeln halten.
Starting position: Mit beiden Schuhen mittig auf einem langen leichten Band stehen und je ein Ende außen neben den Oberschenkeln halten.
Ordered execution: 1. Mit beiden Schuhen mittig auf einem langen leichten Band stehen und je ein Ende außen neben den Oberschenkeln halten.
2. Beide Arme mit leicht gebeugten Ellenbogen seitlich bis knapp unter Schulterhöhe anheben.
3. Beide Hände langsam zu den Oberschenkeln zurückführen.
Finish and reset: Beide Hände langsam zu den Oberschenkeln zurückführen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern tief lassen; Nur in angenehmer Höhe arbeiten
Quality criteria: Schultern tief lassen. Nur in angenehmer Höhe arbeiten.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern tief lassen. Die Bewegung ohne Band üben.
Safety notes: Band auf Schäden prüfen und unter der ganzen Schuhsohle sichern. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur in angenehmer Höhe arbeiten.
Prerequisites: Stoppsignal verstehen. Nur in angenehmer Höhe arbeiten.
Fallback: Die Bewegung ohne Band üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Light band lateral raise
Summary: Control a sideways arm lift
Purpose: Control a sideways arm lift
Setup: Stand with both shoes over the centre of one long light band and one end in each hand beside the thighs.
Starting position: Stand with both shoes over the centre of one long light band and one end in each hand beside the thighs.
Ordered execution: 1. Stand with both shoes over the centre of one long light band and one end in each hand beside the thighs.
2. Lift both arms out to the sides with soft elbows to just below shoulder height.
3. Bring both hands slowly back to the thighs.
Finish and reset: Bring both hands slowly back to the thighs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders low; Use a comfortable height
Quality criteria: Keep shoulders low. Use a comfortable height.
Common mistakes and corrections: Control is lost. → Keep shoulders low. Rehearse without a band.
Safety notes: Inspect the band and secure it beneath the entire sole. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use a comfortable height.
Prerequisites: Understand the stop signal. Use a comfortable height.
Fallback: Rehearse without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/bandrow-v1.png','4d0395db27632b521fe78c854972c83c65d7d1e0e6b1582a74bc4e188da75612',2172,724,'cable one arm bent over row','0189','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ba39050f-5d99-4a93-9446-3f0c80070f85

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Oberer Rücken / Upper Back

Movement patterns: Hüftbeuge / Hinge, Ziehen / Pull

German exercise reference
Name: Einarmiges Rudern mit Band unter dem Fuß
Summary: Einseitig ziehen und den Rumpf ruhig halten
Purpose: Einseitig ziehen und den Rumpf ruhig halten
Setup: Im Schrittstand mit dem linken Fuß vorn die Bandmitte sicher unter der linken Sohle fixieren. Vorgebeugt beide Enden rechts greifen, linke Hand am linken Oberschenkel.
Starting position: Im Schrittstand mit dem linken Fuß vorn die Bandmitte sicher unter der linken Sohle fixieren. Vorgebeugt beide Enden rechts greifen, linke Hand am linken Oberschenkel.
Ordered execution: 1. Im Schrittstand mit dem linken Fuß vorn die Bandmitte sicher unter der linken Sohle fixieren. Vorgebeugt beide Enden rechts greifen, linke Hand am linken Oberschenkel.
2. Den rechten Ellenbogen dicht am Körper nach hinten ziehen, bis die Hand neben den unteren Rippen ist.
3. Den Arm langsam strecken. Vor dem Seitenwechsel den Zug lösen.
Finish and reset: Den Arm langsam strecken. Vor dem Seitenwechsel den Zug lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Den Oberkörper nicht aufdrehen; Stand und Bandverlauf vor jeder Seite prüfen
Quality criteria: Den Oberkörper nicht aufdrehen. Stand und Bandverlauf vor jeder Seite prüfen.
Common mistakes and corrections: Kontrolle geht verloren. → Den Oberkörper nicht aufdrehen. Ohne Widerstand rudern.
Safety notes: Band auf Schäden prüfen und unter der ganzen Schuhsohle sichern. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Stand und Bandverlauf vor jeder Seite prüfen.
Prerequisites: Stoppsignal verstehen. Stand und Bandverlauf vor jeder Seite prüfen.
Fallback: Ohne Widerstand rudern
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-arm underfoot band row
Summary: Pull on one side with the torso still
Purpose: Pull on one side with the torso still
Setup: In a left foot forward split stance pin the band centre under the left sole. Hinge forward with both ends in the right hand, left hand resting on the left thigh.
Starting position: In a left foot forward split stance pin the band centre under the left sole. Hinge forward with both ends in the right hand, left hand resting on the left thigh.
Ordered execution: 1. In a left foot forward split stance pin the band centre under the left sole. Hinge forward with both ends in the right hand, left hand resting on the left thigh.
2. Draw the right elbow back close to the body until the hand reaches the lower ribs.
3. Slowly extend the arm. Release tension before switching sides.
Finish and reset: Slowly extend the arm. Release tension before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Do not twist the torso; Check footing and band path on each side
Quality criteria: Do not twist the torso. Check footing and band path on each side.
Common mistakes and corrections: Control is lost. → Do not twist the torso. Row without resistance.
Safety notes: Inspect the band and secure it beneath the entire sole. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check footing and band path on each side.
Prerequisites: Understand the stop signal. Check footing and band path on each side.
Fallback: Row without resistance
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/overcurl-v1.png','3353a66b596f28dba872b933db046b25bbb677130ea341dfd2106999cac0a999',1920,819,'cable reverse curl','0206','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d2936248-2a67-468a-b1ef-a145093d9474

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Bizeps / Biceps

Movement patterns: Ziehen / Pull

German exercise reference
Name: Armbeugen mit Band im Obergriff
Summary: Den Obergriff bei der Armbeugung stabil halten
Purpose: Den Obergriff bei der Armbeugung stabil halten
Setup: Mit beiden Füßen mittig auf einem langen leichten Band stehen. Beide Enden im Obergriff vor den Oberschenkeln halten, Handrücken nach vorne.
Starting position: Mit beiden Füßen mittig auf einem langen leichten Band stehen. Beide Enden im Obergriff vor den Oberschenkeln halten, Handrücken nach vorne.
Ordered execution: 1. Mit beiden Füßen mittig auf einem langen leichten Band stehen. Beide Enden im Obergriff vor den Oberschenkeln halten, Handrücken nach vorne.
2. Beide Ellenbogen bis zum rechten Winkel beugen. Die Handflächen zeigen jetzt zum Boden.
3. Die Unterarme langsam wieder absenken, ohne die Hände zu drehen.
Finish and reset: Die Unterarme langsam wieder absenken, ohne die Hände zu drehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Oberarme bleiben ruhig; Die Handgelenke nicht abknicken
Quality criteria: Die Oberarme bleiben ruhig. Die Handgelenke nicht abknicken.
Common mistakes and corrections: Kontrolle geht verloren. → Die Oberarme bleiben ruhig. Den Obergriff ohne Band üben.
Safety notes: Band auf Schäden prüfen und unter der ganzen Schuhsohle sichern. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Handgelenke nicht abknicken.
Prerequisites: Stoppsignal verstehen. Die Handgelenke nicht abknicken.
Fallback: Den Obergriff ohne Band üben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Overhand band curl
Summary: Keep a stable overhand grip while curling
Purpose: Keep a stable overhand grip while curling
Setup: Stand on the centre of one long light band with both feet. Hold its ends in front of the thighs with backs of hands facing forward.
Starting position: Stand on the centre of one long light band with both feet. Hold its ends in front of the thighs with backs of hands facing forward.
Ordered execution: 1. Stand on the centre of one long light band with both feet. Hold its ends in front of the thighs with backs of hands facing forward.
2. Bend both elbows to a right angle, palms now facing the floor.
3. Slowly lower the forearms without rotating the hands.
Finish and reset: Slowly lower the forearms without rotating the hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep upper arms still; Keep wrists straight
Quality criteria: Keep upper arms still. Keep wrists straight.
Common mistakes and corrections: Control is lost. → Keep upper arms still. Practise the overhand grip without a band.
Safety notes: Inspect the band and secure it beneath the entire sole. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep wrists straight.
Prerequisites: Understand the stop signal. Keep wrists straight.
Fallback: Practise the overhand grip without a band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/boxbell-v1.png','82d04c26ceac35b48ea128e09734f12fbe7925d2821a1da6d1d1c1d984fa1064',2172,724,'dumbbell bench squat','0291','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a5476d83-be4c-45ec-9cd7-c22449a6d32b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Kniebeuge mit Kettlebell bis zur Box
Summary: Die Tiefe der Kniebeuge kontrollieren
Purpose: Die Tiefe der Kniebeuge kontrollieren
Setup: Mit einer standsicheren hohen Box direkt hinter den Beinen eine leichte Kettlebell beidhändig vor der Brust halten.
Starting position: Mit einer standsicheren hohen Box direkt hinter den Beinen eine leichte Kettlebell beidhändig vor der Brust halten.
Ordered execution: 1. Mit einer standsicheren hohen Box direkt hinter den Beinen eine leichte Kettlebell beidhändig vor der Brust halten.
2. Knie und Hüfte beugen, bis das Gesäß die Box leicht berührt. Auf den Füßen bleiben.
3. Mit beiden Füßen gleichmäßig in den Boden drücken und aufstehen.
Finish and reset: Mit beiden Füßen gleichmäßig in den Boden drücken und aufstehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Nicht auf die Box fallen lassen; Die Box gegen Verrutschen sichern
Quality criteria: Nicht auf die Box fallen lassen. Die Box gegen Verrutschen sichern.
Common mistakes and corrections: Kontrolle geht verloren. → Nicht auf die Box fallen lassen. Ohne Last eine höhere Box verwenden.
Safety notes: Zuerst ohne Last üben. Nur mit leichter Last unter direkter Aufsicht. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Die Box gegen Verrutschen sichern.
Prerequisites: Stoppsignal verstehen. Die Box gegen Verrutschen sichern.
Fallback: Ohne Last eine höhere Box verwenden
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Kettlebell box touch squat
Summary: Control squat depth
Purpose: Control squat depth
Setup: Stand with a stable high box directly behind the legs, holding one light kettlebell at the chest in both hands.
Starting position: Stand with a stable high box directly behind the legs, holding one light kettlebell at the chest in both hands.
Ordered execution: 1. Stand with a stable high box directly behind the legs, holding one light kettlebell at the chest in both hands.
2. Bend knees and hips until the buttocks lightly touch the box, keeping weight on the feet.
3. Press through both feet evenly to stand up.
Finish and reset: Press through both feet evenly to stand up.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Avoid dropping onto the box; Secure the box against sliding
Quality criteria: Avoid dropping onto the box. Secure the box against sliding.
Common mistakes and corrections: Control is lost. → Avoid dropping onto the box. Use a higher box with no load.
Safety notes: Rehearse unloaded first. Only use a light load under direct supervision. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Secure the box against sliding.
Prerequisites: Understand the stop signal. Secure the box against sliding.
Fallback: Use a higher box with no load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/backbell-v1.png','b4ad5ca3a2d9851808b0f41c766202a23bdd4e0b0d504c5ae36e75415508dc0d',2172,724,'dumbbell rear lunge','0381','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b670e8e0-1623-4654-ab69-b6eb3dc3a216

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Waden / Calves, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Rückwärtsschritt mit Kettlebell vor der Brust
Summary: Einen Schritt zurück kontrolliert abbremsen
Purpose: Einen Schritt zurück kontrolliert abbremsen
Setup: Mit freiem Platz nach hinten aufrecht stehen, eine leichte Kettlebell mit beiden Händen vor der Brust halten.
Starting position: Mit freiem Platz nach hinten aufrecht stehen, eine leichte Kettlebell mit beiden Händen vor der Brust halten.
Ordered execution: 1. Mit freiem Platz nach hinten aufrecht stehen, eine leichte Kettlebell mit beiden Händen vor der Brust halten.
2. Mit dem rechten Fuß zurücktreten und beide Knie etwas beugen, die linke Ferse bleibt unten.
3. Über den linken Fuß zurück in den Stand drücken und danach wechseln.
Finish and reset: Über den linken Fuß zurück in den Stand drücken und danach wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Last nahe der Brust halten; Vorderes Knie folgt der Fußrichtung
Quality criteria: Die Last nahe der Brust halten. Vorderes Knie folgt der Fußrichtung.
Common mistakes and corrections: Kontrolle geht verloren. → Die Last nahe der Brust halten. Ohne Last nur nach hinten tippen.
Safety notes: Zuerst ohne Last üben. Nur mit leichter Last unter direkter Aufsicht. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Vorderes Knie folgt der Fußrichtung.
Prerequisites: Stoppsignal verstehen. Vorderes Knie folgt der Fußrichtung.
Fallback: Ohne Last nur nach hinten tippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Goblet reverse lunge
Summary: Control the landing of a backward step
Purpose: Control the landing of a backward step
Setup: Stand with clear space behind, holding one light kettlebell by the horns at the chest.
Starting position: Stand with clear space behind, holding one light kettlebell by the horns at the chest.
Ordered execution: 1. Stand with clear space behind, holding one light kettlebell by the horns at the chest.
2. Step back with the right foot and bend both knees a little, keeping the left heel down.
3. Push through the left foot to stand again before switching sides.
Finish and reset: Push through the left foot to stand again before switching sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the load near the chest; Track the front knee over the foot
Quality criteria: Keep the load near the chest. Track the front knee over the foot.
Common mistakes and corrections: Control is lost. → Keep the load near the chest. Tap back without weight.
Safety notes: Rehearse unloaded first. Only use a light load under direct supervision. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Track the front knee over the foot.
Prerequisites: Understand the stop signal. Track the front knee over the foot.
Fallback: Tap back without weight
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/kickstand-v1.png','5c00fb9f970cc621fa1dce497f177a35861769e8a33e61f758f366262c09f987',2172,724,'dumbbell single leg deadlift','1757','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ce77dc1d-374e-4568-ac56-a38f04abd546

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Hüftbeuge / Hinge

German exercise reference
Name: Hüftknick mit Kettlebell und Stützfuß
Summary: Die Beinrückseite einseitig belasten
Purpose: Die Beinrückseite einseitig belasten
Setup: Den linken Fuß flach aufstellen und die rechte Fußspitze knapp dahinter absetzen. Eine leichte Kettlebell rechts halten.
Starting position: Den linken Fuß flach aufstellen und die rechte Fußspitze knapp dahinter absetzen. Eine leichte Kettlebell rechts halten.
Ordered execution: 1. Den linken Fuß flach aufstellen und die rechte Fußspitze knapp dahinter absetzen. Eine leichte Kettlebell rechts halten.
2. Die Hüfte nach hinten führen, die Kettlebell bis auf Kniehöhe sinken lassen. Der linke Fuß trägt das meiste Gewicht.
3. Aus der Hüfte wieder aufrichten. Vor dem Seitenwechsel die Last abstellen.
Finish and reset: Aus der Hüfte wieder aufrichten. Vor dem Seitenwechsel die Last abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Becken gerade halten; Hintere Fußspitze bleibt am Boden
Quality criteria: Becken gerade halten. Hintere Fußspitze bleibt am Boden.
Common mistakes and corrections: Kontrolle geht verloren. → Becken gerade halten. Ohne Last beginnen.
Safety notes: Zuerst ohne Last üben. Nur mit leichter Last unter direkter Aufsicht. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Hintere Fußspitze bleibt am Boden.
Prerequisites: Stoppsignal verstehen. Hintere Fußspitze bleibt am Boden.
Fallback: Ohne Last beginnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Kickstand kettlebell hinge
Summary: Load one side of the posterior chain
Purpose: Load one side of the posterior chain
Setup: Stand on a flat left foot with the right toes just behind it, holding a light kettlebell in the right hand.
Starting position: Stand on a flat left foot with the right toes just behind it, holding a light kettlebell in the right hand.
Ordered execution: 1. Stand on a flat left foot with the right toes just behind it, holding a light kettlebell in the right hand.
2. Send the hips back and lower the bell to knee height with most of the weight over the left foot.
3. Stand tall from the hips. Set the bell down before changing sides.
Finish and reset: Stand tall from the hips. Set the bell down before changing sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips square; Keep rear toes grounded
Quality criteria: Keep hips square. Keep rear toes grounded.
Common mistakes and corrections: Control is lost. → Keep hips square. Begin without a load.
Safety notes: Rehearse unloaded first. Only use a light load under direct supervision. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep rear toes grounded.
Prerequisites: Understand the stop signal. Keep rear toes grounded.
Fallback: Begin without a load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/boxstep-v1.png','0451a977f0cce3de10d03224705529a3bcc19b3f44baf528c82f3af61fd4ba06',2172,724,'dumbbell step-up','0431','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3e3e6a69-c907-4d52-b4ff-b3a7a55b4953

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1), Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Waden / Calves, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Niedriger Aufstieg mit Kettlebell
Summary: Einen niedrigen Aufstieg mit Zusatzlast beherrschen
Purpose: Einen niedrigen Aufstieg mit Zusatzlast beherrschen
Setup: Den rechten Fuß ganz auf eine niedrige rutschfeste Box setzen, eine leichte Kettlebell beidhändig vor der Brust halten.
Starting position: Den rechten Fuß ganz auf eine niedrige rutschfeste Box setzen, eine leichte Kettlebell beidhändig vor der Brust halten.
Ordered execution: 1. Den rechten Fuß ganz auf eine niedrige rutschfeste Box setzen, eine leichte Kettlebell beidhändig vor der Brust halten.
2. Über den rechten Fuß hochdrücken und den linken Fuß sicher danebenstellen.
3. Mit dem linken Fuß langsam zurück auf den Boden steigen. Nach dem Satz wechseln.
Finish and reset: Mit dem linken Fuß langsam zurück auf den Boden steigen. Nach dem Satz wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die ganze Sohle aufsetzen; Vorher Stand und Tragfähigkeit der Box prüfen
Quality criteria: Die ganze Sohle aufsetzen. Vorher Stand und Tragfähigkeit der Box prüfen.
Common mistakes and corrections: Kontrolle geht verloren. → Die ganze Sohle aufsetzen. Ohne Last eine flache Stufe verwenden.
Safety notes: Zuerst ohne Last üben. Nur mit leichter Last unter direkter Aufsicht. Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Vorher Stand und Tragfähigkeit der Box prüfen.
Prerequisites: Stoppsignal verstehen. Vorher Stand und Tragfähigkeit der Box prüfen.
Fallback: Ohne Last eine flache Stufe verwenden
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Low kettlebell step-up
Summary: Control a low loaded step-up
Purpose: Control a low loaded step-up
Setup: Place the entire right foot on a low non-slip box, holding one light kettlebell at the chest in both hands.
Starting position: Place the entire right foot on a low non-slip box, holding one light kettlebell at the chest in both hands.
Ordered execution: 1. Place the entire right foot on a low non-slip box, holding one light kettlebell at the chest in both hands.
2. Press up through the right foot to place the left foot safely alongside it.
3. Step the left foot slowly back to the ground. Switch after the set.
Finish and reset: Step the left foot slowly back to the ground. Switch after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Use the whole foot; Check box stability and load rating first
Quality criteria: Use the whole foot. Check box stability and load rating first.
Common mistakes and corrections: Control is lost. → Use the whole foot. Practise on a shallow step without load.
Safety notes: Rehearse unloaded first. Only use a light load under direct supervision. Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check box stability and load rating first.
Prerequisites: Understand the stop signal. Check box stability and load rating first.
Fallback: Practise on a shallow step without load
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/hipwall-v1.png','b5e92d06050fb6cb9ab356ebfb85775c1c58658aa7effb1654c113cebe311a15',2172,724,'elevator','3292','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d5d5a7b6-e21e-41c7-a9de-dca80cbef93e

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Hüftbeuge / Hinge

German exercise reference
Name: Hüftknick zur Wand
Summary: Die Hüfte gezielt zurückführen
Purpose: Die Hüfte gezielt zurückführen
Setup: Mit dem Rücken eine Handbreit vor einer festen Wand stehen, Hände an der Hüfte.
Starting position: Mit dem Rücken eine Handbreit vor einer festen Wand stehen, Hände an der Hüfte.
Ordered execution: 1. Mit dem Rücken eine Handbreit vor einer festen Wand stehen, Hände an der Hüfte.
2. Die Knie leicht beugen und das Gesäß zurückführen, bis es die Wand sacht berührt. Der Oberkörper neigt sich mit.
3. Mit beiden Füßen am Boden wieder aufrichten.
Finish and reset: Mit beiden Füßen am Boden wieder aufrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Rücken lang lassen; Wand nur leicht berühren
Quality criteria: Rücken lang lassen. Wand nur leicht berühren.
Common mistakes and corrections: Kontrolle geht verloren. → Rücken lang lassen. Näher an die Wand rücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Wand nur leicht berühren.
Prerequisites: Stoppsignal verstehen. Wand nur leicht berühren.
Fallback: Näher an die Wand rücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hip hinge to wall
Summary: Learn to send the hips back
Purpose: Learn to send the hips back
Setup: Stand a hand width in front of a solid wall facing away from it, hands on hips.
Starting position: Stand a hand width in front of a solid wall facing away from it, hands on hips.
Ordered execution: 1. Stand a hand width in front of a solid wall facing away from it, hands on hips.
2. Soften the knees and send hips back until the buttocks lightly touch the wall as the torso tips forward.
3. Stand tall with both feet grounded.
Finish and reset: Stand tall with both feet grounded.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep spine long; Touch the wall lightly
Quality criteria: Keep spine long. Touch the wall lightly.
Common mistakes and corrections: Control is lost. → Keep spine long. Start closer to the wall.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Touch the wall lightly.
Prerequisites: Understand the stop signal. Touch the wall lightly.
Fallback: Start closer to the wall
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/softjog-v1.png','ecd5e0fe121065ae016e9dfa179abe68994086922074f0416c0d024fb56e91a7',2172,724,'run (equipment)','0684','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5e3076fe-384e-4128-ad90-b787b010c7e1

Category and type: running; endurance

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Waden / Calves, secondary: Hüftbeuger / Hip Flexors, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Laufen / Run

German exercise reference
Name: Locker auf der Stelle traben
Summary: Im eigenen Rhythmus warm werden
Purpose: Im eigenen Rhythmus warm werden
Setup: Mit Platz zu den Nachbarn aufrecht stehen und beide Ellenbogen beugen.
Starting position: Mit Platz zu den Nachbarn aufrecht stehen und beide Ellenbogen beugen.
Ordered execution: 1. Mit Platz zu den Nachbarn aufrecht stehen und beide Ellenbogen beugen.
2. Locker auf der Stelle traben, dabei das rechte Knie leicht anheben und den linken Arm vorführen.
3. Sanft aufsetzen und mit linkem Knie und rechtem Arm wechseln.
Finish and reset: Sanft aufsetzen und mit linkem Knie und rechtem Arm wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern locker lassen; Leise aufsetzen
Quality criteria: Schultern locker lassen. Leise aufsetzen.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern locker lassen. Auf der Stelle gehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Leise aufsetzen.
Prerequisites: Stoppsignal verstehen. Leise aufsetzen.
Fallback: Auf der Stelle gehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Easy jog in place
Summary: Warm up at an individual rhythm
Purpose: Warm up at an individual rhythm
Setup: Stand with space around you and both elbows bent.
Starting position: Stand with space around you and both elbows bent.
Ordered execution: 1. Stand with space around you and both elbows bent.
2. Jog gently in place with a small right knee lift and the left arm forward.
3. Land softly and alternate to left knee and right arm forward.
Finish and reset: Land softly and alternate to left knee and right arm forward.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Let shoulders relax; Make quiet foot contacts
Quality criteria: Let shoulders relax. Make quiet foot contacts.
Common mistakes and corrections: Control is lost. → Let shoulders relax. March in place.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Make quiet foot contacts.
Prerequisites: Understand the stop signal. Make quiet foot contacts.
Fallback: March in place
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Pose clarification: Use a strictly centred frontal view in all frames. At frame 2 the raised knee is on image LEFT, opposite forearm on image RIGHT comes forward, elbow at image LEFT moves back. In frame 3 mirror frame 2 completely. Knee raised on image RIGHT, opposite forearm on image LEFT comes forward. Show clear arm swing switching sides with the legs.'),
  ('named/meadow/sphinxlow-v1.png','2988c778e3a698ff84c10104388623e7d4deda97058c1a44db6fc1ef9966561d',2172,724,'sphinx','1362','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: bb84da11-415e-4d6a-8013-c284b843d009

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Unterer Rücken / Lower Back, secondary: Schultern / Shoulders

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Kleine Sphinx auf den Unterarmen
Summary: Den Brustkorb aus der Bauchlage anheben
Purpose: Den Brustkorb aus der Bauchlage anheben
Setup: In Bauchlage auf der Matte beide Unterarme parallel ablegen, Ellenbogen etwas vor den Schultern.
Starting position: In Bauchlage auf der Matte beide Unterarme parallel ablegen, Ellenbogen etwas vor den Schultern.
Ordered execution: 1. In Bauchlage auf der Matte beide Unterarme parallel ablegen, Ellenbogen etwas vor den Schultern.
2. Unterarme leicht in den Boden drücken und das Brustbein ein wenig vor und hoch führen.
3. Die Brust langsam wieder ablegen.
Finish and reset: Die Brust langsam wieder ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Blick schräg zum Boden; Becken am Boden lassen
Quality criteria: Blick schräg zum Boden. Becken am Boden lassen.
Common mistakes and corrections: Kontrolle geht verloren. → Blick schräg zum Boden. Die Brust nur nach vorne schieben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Becken am Boden lassen.
Prerequisites: Stoppsignal verstehen. Becken am Boden lassen.
Fallback: Die Brust nur nach vorne schieben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Low sphinx on forearms
Summary: Raise the chest from prone
Purpose: Raise the chest from prone
Setup: Lie face down on a mat, forearms parallel with elbows slightly forward of shoulders.
Starting position: Lie face down on a mat, forearms parallel with elbows slightly forward of shoulders.
Ordered execution: 1. Lie face down on a mat, forearms parallel with elbows slightly forward of shoulders.
2. Press forearms lightly into the ground and draw the breastbone slightly forward and up.
3. Slowly lower the chest back down.
Finish and reset: Slowly lower the chest back down.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Gaze diagonally down; Keep pelvis grounded
Quality criteria: Gaze diagonally down. Keep pelvis grounded.
Common mistakes and corrections: Control is lost. → Gaze diagonally down. Only reach the chest forward.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep pelvis grounded.
Prerequisites: Understand the stop signal. Keep pelvis grounded.
Fallback: Only reach the chest forward
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/seatedlean-v1.png','3dbdd5b3b5dbb392f01d74d27cf23353cfd9f633016857b14c494a4ffc4b29ab',2152,731,'spine stretch','1363','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e796468e-1270-4394-991d-cbaa8c1966b6

Category and type: core; skill

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Zurücklehnen im Langsitz mit Handstütz
Summary: Das Zurücklehnen kontrollieren
Purpose: Das Zurücklehnen kontrollieren
Setup: Aufrecht auf der Matte sitzen, Beine vorne lang und Hände hinter der Hüfte aufstützen.
Starting position: Aufrecht auf der Matte sitzen, Beine vorne lang und Hände hinter der Hüfte aufstützen.
Ordered execution: 1. Aufrecht auf der Matte sitzen, Beine vorne lang und Hände hinter der Hüfte aufstützen.
2. Mit langem Rücken langsam ein kleines Stück nach hinten lehnen und dabei die Ellenbogen leicht beugen.
3. Über die Hände wieder in den aufrechten Sitz finden.
Finish and reset: Über die Hände wieder in den aufrechten Sitz finden.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Brustbein angehoben lassen; Nicht in die Schultern sinken
Quality criteria: Brustbein angehoben lassen. Nicht in die Schultern sinken.
Common mistakes and corrections: Kontrolle geht verloren. → Brustbein angehoben lassen. Die Knie etwas beugen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nicht in die Schultern sinken.
Prerequisites: Stoppsignal verstehen. Nicht in die Schultern sinken.
Fallback: Die Knie etwas beugen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported lean back in long sitting
Summary: Control a small backward lean
Purpose: Control a small backward lean
Setup: Sit upright on the mat, legs long in front and hands planted behind the hips.
Starting position: Sit upright on the mat, legs long in front and hands planted behind the hips.
Ordered execution: 1. Sit upright on the mat, legs long in front and hands planted behind the hips.
2. Lean back a small distance with a long spine, allowing a slight bend in the elbows.
3. Use the hands to return to tall sitting.
Finish and reset: Use the hands to return to tall sitting.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the chest lifted; Do not sink into the shoulders
Quality criteria: Keep the chest lifted. Do not sink into the shoulders.
Common mistakes and corrections: Control is lost. → Keep the chest lifted. Bend the knees slightly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not sink into the shoulders.
Prerequisites: Understand the stop signal. Do not sink into the shoulders.
Fallback: Bend the knees slightly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/wallsplit-v1.png','05316f87419a8ebf06f20b20346e5abbee801f76d878781dd3d9f77b8789c6b2',2172,724,'split squats','2368','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 497d16dd-d94d-481f-9f6e-38d320231e0a

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Waden / Calves, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Balancieren / Balance, Ausfallschritt / Lunge

German exercise reference
Name: Kniebeuge im Schrittstand mit Wandstütz
Summary: Kraft im Schrittstand aufbauen
Purpose: Kraft im Schrittstand aufbauen
Setup: Mit der linken Hand eine feste Wand berühren, rechter Fuß vorn und linke Ferse angehoben.
Starting position: Mit der linken Hand eine feste Wand berühren, rechter Fuß vorn und linke Ferse angehoben.
Ordered execution: 1. Mit der linken Hand eine feste Wand berühren, rechter Fuß vorn und linke Ferse angehoben.
2. Beide Knie ein Stück beugen und die Hüfte senkrecht absenken. Beide Füße bleiben an ihrem Platz.
3. Wieder hochdrücken und nach dem Durchgang die Seite wechseln.
Finish and reset: Wieder hochdrücken und nach dem Durchgang die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Vordere Ferse am Boden halten; Vorderes Knie folgt der Fußrichtung
Quality criteria: Vordere Ferse am Boden halten. Vorderes Knie folgt der Fußrichtung.
Common mistakes and corrections: Kontrolle geht verloren. → Vordere Ferse am Boden halten. Weniger tief gehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Vorderes Knie folgt der Fußrichtung.
Prerequisites: Stoppsignal verstehen. Vorderes Knie folgt der Fußrichtung.
Fallback: Weniger tief gehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall-supported split squat
Summary: Build strength in a split stance
Purpose: Build strength in a split stance
Setup: Touch a solid wall with the left hand, right foot forward and left heel lifted.
Starting position: Touch a solid wall with the left hand, right foot forward and left heel lifted.
Ordered execution: 1. Touch a solid wall with the left hand, right foot forward and left heel lifted.
2. Bend both knees a little and lower the hips vertically with both feet staying in place.
3. Press back up and switch sides after the set.
Finish and reset: Press back up and switch sides after the set.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Ground the front heel; Track front knee over toes
Quality criteria: Ground the front heel. Track front knee over toes.
Common mistakes and corrections: Control is lost. → Ground the front heel. Reduce the depth.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Track front knee over toes.
Prerequisites: Understand the stop signal. Track front knee over toes.
Fallback: Reduce the depth
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/tuck-v1.png','1cf98f76e7a1bd750235cf8cea120a100d36f75338bd24b970b4982972bb8d27',2172,724,'tuck crunch','0871','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 34f7d945-b56a-42ad-a499-80fd5a522d4f

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Kompakter Crunch mit Kniezug
Summary: Rumpf und Beine kontrolliert annähern
Purpose: Rumpf und Beine kontrolliert annähern
Setup: Auf der Matte in Rückenlage die Füße aufstellen, beide Arme zeigen neben den Oberschenkeln nach vorne.
Starting position: Auf der Matte in Rückenlage die Füße aufstellen, beide Arme zeigen neben den Oberschenkeln nach vorne.
Ordered execution: 1. Auf der Matte in Rückenlage die Füße aufstellen, beide Arme zeigen neben den Oberschenkeln nach vorne.
2. Beim Ausatmen beide Knie heranziehen und die Schulterblätter wenig abheben, die Hände greifen zu den Knien.
3. Füße und Schultern ruhig ablegen.
Finish and reset: Füße und Schultern ruhig ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Nacken lang lassen; Keinen Schwung holen
Quality criteria: Nacken lang lassen. Keinen Schwung holen.
Common mistakes and corrections: Kontrolle geht verloren. → Nacken lang lassen. Füße am Boden lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Keinen Schwung holen.
Prerequisites: Stoppsignal verstehen. Keinen Schwung holen.
Fallback: Füße am Boden lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Compact crunch with knee tuck
Summary: Bring torso and legs closer under control
Purpose: Bring torso and legs closer under control
Setup: Lie on the back on a mat, feet flat and arms reaching forward beside the thighs.
Starting position: Lie on the back on a mat, feet flat and arms reaching forward beside the thighs.
Ordered execution: 1. Lie on the back on a mat, feet flat and arms reaching forward beside the thighs.
2. Exhale, draw both knees in and lift the shoulder blades slightly, reaching toward the knees.
3. Set feet and shoulders down softly.
Finish and reset: Set feet and shoulders down softly.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep neck long; Avoid momentum
Quality criteria: Keep neck long. Avoid momentum.
Common mistakes and corrections: Control is lost. → Keep neck long. Keep feet down.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid momentum.
Prerequisites: Understand the stop signal. Avoid momentum.
Fallback: Keep feet down
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/meadow/rollbridge-v1.png','de3cb20829df995d3b0f1beecf24004ea38ff8e565e58083ddd42b5c56fc2734',2172,724,'inclined style pelvic tilt into bridge','1422','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 302a1d7a-403d-4a47-b79f-68d4b16f953a

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Bauchmuskulatur / Abdominals, secondary: Oberschenkel hinten / Hamstrings

Movement patterns: Rumpf stabilisieren / Brace, Hüftbeuge / Hinge

German exercise reference
Name: Vom Beckenkippen zur kleinen Brücke
Summary: Becken und Hüfte nacheinander bewegen
Purpose: Becken und Hüfte nacheinander bewegen
Setup: Auf der Matte in Rückenlage beide Füße aufstellen und die Arme seitlich ablegen.
Starting position: Auf der Matte in Rückenlage beide Füße aufstellen und die Arme seitlich ablegen.
Ordered execution: 1. Auf der Matte in Rückenlage beide Füße aufstellen und die Arme seitlich ablegen.
2. Beim Ausatmen das Becken erst leicht kippen und dann die Hüfte in eine niedrige Brücke heben.
3. Die Hüfte langsam absenken und die Beckenkippung lösen.
Finish and reset: Die Hüfte langsam absenken und die Beckenkippung lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Die Rippen unten halten; Kopf ruhig ablegen
Quality criteria: Die Rippen unten halten. Kopf ruhig ablegen.
Common mistakes and corrections: Kontrolle geht verloren. → Die Rippen unten halten. Nur das Becken kippen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Kopf ruhig ablegen.
Prerequisites: Stoppsignal verstehen. Kopf ruhig ablegen.
Fallback: Nur das Becken kippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Pelvic tilt into a low bridge
Summary: Sequence the pelvic tilt and hip lift
Purpose: Sequence the pelvic tilt and hip lift
Setup: Lie on the back on a mat with knees bent, feet flat and arms by the sides.
Starting position: Lie on the back on a mat with knees bent, feet flat and arms by the sides.
Ordered execution: 1. Lie on the back on a mat with knees bent, feet flat and arms by the sides.
2. Exhale, gently tilt the pelvis first, then lift the hips into a low bridge.
3. Lower the hips slowly and release the tilt.
Finish and reset: Lower the hips slowly and release the tilt.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep ribs down; Let the head rest still
Quality criteria: Keep ribs down. Let the head rest still.
Common mistakes and corrections: Control is lost. → Keep ribs down. Only tilt the pelvis.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Let the head rest still.
Prerequisites: Understand the stop signal. Let the head rest still.
Fallback: Only tilt the pelvis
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
INSERT INTO schema_migrations(version,name) VALUES (110,'outdoor_substitutions');
