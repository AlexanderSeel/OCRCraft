BEGIN TRANSACTION;

-- Only fill gaps in the original bilingual imports. Local media, jobs and decisions take precedence.
INSERT INTO exercise_media_assets (
  exercise_id,media_type,source_type,provider,model,style_profile,generation_prompt,
  generated_at,review_status,generation_status,storage_provider,storage_key,storage_uri,
  content_type,width,height,sha256,illustration_format,license_label,source_reference,
  usage_note,rights_status,biomechanics_review,text_match_review,is_primary,figure_presentation,sequence_step_count
)
SELECT e.id,'illustration','ai_generated','openai','Codex imagegen','ocrcraft-exercise-illustration-v2',
  m.prompt,current_timestamp,'pending','generated','filesystem',m.file_name,'/generated/exercises/'||m.file_name,
  'image/png',m.w,m.h,m.digest,'exercise_sequence','OCRCraft',m.source_url,
  'Bewegung und Aufbau vor Freigabe prüfen. Verify movement and setup before release.',
  'unreviewed','unreviewed','unreviewed',false,m.figure,3
FROM (VALUES
  ('named/startup/sit-up-v1.png','11faa9280255ae3c28aa9fe782a4fd5c60294e8ea415b478768af09620f95344',2172,724,'sit-up with arms on chest','33a40781-d614-48a6-93e8-35a598efc96b',12,'b49d4936f2aaf85f7cd8d0cde057ac6c4b051adf20c786d77b2216a390701b69','https://github.com/hasaneyldrm/exercises-dataset#3679','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 33a40781-d614-48a6-93e8-35a598efc96b

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 12; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Aufrollen mit gekreuzten Armen
Summary: Rumpf kontrolliert aufrichten
Purpose: Rumpf kontrolliert aufrichten
Setup: In Rückenlage Füße aufstellen, Arme vor der Brust kreuzen.
Starting position: In Rückenlage Füße aufstellen, Arme vor der Brust kreuzen.
Ordered execution: 1. In Rückenlage Füße aufstellen, Arme vor der Brust kreuzen.
2. Ausatmen und Oberkörper langsam in Richtung Knie aufrollen.
3. Ohne Schwung zurückrollen und Kopf ablegen.
Finish and reset: Ohne Schwung zurückrollen und Kopf ablegen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Füße nicht festhalten lassen; Bei Rückenbeschwerden abbrechen
Quality criteria: Füße nicht festhalten lassen. Bei Rückenbeschwerden abbrechen.
Common mistakes and corrections: Kontrolle geht verloren. → Füße nicht festhalten lassen. Nur Schultern leicht lösen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Bei Rückenbeschwerden abbrechen.
Prerequisites: Stoppsignal verstehen. Bei Rückenbeschwerden abbrechen.
Fallback: Nur Schultern leicht lösen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Cross-arm sit-up
Summary: Control trunk flexion
Purpose: Control trunk flexion
Setup: Lie on your back with feet planted and arms crossed at chest.
Starting position: Lie on your back with feet planted and arms crossed at chest.
Ordered execution: 1. Lie on your back with feet planted and arms crossed at chest.
2. Exhale and roll the torso slowly towards the knees.
3. Roll down without momentum and rest the head.
Finish and reset: Roll down without momentum and rest the head.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep feet unrestrained; Stop for back discomfort
Quality criteria: Keep feet unrestrained. Stop for back discomfort.
Common mistakes and corrections: Control is lost. → Keep feet unrestrained. Lift shoulders slightly only.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Stop for back discomfort.
Prerequisites: Understand the stop signal. Stop for back discomfort.
Fallback: Lift shoulders slightly only
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/startup/mountain-climber-v2.png','63f76577a7567bd99408a91c2ed008be1b1b78954766b899e9bf39cd7d36e1db',2172,724,'mountain climber','37214ebe-1efd-4272-abae-7ac3eb11b118',10,'1b7b6148c32f8f4ff47d812cc64a6c06b55574197a2e5a0ec1b2ef07d1699e15','https://github.com/hasaneyldrm/exercises-dataset#0630','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 37214ebe-1efd-4272-abae-7ac3eb11b118

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Core / Core, secondary: Hüftbeuger / Hip Flexors, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Laufen / Run

German exercise reference
Name: Bergsteiger im Wechsel
Summary: Schritte im Stütz koordinieren
Purpose: Schritte im Stütz koordinieren
Setup: Hohen Stütz auf griffigem Boden einnehmen, Hände unter den Schultern.
Starting position: Hohen Stütz auf griffigem Boden einnehmen, Hände unter den Schultern.
Ordered execution: 1. Hohen Stütz auf griffigem Boden einnehmen, Hände unter den Schultern.
2. Ein Knie kontrolliert nach vorne führen und den Fuß wieder zurücksetzen.
3. Seite wechseln und bei nachlassender Spannung Knie absetzen.
Finish and reset: Seite wechseln und bei nachlassender Spannung Knie absetzen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Becken ruhig halten; Ohne Sprung wechseln
Quality criteria: Becken ruhig halten. Ohne Sprung wechseln.
Common mistakes and corrections: Kontrolle geht verloren. → Becken ruhig halten. Im Stand marschieren.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Ohne Sprung wechseln.
Prerequisites: Stoppsignal verstehen. Ohne Sprung wechseln.
Fallback: Im Stand marschieren
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Controlled mountain climber
Summary: Coordinate steps in support
Purpose: Coordinate steps in support
Setup: Set a high plank on firm ground with hands under shoulders.
Starting position: Set a high plank on firm ground with hands under shoulders.
Ordered execution: 1. Set a high plank on firm ground with hands under shoulders.
2. Bring one knee forward under control and step the foot back.
3. Alternate and lower knees when tension fades.
Finish and reset: Alternate and lower knees when tension fades.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep hips steady; Switch without jumping
Quality criteria: Keep hips steady. Switch without jumping.
Common mistakes and corrections: Control is lost. → Keep hips steady. March in place.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Switch without jumping.
Prerequisites: Understand the stop signal. Switch without jumping.
Fallback: March in place
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.

Layout clarification: Wide front three-quarter perspective so BOTH legs and BOTH feet can be seen separately. Panel one high plank both legs straight. Panel two ONLY right knee near right elbow, left leg extended. Panel three ONLY left knee near left elbow, right leg extended. Make this side switch visually obvious, do not repeat poses. Each hand stays planted in every frame.'),
  ('named/startup/bear-crawl-v1.png','57f5906f453216fb6ceeb662a4c25cdf0fb951de591610a6027b4b0a2398e73d',2172,724,'bear crawl','6447ef20-74ec-4c9d-8b35-fc938eb6eab9',8,'745bda4024e0ebf26971d3e1d852b19e8c1a461748f2de5a50571cda5d49cb92','https://github.com/hasaneyldrm/exercises-dataset#3360','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6447ef20-74ec-4c9d-8b35-fc938eb6eab9

Category and type: ocr-skill; skill

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Hüfte / Hips

Movement patterns: Rumpf stabilisieren / Brace, Crawlen / Crawl

German exercise reference
Name: Bärengang diagonal
Summary: Gegengleiche Schritte unter Last koordinieren
Purpose: Gegengleiche Schritte unter Last koordinieren
Setup: Auf einer freien weichen Bahn im Vierfüßlerstand beginnen, Hände unter den Schultern.
Starting position: Auf einer freien weichen Bahn im Vierfüßlerstand beginnen, Hände unter den Schultern.
Ordered execution: 1. Auf einer freien weichen Bahn im Vierfüßlerstand beginnen, Hände unter den Schultern.
2. Knie knapp anheben und mit gegenüberliegender Hand und Fuß klein vorgehen.
3. Nach wenigen Schritten Knie ablegen und Bahn seitlich räumen.
Finish and reset: Nach wenigen Schritten Knie ablegen und Bahn seitlich räumen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Rücken lang halten; Keine Steine, Abstand nach vorn
Quality criteria: Rücken lang halten. Keine Steine, Abstand nach vorn.
Common mistakes and corrections: Kontrolle geht verloren. → Rücken lang halten. Auf Händen und Knien krabbeln.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Keine Steine, Abstand nach vorn.
Prerequisites: Stoppsignal verstehen. Keine Steine, Abstand nach vorn.
Fallback: Auf Händen und Knien krabbeln
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Diagonal bear crawl
Summary: Coordinate opposite limbs in support
Purpose: Coordinate opposite limbs in support
Setup: Start on all fours on a clear soft lane with hands below shoulders.
Starting position: Start on all fours on a clear soft lane with hands below shoulders.
Ordered execution: 1. Start on all fours on a clear soft lane with hands below shoulders.
2. Hover knees low and advance opposite hand and foot together in small steps.
3. After a few steps lower knees and exit to the side.
Finish and reset: After a few steps lower knees and exit to the side.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep back long; Check for stones and leave space ahead
Quality criteria: Keep back long. Check for stones and leave space ahead.
Common mistakes and corrections: Control is lost. → Keep back long. Crawl on hands and knees.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Check for stones and leave space ahead.
Prerequisites: Understand the stop signal. Check for stones and leave space ahead.
Fallback: Crawl on hands and knees
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/startup/wrist-circles-v1.png','b8e4b2f8d05b824a05b0e5782b24bd400de850420180d93869c5fc705116850c',2149,732,'wrist circles','f2a7f483-7668-4fb3-b798-d0766a238e45',6,'c945a8a3a5bcb0bdc81aa4479aac6dade388114c3400c80b0c238af9d4bd44d5','https://github.com/hasaneyldrm/exercises-dataset#1428','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f2a7f483-7668-4fb3-b798-d0766a238e45

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Handgelenkkreisen
Summary: Hände auf Stütz und Griff vorbereiten
Purpose: Hände auf Stütz und Griff vorbereiten
Setup: Aufrecht stehen und Arme locker nach vorne führen.
Starting position: Aufrecht stehen und Arme locker nach vorne führen.
Ordered execution: 1. Aufrecht stehen und Arme locker nach vorne führen.
2. Mit lockeren Fäusten kleine Kreise aus den Handgelenken zeichnen.
3. Richtung wechseln, dann Finger entspannen.
Finish and reset: Richtung wechseln, dann Finger entspannen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Unterarme ruhig halten; Fäuste nicht fest pressen
Quality criteria: Unterarme ruhig halten. Fäuste nicht fest pressen.
Common mistakes and corrections: Kontrolle geht verloren. → Unterarme ruhig halten. Finger öffnen und schließen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Fäuste nicht fest pressen.
Prerequisites: Stoppsignal verstehen. Fäuste nicht fest pressen.
Fallback: Finger öffnen und schließen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wrist circles
Summary: Prepare wrists for support and grip
Purpose: Prepare wrists for support and grip
Setup: Stand upright and hold arms loosely in front.
Starting position: Stand upright and hold arms loosely in front.
Ordered execution: 1. Stand upright and hold arms loosely in front.
2. With loose fists draw small circles from the wrists.
3. Reverse direction and relax fingers.
Finish and reset: Reverse direction and relax fingers.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Keep forearms still; Do not clench
Quality criteria: Keep forearms still. Do not clench.
Common mistakes and corrections: Control is lost. → Keep forearms still. Open and close fingers.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Do not clench.
Prerequisites: Understand the stop signal. Do not clench.
Fallback: Open and close fingers
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/startup/incline-push-up-v1.png','d90c97bb0d696636e83fb198c6e8b6431d52249a7bd8b5b829df088c59c536c6',2172,724,'incline push-up','1b81d509-4f49-4c42-a5ff-c234fa4d3a10',8,'defae18276be1be0d85ec0e5195eb4c1a5ac498c5c14ded4d16f7f6259f938d4','https://github.com/hasaneyldrm/exercises-dataset#0493','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1b81d509-4f49-4c42-a5ff-c234fa4d3a10

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Box / Kasten / Box (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, secondary: Core / Core, secondary: Trizeps / Triceps

Movement patterns: Rumpf stabilisieren / Brace, Drücken / Push

German exercise reference
Name: Liegestütz an fester Box
Summary: Druckkraft am erhöhten Stütz üben
Purpose: Druckkraft am erhöhten Stütz üben
Setup: Eine rutschfeste kippsichere Box prüfen, Hände schulterbreit auflegen und zurücktreten.
Starting position: Eine rutschfeste kippsichere Box prüfen, Hände schulterbreit auflegen und zurücktreten.
Ordered execution: 1. Eine rutschfeste kippsichere Box prüfen, Hände schulterbreit auflegen und zurücktreten.
2. Körper in einer Linie zur Box senken und gleichmäßig wegdrücken.
3. Zur Box gehen und Hände lösen.
Finish and reset: Zur Box gehen und Hände lösen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Ellbogen schräg zurückführen; Nur einzeln an geprüfter Box
Quality criteria: Ellbogen schräg zurückführen. Nur einzeln an geprüfter Box.
Common mistakes and corrections: Kontrolle geht verloren. → Ellbogen schräg zurückführen. Im Stand an der Wand drücken.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nur einzeln an geprüfter Box.
Prerequisites: Stoppsignal verstehen. Nur einzeln an geprüfter Box.
Fallback: Im Stand an der Wand drücken
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Incline box push-up
Summary: Practise pressing from elevated support
Purpose: Practise pressing from elevated support
Setup: Check a fixed non-slip box, set hands shoulder-width and step back.
Starting position: Check a fixed non-slip box, set hands shoulder-width and step back.
Ordered execution: 1. Check a fixed non-slip box, set hands shoulder-width and step back.
2. Lower in a straight line towards the box and press away evenly.
3. Step towards the box and release hands.
Finish and reset: Step towards the box and release hands.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Angle elbows back; One person per checked box
Quality criteria: Angle elbows back. One person per checked box.
Common mistakes and corrections: Control is lost. → Angle elbows back. Press against a wall while standing.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. One person per checked box.
Prerequisites: Understand the stop signal. One person per checked box.
Fallback: Press against a wall while standing
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/startup/butterfly-v1.png','9b44593166ee0def0042c16425a58cb58f41d1c06adefc3428b27e50c6ec0b24',2172,724,'butterfly yoga pose','c9c3258c-f1e5-4da2-8ad4-9e2cb3d9f5c0',6,'2ffaca48d7c1cd5c1120a40fd40c84ac02242265178861efed11a88af244f070','https://github.com/hasaneyldrm/exercises-dataset#1494','adult_woman','Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c9c3258c-f1e5-4da2-8ad4-9e2cb3d9f5c0

Category and type: cooldown; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision increased.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Adduktoren / Adductors, secondary: Hüfte / Hips

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Schmetterlingssitz
Summary: Innenseiten der Oberschenkel entspannen
Purpose: Innenseiten der Oberschenkel entspannen
Setup: Auf trockenem Boden sitzen, Fußsohlen zusammenführen.
Starting position: Auf trockenem Boden sitzen, Fußsohlen zusammenführen.
Ordered execution: 1. Auf trockenem Boden sitzen, Fußsohlen zusammenführen.
2. Füße locker halten, Knie ohne Druck zur Seite sinken lassen.
3. Knie zusammenführen und Beine locker ausstrecken.
Finish and reset: Knie zusammenführen und Beine locker ausstrecken.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Kontrolliert, ohne Zeitdruck.
Coaching cues: Wirbelsäule lang lassen; Nie auf die Knie drücken
Quality criteria: Wirbelsäule lang lassen. Nie auf die Knie drücken.
Common mistakes and corrections: Kontrolle geht verloren. → Wirbelsäule lang lassen. Füße weiter vorn abstellen.
Safety notes: Ebene, trockene Fläche und Abstand prüfen. Bei Schmerzen, Unsicherheit oder nachlassender Kontrolle stoppen. Nie auf die Knie drücken.
Prerequisites: Stoppsignal verstehen. Nie auf die Knie drücken.
Fallback: Füße weiter vorn abstellen
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Seated butterfly
Summary: Relax the inner thighs
Purpose: Relax the inner thighs
Setup: Sit on dry ground with soles together.
Starting position: Sit on dry ground with soles together.
Ordered execution: 1. Sit on dry ground with soles together.
2. Hold feet lightly and allow knees to open without pressure.
3. Bring knees together and relax the legs.
Finish and reset: Bring knees together and relax the legs.
Breathing cue: Breathe freely.
Tempo cue: Stay controlled without time pressure.
Coaching cues: Sit tall; Never press on knees
Quality criteria: Sit tall. Never press on knees.
Common mistakes and corrections: Control is lost. → Sit tall. Move feet farther forward.
Safety notes: Check for level dry ground and clearance. Stop for pain, uncertainty or loss of control. Never press on knees.
Prerequisites: Understand the stop signal. Never press on knees.
Fallback: Move feet farther forward
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.')
) m(file_name,digest,w,h,import_name,exercise_uuid,age,steps,source_url,figure,prompt)
JOIN exercises e ON e.id=m.exercise_uuid::UUID AND e.canonical_name=m.import_name
  AND e.seed_key IS NULL AND e.min_age=m.age AND NOT e.archived
WHERE EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id AND r.source_url=m.source_url)
  AND (SELECT sha256(string_agg(s.locale||s.step_order::VARCHAR||s.instruction,'' ORDER BY s.locale,s.step_order))
    FROM exercise_execution_steps s WHERE s.exercise_id=e.id)=m.steps
  AND NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.media_type IN ('image','illustration'))
  AND NOT EXISTS (SELECT 1 FROM exercise_image_generation_jobs j WHERE j.exercise_id=e.id)
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=e.id::VARCHAR);
INSERT INTO schema_migrations(version,name) VALUES (139,'startup_import_images');
COMMIT;
