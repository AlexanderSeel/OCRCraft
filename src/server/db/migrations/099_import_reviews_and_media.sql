BEGIN TRANSACTION;

-- Restore conservative thresholds for matched imports, including two earlier merges.
-- Retain existing equipment reviews. The separate content check remains mandatory.
CREATE TEMP TABLE loaded_import AS
SELECT e.id,v.* FROM (VALUES
 ('tire flip','2459','e4e5dd0476dac5d1dfe7ebcb5c5614da30c21aaf21f51a165d3b69aa0176d77a','tire',16,'high','hinge,push','strength,ocr_technique'),
 ('medicine ball chest pass','1302','602279eb4d9b7a2c47c6181546d55fb4ee3c0c30d581e5de7c54a86de3122589','medicine-ball',12,'medium','throw,push','strength,coordination'),
 ('kettlebell swing','0549','5f04e6db5e777aecf494dc29e245e9062b5a390d1be3b6f5913d7a7b2401a6eb','kettlebell',16,'high','hinge,swing','strength,coordination')
) v(original,source_id,digest,material,age,risk,patterns,goals)
JOIN exercises e ON e.canonical_name=v.original AND e.min_age IS NULL AND e.seed_key IS NULL AND NOT e.archived
JOIN (SELECT exercise_id,sha256(string_agg(locale||name||instructions,'' ORDER BY locale)) AS digest
      FROM exercise_translations GROUP BY exercise_id) t ON t.exercise_id=e.id AND t.digest=v.digest
JOIN exercise_details de ON de.exercise_id=e.id AND de.locale='de'
JOIN exercise_details en ON en.exercise_id=e.id AND en.locale='en'
JOIN equipment q ON q.seed_key=v.material AND NOT q.archived
JOIN exercise_equipment m ON m.equipment_id=q.id AND m.exercise_id=e.id
JOIN exercise_outdoor_variant_equipment o ON o.equipment_id=q.id AND o.exercise_id=e.id
WHERE e.suitable_for_kids IS NULL AND e.suitable_for_youth IS NULL AND e.suitable_for_adults IS NULL
  AND de.level_1='Übersetzung ausstehend: Bewegungsweg verkürzen oder Last reduzieren.'
  AND en.level_1='Shorten the range of motion or reduce the load.'
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=e.id::VARCHAR)
  AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
    AND r.source_url='https://github.com/hasaneyldrm/exercises-dataset#'||v.source_id)
QUALIFY count(*) OVER (PARTITION BY v.source_id)=1;

CREATE TEMP TABLE loaded_coaching AS
SELECT p.*,t.* EXCLUDE(material),IF(risk='high','advanced','intermediate') AS difficulty,
  IF(locale='de','Direkte Aufsicht. Last individuell prüfen. Bei Kontrollverlust, Schmerzen oder Nässe abbrechen. ',
    'Direct supervision. Check the load individually. Stop for loss of control, pain or wet ground. ')||clearance AS safety
FROM loaded_import p JOIN (VALUES
 ('tire','de','Reifen kippen','Bein- und Hüftstreckung koordinieren.','Nur nach Technikprüfung. Leichten, intakten Reifen auf ebener Fläche prüfen.','Dicht an den Reifen treten, Hüfte beugen und den Rand sicher greifen.','Über Beine und Hüfte anheben, beim Aufrichten auf Schieben wechseln.','Beim Kippen loslassen, zurücktreten und Stillstand abwarten.','Nicht mit den Armen reißen.','Kippweg und seitlichen Ausweichraum sperren. Niemals einen fallenden Reifen auffangen.','Hüftknick ohne Gewicht.','Nach vollständiger Pause einen weiteren Einzelversuch.'),
 ('tire','en','Tire flip','Coordinate leg and hip extension.','Require a technique check. Inspect a light, intact tire on level ground.','Step close, hinge and secure the edge.','Lift with legs and hips and change to a push as the tire rises.','Release as it tips, step clear and wait for it to settle.','Avoid jerking with the arms.','Keep the landing and side escape areas clear. Never catch a falling tire.','Unloaded hip hinge.','Repeat a single attempt after full recovery.'),
 ('medicine-ball','de','Medizinball-Brustpass','Einen gezielten Pass dosieren.','Leichten weichen Ball und eine freie Wurfgasse für ein Paar prüfen.','Mit stabilem Stand den Ball vor der Brust halten.','Erst auf Bereitschaftszeichen mit beiden Händen kontrolliert zur Brust des Gegenübers passen.','Empfänger federt mit den Armen ab und wartet auf ein neues Signal.','Nicht auf den Kopf zielen.','Nur ein Paar je Gasse. Vor dem Ballholen alle Würfe stoppen.','Ball am Boden zurollen.','Zwei einzelne Pässe mit erneutem Signal.'),
 ('medicine-ball','en','Medicine ball chest pass','Control pass direction and force.','Check a light soft ball and a clear throwing lane for one pair.','Stand firmly with the ball at chest level.','Wait for the ready signal, then make a controlled two-handed chest pass.','Receiver absorbs the catch with soft elbows and waits for a new signal.','Never aim at the head.','One pair per lane. Stop all throws before retrieving a ball.','Roll the ball on the ground.','Two separate passes with fresh signals.'),
 ('kettlebell','de','Kettlebell-Schwung','Hüftstreckung auf die Kugel übertragen.','Erst nach sicherem Kreuzheben. Leichte Kugel, trockener Griff und fester Stand.','Kugel mit beiden Händen greifen und die Hüfte nach hinten führen.','Mit langem Rücken aus der Hüfte aufrichten. Die Kugel höchstens bis Brusthöhe schwingen.','Rückschwung mit der Hüfte aufnehmen und die Kugel kontrolliert abstellen.','Nicht mit den Armen hochziehen.','Gesamten Schwingraum und möglichen Abwurfbereich freihalten.','Hüftknick ohne Kugel.','Zwei kontrollierte Schwünge verbinden.'),
 ('kettlebell','en','Kettlebell swing','Transfer hip extension to the bell.','Require a controlled deadlift. Check a light bell, dry grip and stable footing.','Hold with both hands and hinge back.','Extend the hips with a long back and let the bell swing no higher than the chest.','Hinge with the returning bell and park it under control.','Do not lift with the arms.','Clear the full swing path and potential drop zone.','Unloaded hip hinge.','Connect two controlled swings.')
) t(material,locale,title,aim,layout,start_pose,action_text,finish,cue,clearance,easy,challenge) USING(material);

UPDATE exercises e SET min_age=p.age,risk_level=p.risk,difficulty=IF(p.risk='high','advanced','intermediate'),
  suitable_for_kids=false,suitable_for_youth=true,suitable_for_adults=true,
  exercise_type=IF(p.material='medicine-ball','skill','strength'),supervision='direct',
  coordination_complexity='complex',progression_required=true,space_requirement='large',
  station_capacity=IF(p.material='medicine-ball',2,1),max_simultaneous_participants=IF(p.material='medicine-ball',2,1),
  supports_reps=true,supports_attempts=true,setup_seconds=120,transition_seconds=60,updated_at=current_timestamp
FROM loaded_import p WHERE e.id=p.id;
INSERT OR IGNORE INTO exercise_aliases SELECT t.exercise_id,t.locale,t.name FROM exercise_translations t
  JOIN loaded_coaching p ON p.id=t.exercise_id AND p.locale=t.locale WHERE t.name<>p.title;
UPDATE exercise_translations t SET name=p.title,summary=p.aim,instructions=concat_ws(' ',p.layout,p.start_pose,p.action_text,p.finish,p.safety),
  coaching_cues=p.cue||' '||p.clearance,common_mistakes=p.cue
FROM loaded_coaching p WHERE t.exercise_id=p.id AND t.locale=p.locale;
UPDATE exercise_details d SET purpose=p.aim,setup=p.layout,start_position=p.start_pose,finish_reset=p.finish,
  breathing_cue=IF(p.locale='de','Weiteratmen.','Keep breathing.'),
  tempo_cue=IF(p.locale='de','Einzelversuche ohne Zeitdruck.','Single attempts without time pressure.'),
  safety_notes=p.safety,quality_criteria=p.cue,beginner_prescription=p.easy,standard_prescription=p.action_text,
  advanced_prescription=p.challenge,work_rest_guidance=IF(p.locale='de','Vollständig erholen.','Recover fully.'),
  level_1=p.easy,level_2=p.action_text,level_3=p.challenge,child_youth_variant=p.easy,
  prerequisites=p.layout,fallback_exercise=p.easy,difficulty=p.difficulty,supervision='direct',
  space_requirement='large',setup_seconds=120,transition_seconds=60,station_capacity=IF(p.material='medicine-ball',2,1),
  outdoor_variant=p.layout||' '||p.safety
FROM loaded_coaching p WHERE d.exercise_id=p.id AND d.locale=p.locale;
DELETE FROM exercise_execution_steps WHERE exercise_id IN (SELECT id FROM loaded_import);
DELETE FROM exercise_coaching_cues WHERE exercise_id IN (SELECT id FROM loaded_import);
DELETE FROM exercise_common_mistakes WHERE exercise_id IN (SELECT id FROM loaded_import);
INSERT INTO exercise_execution_steps SELECT id,locale,n,instruction FROM loaded_coaching,
  LATERAL (VALUES (1,start_pose),(2,action_text),(3,finish)) v(n,instruction);
INSERT INTO exercise_coaching_cues SELECT id,locale,n,instruction FROM loaded_coaching,
  LATERAL (VALUES (1,cue),(2,clearance)) v(n,instruction);
INSERT INTO exercise_common_mistakes SELECT id,locale,1,cue,easy FROM loaded_coaching;
INSERT OR IGNORE INTO exercise_training_phases SELECT id,'main' FROM loaded_import;
INSERT OR IGNORE INTO exercise_training_goals SELECT id,unnest(string_split(goals,',')) FROM loaded_import;
INSERT OR IGNORE INTO exercise_movement_patterns SELECT id,unnest(string_split(patterns,',')) FROM loaded_import;
INSERT INTO exercise_source_references (exercise_id,provider,title,source_url,source_type,notes)
SELECT id,'OCRCraft','Outdoor · '||title,'/exercises/'||id::VARCHAR||'#outdoor-import','ai_assisted',
  'Fachprüfung vor Einsatz. Last und Freizone vor Ort prüfen.'
FROM loaded_coaching WHERE locale='de';
DROP TABLE loaded_coaching;
DROP TABLE loaded_import;

-- Keep ambiguous variants separate. An explicit prior decision in either
-- direction wins. These are comparison tasks, never automatic merges.
CREATE TEMP TABLE priority_pairs AS
SELECT l.id AS first_id,r.id AS second_id,p.note
FROM (VALUES
  ('glute-bridge','hip raise (bent knee)','Hüftstreckung in Rückenlage mit gebeugten Knien'),
  ('split-squat','split squats','Kniebeuge in fester Schrittstellung'),
  ('side-plank','side bridge v. 2','Statischer Seitstütz auf dem Unterarm'),
  ('plank-shoulder-tap','shoulder tap','Schultertippen im hohen Stütz'),
  ('single-leg-glute-bridge','single leg bridge with outstretched leg','Einbeinige Brücke mit gestrecktem Spielbein'),
  ('wall-pushup','push-up (wall) v. 2','Liegestütz an der Wand'),
  ('hanging-straight-leg-raise','hanging leg raise','Gestrecktes Beinheben im Hang'),
  ('hanging-pike','hanging pike · Import','Hüftbeugung im Hang, Altersgrenze beachten'),
  ('hanging-oblique-knee-raise','hanging oblique knee raise · Import','Schräges Knieheben im Hang'),
  ('double-leg-calf-raise','bodyweight standing calf raise','Wadenheben, Wandstütz vergleichen'),
  ('scapular-pushup','push-up plus','Schulterblattbewegung, Ellenbogenstreckung vergleichen'),
  ('battle-rope-waves','battling ropes','Wechselseitige Seilwellen, Seiltyp prüfen'),
  ('farmer-carry','farmers walk','Beidseitiger Lastentransport, Gerät und Last prüfen'),
  ('walking-lunge-rotation','lunge with twist','Drehung im Ausfallschritt, Fortbewegung vergleichen'),
  ('bear crawl','alternating bear crawl','Diagonaler Bärengang'),
  ('forward lunge (male)','back and forth step','Vorwärtsschritt mit Rückkehr zum Stand'),
  ('skater hops','ski step','Einbeiniger Seitwärtssprung, Landung vergleichen'),
  ('run','run (equipment)','Wortgleiche Laufanleitung, Gerätebezug prüfen'),
  ('dumbbell lateral raise','dumbbell raise','Wortgleiche Anleitung, Bewegungsrichtung prüfen'),
  ('cable front shoulder raise','cable front raise','Wortgleiche Anleitung für Frontheben am Kabel'),
  ('barbell full squat (back pov)','barbell full squat (side pov)','Wortgleiche Anleitung, nur Kameraperspektive abweichend'),
  ('rear pull-up','weighted pull-up','Wortgleiche Anleitung trotz unterschiedlicher Lastangabe'),
  ('otis up','cocoons','Wortgleiche Anleitungen auf Deutsch und Englisch')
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
  ('named/outdoor/ankle-v2.png','53eb1cbe26f15cdf3569a686870982be88d79538f470d7dde0122ae553ec0788',2172,724,'ankle circles','1368','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 52c68ebf-d457-4a97-be4b-4f93b66399fc

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Sprunggelenke / Füße / Ankles / Feet, secondary: Waden / Calves

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Fußkreisen im Sitz
Summary: Fußgelenke mobilisieren
Purpose: Fußgelenke mobilisieren
Setup: Auf trockenem Boden sitzen, Beine lang, Hände hinter dem Körper abstützen.
Starting position: Auf trockenem Boden sitzen, Beine lang, Hände hinter dem Körper abstützen.
Ordered execution: 1. Auf trockenem Boden sitzen, Beine lang, Hände hinter dem Körper abstützen.
2. Eine Ferse leicht lösen und mit dem Fuß kleine Kreise zeichnen.
3. Richtung wechseln, absetzen und die andere Seite bewegen.
Finish and reset: Richtung wechseln, absetzen und die andere Seite bewegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Knie ruhig halten; Kein Druck am Endpunkt
Quality criteria: Knie ruhig halten. Kein Druck am Endpunkt.
Common mistakes and corrections: Kontrolle geht verloren. → Knie ruhig halten. Fußspitze heben und senken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Kein Druck am Endpunkt.
Prerequisites: Stoppsignal verstehen. Kein Druck am Endpunkt.
Fallback: Fußspitze heben und senken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated ankle circles
Summary: Mobilise ankles
Purpose: Mobilise ankles
Setup: Sit on dry ground with legs long and hands supporting you from behind.
Starting position: Sit on dry ground with legs long and hands supporting you from behind.
Ordered execution: 1. Sit on dry ground with legs long and hands supporting you from behind.
2. Lift one heel slightly and draw small circles with the foot.
3. Reverse, lower the heel and switch feet.
Finish and reset: Reverse, lower the heel and switch feet.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the knee still; Never force the end range
Quality criteria: Keep the knee still. Never force the end range.
Common mistakes and corrections: Control is lost. → Keep the knee still. Point and flex the foot.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Never force the end range.
Prerequisites: Understand the stop signal. Never force the end range.
Fallback: Point and flex the foot
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/abduction-v2.png','6e6da8d243e2647d2901ede3d9cfd4c6b8ba009d72e5ad50cebcea0ec6522ffb',2172,724,'side hip abduction','0710','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c00faaf2-0d00-43a0-9c1f-969b6af2bd8a

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Hüfte / Hips

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Seitliches Beinheben im Stand
Summary: Standbein stabilisieren
Purpose: Standbein stabilisieren
Setup: Mit seitlichem Abstand stehen, Hände an den Hüften.
Starting position: Mit seitlichem Abstand stehen, Hände an den Hüften.
Ordered execution: 1. Mit seitlichem Abstand stehen, Hände an den Hüften.
2. Gewicht auf links verlagern und das rechte Bein ein Stück seitlich anheben.
3. Fuß leise absetzen und wechseln.
Finish and reset: Fuß leise absetzen und wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Becken waagerecht halten; Oberkörper bleibt aufrecht
Quality criteria: Becken waagerecht halten. Oberkörper bleibt aufrecht.
Common mistakes and corrections: Kontrolle geht verloren. → Becken waagerecht halten. Fuß seitlich auftippen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Oberkörper bleibt aufrecht.
Prerequisites: Stoppsignal verstehen. Oberkörper bleibt aufrecht.
Fallback: Fuß seitlich auftippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing side leg raise
Summary: Steady the supporting leg
Purpose: Steady the supporting leg
Setup: Stand with lateral clearance and hands on hips.
Starting position: Stand with lateral clearance and hands on hips.
Ordered execution: 1. Stand with lateral clearance and hands on hips.
2. Shift onto the left foot and lift the right leg slightly sideways.
3. Lower quietly and change sides.
Finish and reset: Lower quietly and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips level; Stay upright
Quality criteria: Keep hips level. Stay upright.
Common mistakes and corrections: Control is lost. → Keep hips level. Tap to the side.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Stay upright.
Prerequisites: Understand the stop signal. Stay upright.
Fallback: Tap to the side
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/reach-v2.png','3eb34ef1973cb10466dbd6e2d82d58022c38a405f80da5a3c4d212550f09b50a',2172,724,'squat to overhead reach','1685','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: fb1f06e7-008e-4e59-b389-0f660c5d8a97

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Kniebeuge / Squat

German exercise reference
Name: Kniebeuge mit Hochstrecken
Summary: Beine und Arme koordinieren
Purpose: Beine und Arme koordinieren
Setup: Schulterbreit stehen, Raum über dem Kopf prüfen.
Starting position: Schulterbreit stehen, Raum über dem Kopf prüfen.
Ordered execution: 1. Schulterbreit stehen, Raum über dem Kopf prüfen.
2. Hüfte leicht nach hinten unten führen, dann aufstehen und beide Arme anheben.
3. Arme senken, Füße am Boden lassen und neu ausrichten.
Finish and reset: Arme senken, Füße am Boden lassen und neu ausrichten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Knie folgen den Fußspitzen; Ohne Hohlkreuz strecken
Quality criteria: Knie folgen den Fußspitzen. Ohne Hohlkreuz strecken.
Common mistakes and corrections: Kontrolle geht verloren. → Knie folgen den Fußspitzen. Mini-Kniebeuge ohne Armhub.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Hohlkreuz strecken.
Prerequisites: Stoppsignal verstehen. Ohne Hohlkreuz strecken.
Fallback: Mini-Kniebeuge ohne Armhub
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Squat to overhead reach
Summary: Coordinate legs and arms
Purpose: Coordinate legs and arms
Setup: Stand shoulder-width with clear space overhead.
Starting position: Stand shoulder-width with clear space overhead.
Ordered execution: 1. Stand shoulder-width with clear space overhead.
2. Sit back into a shallow squat, stand and reach both arms up.
3. Lower arms, keep feet down and reset.
Finish and reset: Lower arms, keep feet down and reset.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees over toes; Reach without arching
Quality criteria: Track knees over toes. Reach without arching.
Common mistakes and corrections: Control is lost. → Track knees over toes. Mini squat without reaching.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Reach without arching.
Prerequisites: Understand the stop signal. Reach without arching.
Fallback: Mini squat without reaching
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/archer-v2.png','32f14b3f5a6464c744806b0038badddf070ca9f3181661355b122800ca77b209',2095,751,'standing archer','3669','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d93c2595-e967-4402-a9d3-f1771607cdc5

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Rotieren / Rotate

German exercise reference
Name: Bogenschütze ohne Gerät
Summary: Brustkorb sanft drehen
Purpose: Brustkorb sanft drehen
Setup: Mit beidseitig freiem Armraum stehen, beide Arme nach vorne strecken.
Starting position: Mit beidseitig freiem Armraum stehen, beide Arme nach vorne strecken.
Ordered execution: 1. Mit beidseitig freiem Armraum stehen, beide Arme nach vorne strecken.
2. Eine Hand nach hinten öffnen und den Brustkorb sanft mitdrehen.
3. Beide Hände nach vorne führen und die Seite wechseln.
Finish and reset: Beide Hände nach vorne führen und die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Becken ruhig halten; Ohne Schwung öffnen
Quality criteria: Becken ruhig halten. Ohne Schwung öffnen.
Common mistakes and corrections: Kontrolle geht verloren. → Becken ruhig halten. Nur einen Arm leicht öffnen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Schwung öffnen.
Prerequisites: Stoppsignal verstehen. Ohne Schwung öffnen.
Fallback: Nur einen Arm leicht öffnen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing archer reach
Summary: Mobilise the upper trunk
Purpose: Mobilise the upper trunk
Setup: Stand with clear space to each side and reach forward with both arms.
Starting position: Stand with clear space to each side and reach forward with both arms.
Ordered execution: 1. Stand with clear space to each side and reach forward with both arms.
2. Open one arm back and turn the chest gently with it.
3. Bring hands forward and alternate sides.
Finish and reset: Bring hands forward and alternate sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips still; Open without momentum
Quality criteria: Keep hips still. Open without momentum.
Common mistakes and corrections: Control is lost. → Keep hips still. Open one arm slightly.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Open without momentum.
Prerequisites: Understand the stop signal. Open without momentum.
Fallback: Open one arm slightly
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/side-v2.png','baed80564917a70b31cfe18ef77c1c511019bfe6ec5c93b0d5c4886db06b6741',2172,724,'standing lateral stretch','0794','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 49b3bc15-bfe0-4e5c-93d6-a0b1157a50c6

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Seitlicher Core / Obliques, secondary: Core / Core

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Seitneigung im Stand
Summary: Flanke locker dehnen
Purpose: Flanke locker dehnen
Setup: Mit Platz für beide Arme stehen, Knie locker, Arme seitwärts öffnen.
Starting position: Mit Platz für beide Arme stehen, Knie locker, Arme seitwärts öffnen.
Ordered execution: 1. Mit Platz für beide Arme stehen, Knie locker, Arme seitwärts öffnen.
2. Oberkörper leicht nach rechts neigen, beide Füße belastet lassen.
3. Langsam aufrichten und links wiederholen.
Finish and reset: Langsam aufrichten und links wiederholen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Brust zeigt nach vorn; Nicht federn
Quality criteria: Brust zeigt nach vorn. Nicht federn.
Common mistakes and corrections: Kontrolle geht verloren. → Brust zeigt nach vorn. Hände an die Hüften legen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nicht federn.
Prerequisites: Stoppsignal verstehen. Nicht federn.
Fallback: Hände an die Hüften legen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing side bend
Summary: Ease into a side stretch
Purpose: Ease into a side stretch
Setup: Stand with knees soft and arms open in clear space.
Starting position: Stand with knees soft and arms open in clear space.
Ordered execution: 1. Stand with knees soft and arms open in clear space.
2. Lean slightly right with weight on both feet.
3. Return slowly and repeat left.
Finish and reset: Return slowly and repeat left.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep chest forward; Do not bounce
Quality criteria: Keep chest forward. Do not bounce.
Common mistakes and corrections: Control is lost. → Keep chest forward. Place hands on hips.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not bounce.
Prerequisites: Understand the stop signal. Do not bounce.
Fallback: Place hands on hips
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/stretch-v2.png','cd23b5e3578c9e16382c31b1f4430985b042e6187648bc8fa2246eef81242b1a',2172,724,'leg up hamstring stretch','1576','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cce75f68-b62b-4afd-8166-eb4a7862707a

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel hinten / Hamstrings, secondary: Hüfte / Hips

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Beinrückseite in Rückenlage dehnen
Summary: Oberschenkelrückseite entspannen
Purpose: Oberschenkelrückseite entspannen
Setup: Auf weichem trockenem Boden auf dem Rücken liegen, ein Bein aufstellen.
Starting position: Auf weichem trockenem Boden auf dem Rücken liegen, ein Bein aufstellen.
Ordered execution: 1. Auf weichem trockenem Boden auf dem Rücken liegen, ein Bein aufstellen.
2. Anderen Oberschenkel von hinten halten und das Knie sanft öffnen.
3. Wieder beugen, Fuß abstellen und wechseln.
Finish and reset: Wieder beugen, Fuß abstellen und wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kopf ablegen; Nie am Knie ziehen
Quality criteria: Kopf ablegen. Nie am Knie ziehen.
Common mistakes and corrections: Kontrolle geht verloren. → Kopf ablegen. Knie deutlich gebeugt lassen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nie am Knie ziehen.
Prerequisites: Stoppsignal verstehen. Nie am Knie ziehen.
Fallback: Knie deutlich gebeugt lassen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine hamstring stretch
Summary: Ease hamstring tension
Purpose: Ease hamstring tension
Setup: Lie on your back on dry soft ground with one foot planted.
Starting position: Lie on your back on dry soft ground with one foot planted.
Ordered execution: 1. Lie on your back on dry soft ground with one foot planted.
2. Support the other thigh from behind and gently extend the knee.
3. Bend again, lower the foot and switch.
Finish and reset: Bend again, lower the foot and switch.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Rest the head; Never pull on the knee
Quality criteria: Rest the head. Never pull on the knee.
Common mistakes and corrections: Control is lost. → Rest the head. Keep the knee bent.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Never pull on the knee.
Prerequisites: Understand the stop signal. Never pull on the knee.
Fallback: Keep the knee bent
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/stride-v2.png','e495b87e359e030c978f03b6a70d269ee6a0294e5d0cd93bf927f7c6fa118094',2172,724,'short stride run','3656','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b47dbab2-e1c8-4a94-b5e8-5034870d19d6

Category and type: running; endurance

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Laufen / Run

German exercise reference
Name: Kurzer Schritt auf der Laufbahn
Summary: Schrittfrequenz kontrollieren
Purpose: Schrittfrequenz kontrollieren
Setup: Auf einer ebenen freien Bahn mit Auslauf locker am Platz anlaufen.
Starting position: Auf einer ebenen freien Bahn mit Auslauf locker am Platz anlaufen.
Ordered execution: 1. Auf einer ebenen freien Bahn mit Auslauf locker am Platz anlaufen.
2. In kurzen leichten Schritten vorwärts laufen, Arme locker mitnehmen.
3. Zum Gehen abbremsen und außen zurückgehen.
Finish and reset: Zum Gehen abbremsen und außen zurückgehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Leise unter dem Körper aufsetzen; Getrennte Bahnen, kein Überholen
Quality criteria: Leise unter dem Körper aufsetzen. Getrennte Bahnen, kein Überholen.
Common mistakes and corrections: Kontrolle geht verloren. → Leise unter dem Körper aufsetzen. Kurze Gehschritte.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Getrennte Bahnen, kein Überholen.
Prerequisites: Stoppsignal verstehen. Getrennte Bahnen, kein Überholen.
Fallback: Kurze Gehschritte
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Short-stride run
Summary: Control stride rhythm
Purpose: Control stride rhythm
Setup: Jog gently in place on a clear level lane with space to slow down.
Starting position: Jog gently in place on a clear level lane with space to slow down.
Ordered execution: 1. Jog gently in place on a clear level lane with space to slow down.
2. Run forward with short light steps and relaxed arms.
3. Ease into walking and return outside the lane.
Finish and reset: Ease into walking and return outside the lane.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Land quietly under the body; Separate lanes and no overtaking
Quality criteria: Land quietly under the body. Separate lanes and no overtaking.
Common mistakes and corrections: Control is lost. → Land quietly under the body. Short walking steps.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Separate lanes and no overtaking.
Prerequisites: Understand the stop signal. Separate lanes and no overtaking.
Fallback: Short walking steps
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/calf-v2.png','2ea1f98a4480d018a2ddec28b9e7c4fde25f10c1ae1413733dae79cf65a39fac',2086,754,'one leg floor calf raise','1387','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 51132f1b-2874-499d-ab77-b99096966bcc

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 9; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Waden / Calves, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Balancieren / Balance

German exercise reference
Name: Wadenheben einbeinig mit Wandstütz
Summary: Fußgelenk unter Last stabilisieren
Purpose: Fußgelenk unter Last stabilisieren
Setup: Vor einer festen Wand stehen, Hände auflegen und einen Fuß leicht lösen.
Starting position: Vor einer festen Wand stehen, Hände auflegen und einen Fuß leicht lösen.
Ordered execution: 1. Vor einer festen Wand stehen, Hände auflegen und einen Fuß leicht lösen.
2. Ferse des Standbeins langsam anheben, Ballen am Boden lassen.
3. Ferse kontrolliert senken, dann Seite wechseln.
Finish and reset: Ferse kontrolliert senken, dann Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Fuß nicht nach außen kippen; Nur auf ebener Fläche
Quality criteria: Fuß nicht nach außen kippen. Nur auf ebener Fläche.
Common mistakes and corrections: Kontrolle geht verloren. → Fuß nicht nach außen kippen. Beidbeinig heben.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur auf ebener Fläche.
Prerequisites: Stoppsignal verstehen. Nur auf ebener Fläche.
Fallback: Beidbeinig heben
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported single-leg calf raise
Summary: Steady the loaded ankle
Purpose: Steady the loaded ankle
Setup: Stand facing a stable wall, place hands on it and lift one foot slightly.
Starting position: Stand facing a stable wall, place hands on it and lift one foot slightly.
Ordered execution: 1. Stand facing a stable wall, place hands on it and lift one foot slightly.
2. Slowly lift the standing heel while keeping the forefoot grounded.
3. Lower the heel smoothly and change sides.
Finish and reset: Lower the heel smoothly and change sides.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the ankle from rolling out; Use level ground only
Quality criteria: Keep the ankle from rolling out. Use level ground only.
Common mistakes and corrections: Control is lost. → Keep the ankle from rolling out. Lift both heels together.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Use level ground only.
Prerequisites: Understand the stop signal. Use level ground only.
Fallback: Lift both heels together
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/broad-v2.png','53a90d8b2a5e07511141bcab6d51f5eba93cbd9688938bdcd8020733b0457eef',2172,724,'forward jump','1472','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 06151655-4a68-41df-9fef-e0c88bf80c9b

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 10; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Springen / Jump, Landen / Land

German exercise reference
Name: Standweitsprung mit Stopp
Summary: Nach vorn springen und stabil landen
Purpose: Nach vorn springen und stabil landen
Setup: Eigene freie Landebahn prüfen, aus dem Stand leicht beugen und Arme zurücknehmen.
Starting position: Eigene freie Landebahn prüfen, aus dem Stand leicht beugen und Arme zurücknehmen.
Ordered execution: 1. Eigene freie Landebahn prüfen, aus dem Stand leicht beugen und Arme zurücknehmen.
2. Kurz nach vorne springen und auf beiden Füßen weich landen.
3. Gleichgewicht halten, dann seitlich austreten.
Finish and reset: Gleichgewicht halten, dann seitlich austreten.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Landung zuerst ohne Sprung zeigen; Kein Weitenvergleich oder Folgesprung
Quality criteria: Landung zuerst ohne Sprung zeigen. Kein Weitenvergleich oder Folgesprung.
Common mistakes and corrections: Kontrolle geht verloren. → Landung zuerst ohne Sprung zeigen. Vorsteigen und stoppen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Kein Weitenvergleich oder Folgesprung.
Prerequisites: Stoppsignal verstehen. Kein Weitenvergleich oder Folgesprung.
Fallback: Vorsteigen und stoppen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Standing broad jump and stick
Summary: Practise a stable forward landing
Purpose: Practise a stable forward landing
Setup: Check a separate landing lane, dip gently and take arms back.
Starting position: Check a separate landing lane, dip gently and take arms back.
Ordered execution: 1. Check a separate landing lane, dip gently and take arms back.
2. Jump a short distance forward and land softly on both feet.
3. Hold balance then step out to the side.
Finish and reset: Hold balance then step out to the side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Demonstrate the landing without a jump first; No distance contests or rebound jumps
Quality criteria: Demonstrate the landing without a jump first. No distance contests or rebound jumps.
Common mistakes and corrections: Control is lost. → Demonstrate the landing without a jump first. Step forward and stop.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. No distance contests or rebound jumps.
Prerequisites: Understand the stop signal. No distance contests or rebound jumps.
Fallback: Step forward and stop
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/lunge-v2.png','83b9396f6a96dede171bb1de98023342e19942ff6cd464df24dfd9ba316d6dc7',2172,724,'forward lunge (male)','3470','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f5a33563-5fe3-48e8-8ecd-547cfd6b7b72

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core, secondary: Gesäß / Glutes

Movement patterns: Rumpf stabilisieren / Brace, Ausfallschritt / Lunge

German exercise reference
Name: Ausfallschritt vorwärts
Summary: Vorwärtsschritt kontrolliert abbremsen
Purpose: Vorwärtsschritt kontrolliert abbremsen
Setup: Aufrecht mit einer freien Schrittlänge vor dem Körper stehen.
Starting position: Aufrecht mit einer freien Schrittlänge vor dem Körper stehen.
Ordered execution: 1. Aufrecht mit einer freien Schrittlänge vor dem Körper stehen.
2. Auf zwei gedachten Schienen vortreten und beide Knie leicht beugen.
3. Über den vorderen Fuß zurückdrücken und wechseln.
Finish and reset: Über den vorderen Fuß zurückdrücken und wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Vordere Ferse unten lassen; Knie in Fußrichtung führen
Quality criteria: Vordere Ferse unten lassen. Knie in Fußrichtung führen.
Common mistakes and corrections: Kontrolle geht verloren. → Vordere Ferse unten lassen. Nur vorwärts tippen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Knie in Fußrichtung führen.
Prerequisites: Stoppsignal verstehen. Knie in Fußrichtung führen.
Fallback: Nur vorwärts tippen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Alternating forward lunge
Summary: Control forward deceleration
Purpose: Control forward deceleration
Setup: Stand tall with a clear stride ahead.
Starting position: Stand tall with a clear stride ahead.
Ordered execution: 1. Stand tall with a clear stride ahead.
2. Step forward on two imaginary tracks and soften both knees.
3. Push back through the front foot and switch.
Finish and reset: Push back through the front foot and switch.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep front heel down; Track knee over the foot
Quality criteria: Keep front heel down. Track knee over the foot.
Common mistakes and corrections: Control is lost. → Keep front heel down. Tap forward only.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Track knee over the foot.
Prerequisites: Understand the stop signal. Track knee over the foot.
Fallback: Tap forward only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/wall-v2.png','0a5bbe843dc9081fe0bb59f5e4baec0fc8dfbde558126c1ace79458a356ce7c9',2149,732,'high knee against wall','3636','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a49fa41f-be9b-4505-a332-4b6976301d4b

Category and type: warmup; drill

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Hüftbeuger / Hip Flexors, secondary: Waden / Calves, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace, Laufen / Run

German exercise reference
Name: Kniehub an der Wand
Summary: Kniehub bei stabilem Stütz üben
Purpose: Kniehub bei stabilem Stütz üben
Setup: Beide Hände an eine feste Wand legen und etwas zurücktreten.
Starting position: Beide Hände an eine feste Wand legen und etwas zurücktreten.
Ordered execution: 1. Beide Hände an eine feste Wand legen und etwas zurücktreten.
2. Ein Knie anheben, den Fuß absetzen und den anderen Fuß lösen.
3. Ruhig in den Stand kommen und Abstand zur Wand lösen.
Finish and reset: Ruhig in den Stand kommen und Abstand zur Wand lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Hände rutschfest aufsetzen; Nicht abspringen
Quality criteria: Hände rutschfest aufsetzen. Nicht abspringen.
Common mistakes and corrections: Kontrolle geht verloren. → Hände rutschfest aufsetzen. Im freien Stand marschieren.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nicht abspringen.
Prerequisites: Stoppsignal verstehen. Nicht abspringen.
Fallback: Im freien Stand marschieren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall knee drive
Summary: Practise knee drive with stable support
Purpose: Practise knee drive with stable support
Setup: Place hands against a solid wall and step back slightly.
Starting position: Place hands against a solid wall and step back slightly.
Ordered execution: 1. Place hands against a solid wall and step back slightly.
2. Drive one knee up, place the foot down and lift the other.
3. Come to a stop and step up to the wall.
Finish and reset: Come to a stop and step up to the wall.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Use a secure hand position; Do not jump
Quality criteria: Use a secure hand position. Do not jump.
Common mistakes and corrections: Control is lost. → Use a secure hand position. March upright.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not jump.
Prerequisites: Understand the stop signal. Do not jump.
Fallback: March upright
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/monster-v2.png','42206b9eacd2f1bd3cd455904016da2b42d5701fae1beacf17f28a910ad303d3',2172,724,'monster walk','0628','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: aa1008f3-0d93-442b-8237-fcfb22c2b36b

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 10; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Hüfte / Hips

Movement patterns: Rumpf stabilisieren / Brace, Gehen / Walk

German exercise reference
Name: Seitgang mit Miniband
Summary: Hüfte seitlich stabilisieren
Purpose: Hüfte seitlich stabilisieren
Setup: Intaktes leichtes Miniband um beide Knöchel legen, Knie locker, seitlich Platz schaffen.
Starting position: Intaktes leichtes Miniband um beide Knöchel legen, Knie locker, seitlich Platz schaffen.
Ordered execution: 1. Intaktes leichtes Miniband um beide Knöchel legen, Knie locker, seitlich Platz schaffen.
2. Kleinen Seitwärtsschritt machen und den anderen Fuß kontrolliert nachsetzen.
3. Richtung wechseln, zum Abnehmen des Bands hinsetzen.
Finish and reset: Richtung wechseln, zum Abnehmen des Bands hinsetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Füße parallel lassen; Bei Stolpern sofort stoppen
Quality criteria: Füße parallel lassen. Bei Stolpern sofort stoppen.
Common mistakes and corrections: Kontrolle geht verloren. → Füße parallel lassen. Ohne Band seitwärts gehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Bei Stolpern sofort stoppen.
Prerequisites: Stoppsignal verstehen. Bei Stolpern sofort stoppen.
Fallback: Ohne Band seitwärts gehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Lateral mini-band walk
Summary: Stabilise hips laterally
Purpose: Stabilise hips laterally
Setup: Fit an intact light loop around both ankles, soften knees and clear the side path.
Starting position: Fit an intact light loop around both ankles, soften knees and clear the side path.
Ordered execution: 1. Fit an intact light loop around both ankles, soften knees and clear the side path.
2. Take a small side step then bring the other foot along under control.
3. Change direction and sit down to remove the band.
Finish and reset: Change direction and sit down to remove the band.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep feet parallel; Stop immediately if stumbling
Quality criteria: Keep feet parallel. Stop immediately if stumbling.
Common mistakes and corrections: Control is lost. → Keep feet parallel. Side step without band.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Stop immediately if stumbling.
Prerequisites: Understand the stop signal. Stop immediately if stumbling.
Fallback: Side step without band
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.
Frame 3 clarification: the athlete must be fully SEATED ON THE FLOOR, buttocks touching the floor, feet and legs extended out in front, hands removing the loop. Never show a squat or crouch in frame 3.'),
  ('named/outdoor/reverse-v2.png','f852bd7dfae7bbff6dc69f6ffabb715599ededde05260d49e6a3fa1902ec252d',2172,724,'posterior step to overhead reach','1687','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6f1503d2-9c7c-451a-8e22-81ad2fb81ce5

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Ausfallschritt / Lunge

German exercise reference
Name: Rückwärtsschritt mit Armheben
Summary: Rückwärtsschritt und Armhub abstimmen
Purpose: Rückwärtsschritt und Armhub abstimmen
Setup: Platz hinter dem Körper und über Kopf prüfen, aufrecht stehen.
Starting position: Platz hinter dem Körper und über Kopf prüfen, aufrecht stehen.
Ordered execution: 1. Platz hinter dem Körper und über Kopf prüfen, aufrecht stehen.
2. Auf einem Fuß nach hinten treten, Knie flach beugen und Arme bequem anheben.
3. Vorderen Fuß belasten, zurückkommen und wechseln.
Finish and reset: Vorderen Fuß belasten, zurückkommen und wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Becken nach vorn ausrichten; Rippen nicht hochschieben
Quality criteria: Becken nach vorn ausrichten. Rippen nicht hochschieben.
Common mistakes and corrections: Kontrolle geht verloren. → Becken nach vorn ausrichten. Rückwärts tippen ohne Armhub.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Rippen nicht hochschieben.
Prerequisites: Stoppsignal verstehen. Rippen nicht hochschieben.
Fallback: Rückwärts tippen ohne Armhub
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Reverse lunge and reach
Summary: Coordinate stepping back and reaching
Purpose: Coordinate stepping back and reaching
Setup: Check space behind and overhead, then stand tall.
Starting position: Check space behind and overhead, then stand tall.
Ordered execution: 1. Check space behind and overhead, then stand tall.
2. Step one foot back, bend knees slightly and raise arms comfortably.
3. Press through the front foot, return and alternate.
Finish and reset: Press through the front foot, return and alternate.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Face hips forward; Keep ribs down
Quality criteria: Face hips forward. Keep ribs down.
Common mistakes and corrections: Control is lost. → Face hips forward. Tap back without reaching.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Keep ribs down.
Prerequisites: Understand the stop signal. Keep ribs down.
Fallback: Tap back without reaching
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/twist-v2.png','b551fffa27a2e68e63509c78621695188017c3b4946bd2efb96b5c450c69cba2',2149,732,'squat to overhead reach with twist','1686','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5a69fa88-35de-4462-b49d-ffb09197b5d8

Category and type: balance-agility; drill

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders

Movement patterns: Rotieren / Rotate, Kniebeuge / Squat

German exercise reference
Name: Kniebeuge mit Strecken und Drehen
Summary: Aufrichten und Drehen trennen
Purpose: Aufrichten und Drehen trennen
Setup: Mit freiem Armraum schulterbreit stehen.
Starting position: Mit freiem Armraum schulterbreit stehen.
Ordered execution: 1. Mit freiem Armraum schulterbreit stehen.
2. Flach beugen, aufstehen, Arme heben und den Brustkorb leicht zur Seite drehen.
3. Zur Mitte zurückkehren, Arme lösen und die Richtung wechseln.
Finish and reset: Zur Mitte zurückkehren, Arme lösen und die Richtung wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Erst im Stand drehen; Knie nicht verdrehen
Quality criteria: Erst im Stand drehen. Knie nicht verdrehen.
Common mistakes and corrections: Kontrolle geht verloren. → Erst im Stand drehen. Nur aufrichten und strecken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Knie nicht verdrehen.
Prerequisites: Stoppsignal verstehen. Knie nicht verdrehen.
Fallback: Nur aufrichten und strecken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Squat with reach and turn
Summary: Separate rising and turning
Purpose: Separate rising and turning
Setup: Stand shoulder-width with clear arm space.
Starting position: Stand shoulder-width with clear arm space.
Ordered execution: 1. Stand shoulder-width with clear arm space.
2. Squat shallowly, stand, raise arms and turn the chest slightly to one side.
3. Return to centre, lower arms and change direction.
Finish and reset: Return to centre, lower arms and change direction.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Turn only when standing; Never twist the knees
Quality criteria: Turn only when standing. Never twist the knees.
Common mistakes and corrections: Control is lost. → Turn only when standing. Rise and reach only.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Never twist the knees.
Prerequisites: Understand the stop signal. Never twist the knees.
Fallback: Rise and reach only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/chest-v2.png','0d8828e192902eff07b0598125a4fe87defadd96226c402d44197a6b3228dc88',2172,724,'medicine ball chest pass','1302','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1c73753f-a33c-4dcc-b924-4eba0a165645

Category and type: strength; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Medizinball / Medicine Ball (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, primary: Schultern / Shoulders, primary: Trizeps / Triceps

Movement patterns: Drücken / Push, Werfen / Throw

German exercise reference
Name: Medizinball-Brustpass
Summary: Einen gezielten Pass dosieren.
Purpose: Einen gezielten Pass dosieren.
Setup: Leichten weichen Ball und eine freie Wurfgasse für ein Paar prüfen.
Starting position: Mit stabilem Stand den Ball vor der Brust halten.
Ordered execution: 1. Mit stabilem Stand den Ball vor der Brust halten.
2. Erst auf Bereitschaftszeichen mit beiden Händen kontrolliert zur Brust des Gegenübers passen.
3. Empfänger federt mit den Armen ab und wartet auf ein neues Signal.
Finish and reset: Empfänger federt mit den Armen ab und wartet auf ein neues Signal.
Breathing cue: Weiteratmen.
Tempo cue: Einzelversuche ohne Zeitdruck.
Coaching cues: Nicht auf den Kopf zielen.; Nur ein Paar je Gasse. Vor dem Ballholen alle Würfe stoppen.
Quality criteria: Nicht auf den Kopf zielen.
Common mistakes and corrections: Nicht auf den Kopf zielen. → Ball am Boden zurollen.
Safety notes: Direkte Aufsicht. Last individuell prüfen. Bei Kontrollverlust, Schmerzen oder Nässe abbrechen. Nur ein Paar je Gasse. Vor dem Ballholen alle Würfe stoppen.
Prerequisites: Leichten weichen Ball und eine freie Wurfgasse für ein Paar prüfen.
Fallback: Ball am Boden zurollen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Medicine ball chest pass
Summary: Control pass direction and force.
Purpose: Control pass direction and force.
Setup: Check a light soft ball and a clear throwing lane for one pair.
Starting position: Stand firmly with the ball at chest level.
Ordered execution: 1. Stand firmly with the ball at chest level.
2. Wait for the ready signal, then make a controlled two-handed chest pass.
3. Receiver absorbs the catch with soft elbows and waits for a new signal.
Finish and reset: Receiver absorbs the catch with soft elbows and waits for a new signal.
Breathing cue: Keep breathing.
Tempo cue: Single attempts without time pressure.
Coaching cues: Never aim at the head.; One pair per lane. Stop all throws before retrieving a ball.
Quality criteria: Never aim at the head.
Common mistakes and corrections: Never aim at the head. → Roll the ball on the ground.
Safety notes: Direct supervision. Check the load individually. Stop for loss of control, pain or wet ground. One pair per lane. Stop all throws before retrieving a ball.
Prerequisites: Check a light soft ball and a clear throwing lane for one pair.
Fallback: Roll the ball on the ground.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/curl-v2.png','8f1a6c672fdd1f3ea743bbcb1c66eeb332dfd37eb3b4ffb7bd257425f99aa6a2',2172,724,'reverse crunch','0872','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6a4df4e5-1a4d-48dd-be07-ce821e2e65ab

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 12; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Umgekehrter Crunch
Summary: Becken kontrolliert einrollen
Purpose: Becken kontrolliert einrollen
Setup: Auf trockenem weichem Boden liegen, Arme seitlich, Beine im rechten Winkel anheben.
Starting position: Auf trockenem weichem Boden liegen, Arme seitlich, Beine im rechten Winkel anheben.
Ordered execution: 1. Auf trockenem weichem Boden liegen, Arme seitlich, Beine im rechten Winkel anheben.
2. Ausatmen und das Becken nur leicht von der Unterlage rollen.
3. Langsam ablegen und Füße nacheinander abstellen.
Finish and reset: Langsam ablegen und Füße nacheinander abstellen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Nacken locker lassen; Beine nicht schwingen
Quality criteria: Nacken locker lassen. Beine nicht schwingen.
Common mistakes and corrections: Kontrolle geht verloren. → Nacken locker lassen. Becken kippen, Füße aufgestellt.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Beine nicht schwingen.
Prerequisites: Stoppsignal verstehen. Beine nicht schwingen.
Fallback: Becken kippen, Füße aufgestellt
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Reverse crunch
Summary: Practise a controlled pelvic curl
Purpose: Practise a controlled pelvic curl
Setup: Lie on soft dry ground, arms by sides and legs bent at right angles.
Starting position: Lie on soft dry ground, arms by sides and legs bent at right angles.
Ordered execution: 1. Lie on soft dry ground, arms by sides and legs bent at right angles.
2. Exhale and curl the pelvis just off the ground.
3. Lower slowly and put one foot down at a time.
Finish and reset: Lower slowly and put one foot down at a time.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Relax the neck; Never swing the legs
Quality criteria: Relax the neck. Never swing the legs.
Common mistakes and corrections: Control is lost. → Relax the neck. Tilt pelvis with feet planted.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Never swing the legs.
Prerequisites: Understand the stop signal. Never swing the legs.
Fallback: Tilt pelvis with feet planted
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/wide-v2.png','acdafc50a5d4d2def986e1be2ba75f4325bb6d4762bb18cdf80014e95a694afa',2172,724,'wide hand push up','1311','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 29ee4bbc-7634-4233-9f16-466c5bcdda03

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Breiter Liegestütz
Summary: Druckkraft mit breiterem Stütz üben
Purpose: Druckkraft mit breiterem Stütz üben
Setup: Im hohen Stütz Hände auf griffigem Boden etwas breiter als die Schultern setzen.
Starting position: Im hohen Stütz Hände auf griffigem Boden etwas breiter als die Schultern setzen.
Ordered execution: 1. Im hohen Stütz Hände auf griffigem Boden etwas breiter als die Schultern setzen.
2. Brust kontrolliert nur bis zur stabilen Tiefe absenken.
3. In einer Linie hochdrücken und Knie absetzen.
Finish and reset: In einer Linie hochdrücken und Knie absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Schultern nicht hochziehen; Keine extreme Griffbreite
Quality criteria: Schultern nicht hochziehen. Keine extreme Griffbreite.
Common mistakes and corrections: Kontrolle geht verloren. → Schultern nicht hochziehen. Liegestütz an der Wand.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Keine extreme Griffbreite.
Prerequisites: Stoppsignal verstehen. Keine extreme Griffbreite.
Fallback: Liegestütz an der Wand
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wide push-up
Summary: Practise pressing with wider support
Purpose: Practise pressing with wider support
Setup: Start in a high plank with hands slightly beyond shoulders on non-slip ground.
Starting position: Start in a high plank with hands slightly beyond shoulders on non-slip ground.
Ordered execution: 1. Start in a high plank with hands slightly beyond shoulders on non-slip ground.
2. Lower the chest only as far as stable control allows.
3. Press up as a unit and lower knees.
Finish and reset: Press up as a unit and lower knees.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep shoulders away from ears; Avoid an extreme hand width
Quality criteria: Keep shoulders away from ears. Avoid an extreme hand width.
Common mistakes and corrections: Control is lost. → Keep shoulders away from ears. Wall push-up.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Avoid an extreme hand width.
Prerequisites: Understand the stop signal. Avoid an extreme hand width.
Fallback: Wall push-up
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/jump-v2.png','3c9af51ce871535551081e064d982a2cdf3843bf452ac8fb84bb6619bbc41052',2172,724,'jump squat v. 2','0513','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2d4a2cdf-5b74-4629-b2e7-ef9d52bc40b3

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: high; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Gesäß / Glutes, secondary: Waden / Calves, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Springen / Jump, Landen / Land, Kniebeuge / Squat

German exercise reference
Name: Kniebeugensprung mit Landestopp
Summary: Absprung und Landung kontrollieren
Purpose: Absprung und Landung kontrollieren
Setup: Ebene griffige Fläche und Kopffreiheit prüfen, Knie leicht beugen.
Starting position: Ebene griffige Fläche und Kopffreiheit prüfen, Knie leicht beugen.
Ordered execution: 1. Ebene griffige Fläche und Kopffreiheit prüfen, Knie leicht beugen.
2. Beidbeinig niedrig abspringen und in einer weichen Kniebeuge landen.
3. Landung halten, aufstehen und neu ansetzen.
Finish and reset: Landung halten, aufstehen und neu ansetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Knie folgen den Füßen; Keine Seriensprünge unter Ermüdung
Quality criteria: Knie folgen den Füßen. Keine Seriensprünge unter Ermüdung.
Common mistakes and corrections: Kontrolle geht verloren. → Knie folgen den Füßen. Ohne Sprung aufrichten.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Keine Seriensprünge unter Ermüdung.
Prerequisites: Stoppsignal verstehen. Keine Seriensprünge unter Ermüdung.
Fallback: Ohne Sprung aufrichten
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Squat jump and stick
Summary: Control take-off and landing
Purpose: Control take-off and landing
Setup: Check level ground, traction and overhead clearance, then dip gently.
Starting position: Check level ground, traction and overhead clearance, then dip gently.
Ordered execution: 1. Check level ground, traction and overhead clearance, then dip gently.
2. Jump low off both feet and land in a soft squat.
3. Hold the landing, stand up and reset.
Finish and reset: Hold the landing, stand up and reset.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Track knees over feet; No repeated jumps under fatigue
Quality criteria: Track knees over feet. No repeated jumps under fatigue.
Common mistakes and corrections: Control is lost. → Track knees over feet. Stand without jumping.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. No repeated jumps under fatigue.
Prerequisites: Understand the stop signal. No repeated jumps under fatigue.
Fallback: Stand without jumping
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/neutral-v2.png','fd9de0f0a4a8f42264b57b583205636364e481cde428c4a31bade8b83476e5d9',2172,724,'pull up (neutral grip)','0651','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 02256c5c-7bdd-4c7c-b4f9-fe5222df4e04

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Latissimus / Lats, secondary: Bizeps / Biceps, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Klimmzug im Parallelgriff
Summary: Zugkraft an parallelen Griffen üben
Purpose: Zugkraft an parallelen Griffen üben
Setup: Niedrige feste Parallelgriffe und freien Boden prüfen. Ohne Sprung greifen, Handflächen zueinander.
Starting position: Niedrige feste Parallelgriffe und freien Boden prüfen. Ohne Sprung greifen, Handflächen zueinander.
Ordered execution: 1. Niedrige feste Parallelgriffe und freien Boden prüfen. Ohne Sprung greifen, Handflächen zueinander.
2. Aus aktivem Hang kontrolliert hochziehen, Kinn ohne Vorstrecken über Griffhöhe bringen.
3. Langsam absenken und erst mit sicherem Bodenkontakt lösen.
Finish and reset: Langsam absenken und erst mit sicherem Bodenkontakt lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Kein Kipping oder Abspringen; Nur einzeln mit direkter Aufsicht und sicherem Aktivhang
Quality criteria: Kein Kipping oder Abspringen. Nur einzeln mit direkter Aufsicht und sicherem Aktivhang.
Common mistakes and corrections: Kontrolle geht verloren. → Kein Kipping oder Abspringen. Fußunterstützt ziehen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln mit direkter Aufsicht und sicherem Aktivhang.
Prerequisites: Stoppsignal verstehen. Nur einzeln mit direkter Aufsicht und sicherem Aktivhang.
Fallback: Fußunterstützt ziehen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Neutral-grip pull-up
Summary: Train pulling on parallel handles
Purpose: Train pulling on parallel handles
Setup: Check low fixed parallel handles and clear ground. Grip without jumping, palms facing.
Starting position: Check low fixed parallel handles and clear ground. Grip without jumping, palms facing.
Ordered execution: 1. Check low fixed parallel handles and clear ground. Grip without jumping, palms facing.
2. Pull smoothly from an active hang until chin clears the handles without reaching the neck.
3. Lower slowly and release only once feet are secure.
Finish and reset: Lower slowly and release only once feet are secure.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: No kipping or dropping; One at a time with direct supervision and a stable active hang
Quality criteria: No kipping or dropping. One at a time with direct supervision and a stable active hang.
Common mistakes and corrections: Control is lost. → No kipping or dropping. Pull with foot support.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. One at a time with direct supervision and a stable active hang.
Prerequisites: Understand the stop signal. One at a time with direct supervision and a stable active hang.
Fallback: Pull with foot support
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/outdoor/pushside-v2.png','4e3fa9011a900d4ae01020da1dfe7e9471dcda971f9c8edf53493736f99b74ef',2172,724,'push-up to side plank','0664','adult_man','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d70aea51-02b0-4f63-a59c-98510594566f

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Core / Core, secondary: Brust / Chest, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push, Rotieren / Rotate

German exercise reference
Name: Liegestütz zum Seitstütz
Summary: Druck und seitlichen Stütz verbinden
Purpose: Druck und seitlichen Stütz verbinden
Setup: Auf griffigem Boden in den hohen Stütz gehen, seitlichen Armraum prüfen.
Starting position: Auf griffigem Boden in den hohen Stütz gehen, seitlichen Armraum prüfen.
Ordered execution: 1. Auf griffigem Boden in den hohen Stütz gehen, seitlichen Armraum prüfen.
2. Einen kontrollierten Liegestütz ausführen, dann auf eine Hand verlagern und seitlich öffnen.
3. Beide Hände aufsetzen und erst stabil die Seite wechseln.
Finish and reset: Beide Hände aufsetzen und erst stabil die Seite wechseln.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Stützschulter aktiv halten; Nur mit sicherem Liege- und Seitstütz
Quality criteria: Stützschulter aktiv halten. Nur mit sicherem Liege- und Seitstütz.
Common mistakes and corrections: Kontrolle geht verloren. → Stützschulter aktiv halten. Seitstütz mit unterem Knie am Boden.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur mit sicherem Liege- und Seitstütz.
Prerequisites: Stoppsignal verstehen. Nur mit sicherem Liege- und Seitstütz.
Fallback: Seitstütz mit unterem Knie am Boden
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Push-up to side plank
Summary: Combine pressing with lateral support
Purpose: Combine pressing with lateral support
Setup: Set a high plank on firm ground with clear space to each side.
Starting position: Set a high plank on firm ground with clear space to each side.
Ordered execution: 1. Set a high plank on firm ground with clear space to each side.
2. Complete a controlled push-up, shift onto one hand and open sideways.
3. Replace both hands and steady yourself before alternating.
Finish and reset: Replace both hands and steady yourself before alternating.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep the supporting shoulder active; Require a steady push-up and side plank first
Quality criteria: Keep the supporting shoulder active. Require a steady push-up and side plank first.
Common mistakes and corrections: Control is lost. → Keep the supporting shoulder active. Side support with lower knee grounded.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Require a steady push-up and side plank first.
Prerequisites: Understand the stop signal. Require a steady push-up and side plank first.
Fallback: Side support with lower knee grounded
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.')
) m(file_name,digest,w,h,import_name,source_id,figure,prompt)
JOIN exercises e ON e.seed_key IS NULL AND e.canonical_name=m.import_name AND NOT e.archived
WHERE EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
    AND r.source_url='https://github.com/hasaneyldrm/exercises-dataset#'||m.source_id)
  AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id
    AND r.provider='OCRCraft' AND r.source_url='/exercises/'||e.id::VARCHAR||'#outdoor-import')
  AND NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND
    (a.storage_key=m.file_name OR (a.generation_status='generated' AND a.media_type IN ('image','illustration') AND a.review_status<>'rejected')));
UPDATE search_index_state SET status='dirty',last_error=NULL;
INSERT INTO schema_migrations(version,name) VALUES (99,'import_reviews_and_media');
COMMIT;
