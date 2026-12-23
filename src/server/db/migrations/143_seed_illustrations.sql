BEGIN TRANSACTION;

-- New seed illustrations are pending drafts. Never overwrite local media, review decisions or edits.
INSERT INTO exercise_media_assets (
  exercise_id,media_type,source_type,provider,model,style_profile,generation_prompt,
  generated_at,review_status,generation_status,storage_provider,storage_key,storage_uri,
  content_type,width,height,sha256,illustration_format,license_label,source_reference,
  usage_note,rights_status,biomechanics_review,text_match_review,is_primary,figure_presentation,sequence_step_count
)
SELECT e.id,'illustration','ai_generated','openai','Codex imagegen','ocrcraft-exercise-illustration-v2',
  m.prompt,current_timestamp,'pending','generated','filesystem',m.file_name,'/generated/exercises/'||m.file_name,
  'image/webp',m.w,m.h,m.digest,'exercise_sequence','OCRCraft','OCRCraft seed/'||m.seed,
  'Bewegung und Aufbau vor Freigabe prüfen. Verify movement and setup before release.',
  'unreviewed','unreviewed','unreviewed',false,m.figure,m.frames
FROM (VALUES
  ('named/seed-cards/hip-90-90-switch-v1.webp','c7c144ba837db50704f4ea0f6bde07ee9e64c06ca29bc5ffd9397c4553e26f51',2172,724,'hip-90-90-switch','90/90 Hip Switch',8,'513eaaf745c564e2222af1bfb22fb52af9c0a179e921c63aa044400637ceab16','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2dcbe7e5-e525-4769-bb73-e58218add94c

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: low; moderate.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Hüfte / Hips, secondary: Adduktoren / Adductors, secondary: Gesäß / Glutes

Movement patterns: Mobilisieren / Mobility, Rotieren / Rotate

German exercise reference
Name: 90/90 Hüftwechsel
Summary: Wechsle im Sitz kontrolliert zwischen zwei 90/90-Hüftpositionen und halte den Oberkörper ruhig.
Purpose: Verbessert kontrollierte Innen- und Außenrotation der Hüfte für tiefe Positionen, Crawls und Richtungswechsel.
Setup: Setze dich auf eine Matte und halte seitlich genug Platz für beide Knie frei.
Starting position: Aufrechter Sitz mit beiden Knien gebeugt; Hände dürfen hinter dem Körper leicht stützen.
Ordered execution: 1. Setze dich aufrecht mit gebeugten Knien und leichter Handstütze.
2. Führe beide Knie langsam gemeinsam zur anderen Seite.
3. Stabilisiere die neue 90/90-Position und wechsle zurück.
Finish and reset: In einer symmetrischen Sitzposition anhalten und Beine für die nächste Seite neu ordnen.
Breathing cue: Während des Wechsels ruhig ausatmen und in der Endposition einatmen.
Tempo cue: Langsam rotieren, kurz in jeder Seite stabilisieren und keinen Schwung nutzen.
Coaching cues: Aus der Hüfte rotieren; Kein Kniedruck
Quality criteria: Beide Sitzknochen bleiben möglichst kontrolliert und die Bewegung kommt aus der Hüfte statt aus erzwungenem Kniedruck.
Common mistakes and corrections: Die Knie werden mit Schwung in die Endposition gedrückt. → Tempo reduzieren, Hände stärker nutzen und den Bewegungsweg verkürzen.
Safety notes: Bewegungsweg bei Knie- oder Hüftschmerz verkürzen; Knie niemals in die Endposition drücken.
Prerequisites: Schmerzfreier Sitz mit gebeugten Knien.
Fallback: Sitzende Hüftrotation mit kleinerem Bewegungsweg.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: 90/90 Hip Switch
Summary: Move with control between two seated 90/90 hip positions while keeping the trunk calm.
Purpose: Improves controlled hip internal and external rotation for low positions, crawls and direction changes.
Setup: Sit on a mat with enough clear space for both knees to move side to side.
Starting position: Sit tall with both knees bent; hands may support lightly behind the body.
Ordered execution: 1. Sit tall with bent knees and light hand support.
2. Move both knees slowly together toward the other side.
3. Stabilise the new 90/90 position and switch back.
Finish and reset: Pause in a balanced seated position and reset the legs for the next side.
Breathing cue: Exhale during the switch and inhale in the end position.
Tempo cue: Rotate slowly, stabilise briefly on each side and avoid momentum.
Coaching cues: Rotate from the hips; Do not force the knees
Quality criteria: Both sitting bones stay as controlled as possible and motion comes from the hips rather than forced knee pressure.
Common mistakes and corrections: The knees are forced into end range with momentum. → Slow down, use more hand support and shorten the range.
Safety notes: Shorten the range for knee or hip pain; never force the knees into the end position.
Prerequisites: Pain-free sitting with bent knees.
Fallback: Seated hip rotation through a smaller range.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/hip-90-90-v1.webp','bc8b9fa5fc7396a7c42bbcf3dd532d72f3abb4358c59c9523b93a5fb0f9a6b3a',2172,724,'hip-90-90','90/90 Hip Switch · 10+',10,'2d13acc58ac0dd228692128589b1a488c767c49bd9cb3cee566838b156840ce0','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 42b4bd9d-f381-41e0-8317-2eb580d4d833

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 10; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Hüfte / Hips

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: 90/90 Hüftwechsel · 10+
Summary: Mobilitätsübung zur Bewegungsvorbereitung.
Purpose: Bereitet Gelenke kontrolliert auf die Bewegungen der Einheit vor.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Sitze auf der Matte mit angewinkelten Beinen und stütze die Hände hinter dir auf.
2. Lass beide Knie sanft zur selben Seite sinken, beide Beine bleiben ungefähr rechtwinklig gebeugt.
3. Führe die Knie über die Mitte zur anderen Seite, ohne sie zum Boden zu drücken.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: 90/90 Hip Switch · 10+
Summary: Mobility drill for movement preparation.
Purpose: Prepares joints in a controlled way for the session movements.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Sit on the mat with knees bent and hands supporting you from behind.
2. Let both knees roll gently to one side with both knees bent roughly at right angles.
3. Roll through the centre to the other side without pressing the knees down.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/deceleration-drill-v1.webp','68ca9ae592238b7190ad5f299a6525f84529d9e86be3e8fb7b2135e260d72b37',2172,724,'deceleration-drill','Deceleration Drill',12,'eacc6bf203e6584666d38302f6d6e69c41e26d03c13e964043154a0a9a0d53dd','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a8b0cb46-e048-491d-b655-36476768ead3

Category and type: running; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Abbremsen und Stoppen
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Abbremsen und Stoppen: Bremse über mehrere Schritte, senke den Körperschwerpunkt leicht und halte Knie über den Füßen.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Bremse über mehrere Schritte, senke den Körperschwerpunkt leicht und halte Knie über den Füßen. RPE 2–5/10: Anlauf zunächst locker; steigere erst, wenn das Abbremsen sicher gelingt.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 2–5/10: Anlauf zunächst locker; steigere erst, wenn das Abbremsen sicher gelingt. Bremse über mehrere Schritte, senke den Körperschwerpunkt leicht und halte Knie über den Füßen.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Bremse über mehrere Schritte, senke den Körperschwerpunkt leicht und halte Knie über den Füßen. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Bremse über mehrere Schritte, senke den Körperschwerpunkt leicht und halte Knie über den Füßen. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: technique; Intensität: RPE 2–5/10: Anlauf zunächst locker; steigere erst, wenn das Abbremsen sicher gelingt.; Technikfokus: Bremse über mehrere Schritte, senke den Körperschwerpunkt leicht und halte Knie über den Füßen.

English exercise reference
Name: Deceleration Drill
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Deceleration Drill: Brake over several steps, lower your centre of mass slightly and keep knees aligned over feet.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Brake over several steps, lower your centre of mass slightly and keep knees aligned over feet. RPE 2–5/10: begin with an easy approach; increase only when braking is secure.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 2–5/10: begin with an easy approach; increase only when braking is secure. Brake over several steps, lower your centre of mass slightly and keep knees aligned over feet.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Brake over several steps, lower your centre of mass slightly and keep knees aligned over feet. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Brake over several steps, lower your centre of mass slightly and keep knees aligned over feet. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: technique; intensity: RPE 2–5/10: begin with an easy approach; increase only when braking is secure.; technique focus: Brake over several steps, lower your centre of mass slightly and keep knees aligned over feet.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/run-exercise-100m-v1.webp','95f006a74261fd99e318902cf77b21732bf5534b6600ace88cd7cb1726c863b6',2172,724,'run-exercise-100m','Exercise Every 100 m',12,'c119c8f27750e6bd64e3cfd8b030b5da739c05c492610cb0d4f974f11a40acac','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d653c22a-edb1-46dd-af21-e8b3e3e07914

Category and type: running; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Alle 100 m eine Übung
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Alle 100 m eine Übung: Lege Übung und Wiederholungszahl vor dem Start fest; halte die Laufstrecke frei und zähle die Gesamtdosis.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Lege Übung und Wiederholungszahl vor dem Start fest; halte die Laufstrecke frei und zähle die Gesamtdosis. RPE 3–6/10: 100 m locker laufen, dann die angekündigte Übung in ruhiger Qualität ausführen.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 3–6/10: 100 m locker laufen, dann die angekündigte Übung in ruhiger Qualität ausführen. Lege Übung und Wiederholungszahl vor dem Start fest; halte die Laufstrecke frei und zähle die Gesamtdosis.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Lege Übung und Wiederholungszahl vor dem Start fest; halte die Laufstrecke frei und zähle die Gesamtdosis. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Lege Übung und Wiederholungszahl vor dem Start fest; halte die Laufstrecke frei und zähle die Gesamtdosis. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: interval; Intensität: RPE 3–6/10: 100 m locker laufen, dann die angekündigte Übung in ruhiger Qualität ausführen.; Technikfokus: Lege Übung und Wiederholungszahl vor dem Start fest; halte die Laufstrecke frei und zähle die Gesamtdosis.

English exercise reference
Name: Exercise Every 100 m
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Exercise Every 100 m: Set the exercise and reps before starting; keep the route clear and count total volume.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Set the exercise and reps before starting; keep the route clear and count total volume. RPE 3–6/10: run 100 m easily, then perform the announced exercise with calm quality.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 3–6/10: run 100 m easily, then perform the announced exercise with calm quality. Set the exercise and reps before starting; keep the route clear and count total volume.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Set the exercise and reps before starting; keep the route clear and count total volume. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Set the exercise and reps before starting; keep the route clear and count total volume. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: interval; intensity: RPE 3–6/10: run 100 m easily, then perform the announced exercise with calm quality.; technique focus: Set the exercise and reps before starting; keep the route clear and count total volume.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/club-anchor-chain-drag-v1.webp','e82ab2664db9d50893b9a723ab92330d6e7a5f86b1d3982c2dd8e9059e45ba82',2148,732,'club-anchor-chain-drag','Ankerketten ziehen – OCRFRA',16,'77588926e470547bf38954d054f8d3aca3ce99ca0251a73f30e17b73a5a2e73b','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 96206f8b-b5a2-413c-9d25-463e55bffcf0

Category and type: ocr-skill; obstacle

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: carry-lane; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Oberschenkel vorn / Quadriceps, secondary: Oberer Rücken / Upper Back

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Schleifen / Drag, Hüftbeuge / Hinge

German exercise reference
Name: Ankerketten ziehen – OCRFRA
Summary: Ziehe eine freigegebene Ankerkette mit stabiler Körperposition und klarer Zugbahn.
Purpose: Schult Zugkraft und Lastbewegung.
Setup: Verbindung, Zugbahn und Rücklaufzone markieren.
Starting position: Stabil hinter der Zuglinie stehen.
Ordered execution: 1. Verbindung und Zugbahn prüfen.
2. Aus Beinen und Hüfte gleichmäßig ziehen.
3. Spannung lösen und Kette seitlich ablegen.
Finish and reset: Spannung lösen und Kette seitlich ablegen.
Breathing cue: Beim Anziehen ausatmen.
Tempo cue: Gleichmäßig, ohne Ruck.
Coaching cues: Aus der Hüfte ziehen; Nicht rucken
Quality criteria: Neutraler Rumpf, kurze Schritte und kontrolliertes Ende.
Common mistakes and corrections: Die Kette wird ruckartig aus rundem Rücken gezogen. → Last reduzieren, Hüfte nutzen und gleichmäßige Schritte wählen.
Safety notes: Keine Personen in Zug- oder Rücklaufzone; Last vorab bestätigen.
Prerequisites: Hinge-/Zugtechnik und Stoppsignal.
Fallback: Leichter Reifen-Drag.
Additional structured coaching: Obstacle configuration: Geprüfte Ankerkette, sichere Verbindung, ebene Zugbahn und gesperrte Rücklaufzone.; approach: Zugrichtung, Verbindung und Abstand zu anderen Stationen prüfen.; execution: Kette mit neutralem Rücken aus Beinen und Hüfte gleichmäßig ziehen; nicht ruckartig reißen.; exit: Spannung kontrolliert lösen, Kette ablegen und seitlich zurückgehen.

English exercise reference
Name: Anchor Chain Drag – OCRFRA
Summary: Drag an approved anchor chain with a stable body position and a clear pulling lane.
Purpose: Trains pulling strength and load movement.
Setup: Mark attachment, pulling lane and return zone.
Starting position: Stand stable behind the pulling line.
Ordered execution: 1. Check attachment and pulling lane.
2. Pull steadily from legs and hips.
3. Release tension and place the chain to the side.
Finish and reset: Release tension and place the chain to the side.
Breathing cue: Exhale as the pull starts.
Tempo cue: Steady, without jerking.
Coaching cues: Pull from the hips; Do not jerk
Quality criteria: Neutral trunk, short steps and controlled finish.
Common mistakes and corrections: The chain is jerked with a rounded back. → Reduce the load, use the hips and choose steady steps.
Safety notes: Keep people out of pull and return zones; confirm load first.
Prerequisites: Hinge/pulling technique and stop signal.
Fallback: Light tire drag.
Additional structured coaching: Obstacle configuration: Inspected anchor chain, secure connection, level pulling lane and closed return zone.; approach: Check pulling direction, attachment and distance from other stations.; execution: Drag steadily from legs and hips with a neutral trunk; do not jerk.; exit: Release tension under control, place the chain down and return to the side.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/arm-circles-v1.webp','4bbbc83c9cb2f3e6ad6fe72afbf4de8ce026509ff3fc7b2daea81acc8f2e155d',2172,724,'arm-circles','Arm Circles',6,'8007d71056fd53a8aca49e2c03b815ada008fbd150bd7ee6dad4c4c31cc05609','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 702f42db-048a-4fe0-89c2-d003b3fc3105

Category and type: warmup; drill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Oberer Rücken / Upper Back

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Armkreisen
Summary: Armkreisen bewegt das Schultergelenk kontrolliert durch einen schmerzfreien Bewegungsbogen.
Purpose: Bereitet Schultern und oberen Rücken auf Stütz-, Wurf- oder Zugbewegungen vor; die Größe wächst nur mit guter Kontrolle.
Setup: Stelle die Gruppe mit Armlänge Abstand auf; kein Material nötig.
Starting position: Stehe stabil, Knie locker, Rippen über dem Becken und Arme seitlich auf Schulterhöhe.
Ordered execution: 1. Stelle dich stabil hin und hebe die Arme nur bis zur Wohlfühlhöhe.
2. Kreise beide Arme klein nach vorn, ohne die Schultern hochzuziehen.
3. Wechsle die Richtung und senke die Arme locker ab.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Nacken locker; Kreis schmerzfrei
Quality criteria: Rumpf und Rippen bleiben ruhig; beide Arme bewegen sich gleichmäßig ohne Schwung.
Common mistakes and corrections: Der Rücken weicht ins Hohlkreuz aus. → Arme tiefer halten und Rippen über dem Becken stapeln.; Die Schultern wandern zu den Ohren. → Kreise kleiner machen und den Nacken lang lassen.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei stechendem Schmerz oder Taubheitsgefühl sofort stoppen und den Kreis kleiner machen.
Prerequisites: Arme locker hängen lassen und kleine Kreise nur im angenehmen Bereich machen.
Fallback: Durch Schulterblatt-Zusammenziehen und -Lösen mit Armen am Körper ersetzen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Arm Circles
Summary: Arm circles move the shoulder joint through a controlled, pain-free range.
Purpose: Prepare the shoulders and upper back for support, throwing or pulling; enlarge the circle only while control remains.
Setup: Space athletes an arm’s length apart; no equipment is needed.
Starting position: Stand steadily with soft knees, ribs stacked over pelvis and arms at shoulder height.
Ordered execution: 1. Stand steadily and lift the arms only to a comfortable height.
2. Make small forward circles without shrugging.
3. Reverse direction and lower the arms gently.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Relax the neck; Keep circles pain-free
Quality criteria: Keep the trunk and ribs still; both arms move evenly without momentum.
Common mistakes and corrections: The back arches to compensate. → Lower the arms and stack ribs over the pelvis.; Shoulders creep up toward the ears. → Reduce the circle and keep the neck long.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for sharp pain or numbness and reduce the circle size if movement feels uncomfortable.
Prerequisites: Let arms hang and make small circles only in a comfortable range.
Fallback: Replace with shoulder-blade squeezes and releases with arms by the sides.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/breathing-reset-v1.webp','ecace6a0dba9e4588b808815755cbdf8fc9d799f53a1dadc64421c72296d170a',2172,724,'breathing-reset','Breathing Reset',6,'3b764ced4361ac4412fd0448dad1bade5198ab728239faa3a606dec8886fdd21','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ad2606c1-df7f-45fc-9697-44f11f09166e

Category and type: cooldown; recovery

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Atem-Reset
Summary: Cooldown-, Mobility- oder Regenerationsübung.
Purpose: Senkt das Tempo und unterstützt ruhige Atmung und Beweglichkeit nach der Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Setze dich bequem im Schneidersitz auf die Matte und lege die Hände an die unteren Rippen.
2. Atme ruhig ein und spüre, wie sich die Rippen seitlich weiten.
3. Atme entspannt aus und lass die Schultern locker.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Breathing Reset
Summary: Cooldown, mobility or recovery drill.
Purpose: Reduces effort and supports calm breathing and mobility after training.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Sit comfortably cross-legged on the mat with hands on the lower ribs.
2. Breathe in gently and feel the ribs expand sideways.
3. Breathe out softly with relaxed shoulders.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/chair-sit-to-stand-v1.webp','cf38d5133a805605f881a8c75d25fd637ed4ae6f612f214eaec64671b6dea401',2172,724,'chair-sit-to-stand','Chair Sit-to-Stand',6,'43632c6f602204c0ea058fbb5b6f5546abd0c0abebc5cc4f757dbba56b9b4022','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d1d83740-3457-44ec-a355-f4e115d69b11

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: low; moderate.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Gesäß / Glutes, primary: Oberschenkel vorn / Quadriceps, secondary: Core / Core

Movement patterns: Aufstehen und Hinsetzen / Sit to Stand, Kniebeuge / Squat

German exercise reference
Name: Aufstehen vom Stuhl
Summary: Stehe von einer stabilen Sitzfläche auf und setze dich langsam wieder hin.
Purpose: Übt das kontrollierte Aufstehen und Hinsetzen als alltagsnahe Knie- und Hüftstreckung.
Setup: Stelle einen stabilen Stuhl ohne Rollen auf rutschfesten Boden; sichere genug Platz davor.
Starting position: Setze dich vorn auf die Sitzfläche, Füße hüftbreit unter oder leicht hinter die Knie.
Ordered execution: 1. Prüfe, dass der Stuhl nicht rutscht, und setze dich stabil hin.
2. Beuge den Oberkörper leicht vor und drücke dich über beide Füße nach oben.
3. Schiebe die Hüfte zurück und setze dich langsam wieder hin.
Finish and reset: Setze dich langsam zurück und richte die Füße für die nächste Wiederholung neu aus.
Breathing cue: Atme beim Aufstehen aus und beim Hinsetzen ein.
Tempo cue: Stehe gleichmäßig auf; senke dich deutlich langsamer ab.
Coaching cues: Druck über beide Füße; Leise hinsetzen
Quality criteria: Die Knie bleiben in Richtung der Fußspitzen und das Hinsetzen bleibt leise und kontrolliert.
Common mistakes and corrections: Die Knie fallen nach innen. → Richte die Knie über dem zweiten und dritten Zeh aus.; Belastung oder Tempo zu früh steigern. → Nur eine Schwierigkeit zugleich erhöhen und die saubere Technik bestätigen.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Der Stuhl darf nicht kippen oder rutschen; nutze bei Bedarf eine Wand oder Trainerhilfe.
Prerequisites: Sicher auf einem Stuhl sitzen und mit Unterstützung aufstehen können.
Fallback: Teilaufstehen von einer höheren Bank mit Handstütze.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Chair Sit-to-Stand
Summary: Stand up from a stable seat and sit back down slowly.
Purpose: Practises controlled standing up and sitting down as a functional knee and hip extension.
Setup: Place a stable chair without wheels on a non-slip floor with clear space in front.
Starting position: Sit near the front edge with feet hip-width and under or slightly behind the knees.
Ordered execution: 1. Check that the chair cannot slide, then sit with control.
2. Lean forward slightly and push through both feet to stand.
3. Send the hips back and sit down slowly.
Finish and reset: Sit back slowly and reset the feet before the next repetition.
Breathing cue: Exhale while standing and inhale while sitting down.
Tempo cue: Stand up evenly and lower yourself more slowly.
Coaching cues: Push through both feet; Sit down quietly
Quality criteria: Knees track toward the toes and each sit-down is quiet and controlled.
Common mistakes and corrections: The knees collapse inward. → Track the knees over the second and third toes.; Increasing load or pace too early. → Increase one difficulty only and confirm clean technique first.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: The chair must not tip or slide; use wall or coach support when needed.
Prerequisites: Able to sit safely and stand with support.
Fallback: Partial stand from a higher bench with hand support.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/walking-lunge-rotation-v1.webp','9bb4e66f653dd8f030020ed1842be52f57c04f1a339a40ee8bf93a2eb5a8a2c1',2172,724,'walking-lunge-rotation','Walking Lunge with Rotation',10,'006c328c45c739702574919535f11bbdc3bee2d0e5094ce0be97d705424fd08a','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1373ff43-17fc-489a-97fe-11e65e4a5fcb

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 10; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Hüfte / Hips

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Ausfallschritt mit Rotation
Summary: Mobilitätsübung zur Bewegungsvorbereitung.
Purpose: Bereitet Gelenke kontrolliert auf die Bewegungen der Einheit vor.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stehe aufrecht und verschränke die Arme vor der Brust.
2. Mache einen Ausfallschritt vorwärts und drehe den Brustkorb leicht zum vorderen Bein.
3. Drehe zurück, richte dich auf und gehe mit der anderen Seite weiter.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Walking Lunge with Rotation
Summary: Mobility drill for movement preparation.
Purpose: Prepares joints in a controlled way for the session movements.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand tall with arms crossed at chest height.
2. Lunge forward and turn the chest slightly towards the front leg.
3. Turn back, rise and continue with the other leg.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/b-skip-v1.webp','c862134f3976551e640073c0190438c00ad97298274816788fc65558925ba646',2172,724,'b-skip','B-Skip',12,'6b2a6933915766d3974ae29e6ade670928698d8d748e9dda4046b16e6bd525d3','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 04cea460-5538-4f8b-9793-2eb3675d4ffd

Category and type: running; endurance

Difficulty and safety context: beginner; risk low; minimum age 12; supervision normal.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: B-Skip
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: B-Skip: Führe den Unterschenkel nur sanft nach vorn und setze aktiv unter dem Körperschwerpunkt auf.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Führe den Unterschenkel nur sanft nach vorn und setze aktiv unter dem Körperschwerpunkt auf. RPE 2–4/10: kurze Technikdurchgänge; reduziere die Bewegung auf A-Skip, wenn die Kontrolle fehlt.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 2–4/10: kurze Technikdurchgänge; reduziere die Bewegung auf A-Skip, wenn die Kontrolle fehlt. Führe den Unterschenkel nur sanft nach vorn und setze aktiv unter dem Körperschwerpunkt auf.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Führe den Unterschenkel nur sanft nach vorn und setze aktiv unter dem Körperschwerpunkt auf. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Führe den Unterschenkel nur sanft nach vorn und setze aktiv unter dem Körperschwerpunkt auf. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: technique; Intensität: RPE 2–4/10: kurze Technikdurchgänge; reduziere die Bewegung auf A-Skip, wenn die Kontrolle fehlt.; Technikfokus: Führe den Unterschenkel nur sanft nach vorn und setze aktiv unter dem Körperschwerpunkt auf.

English exercise reference
Name: B-Skip
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: B-Skip: Extend the lower leg gently and actively place the foot under your centre of mass.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Extend the lower leg gently and actively place the foot under your centre of mass. RPE 2–4/10: short technique bouts; reduce to A-skip if control is lost.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 2–4/10: short technique bouts; reduce to A-skip if control is lost. Extend the lower leg gently and actively place the foot under your centre of mass.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Extend the lower leg gently and actively place the foot under your centre of mass. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Extend the lower leg gently and actively place the foot under your centre of mass. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: technique; intensity: RPE 2–4/10: short technique bouts; reduce to A-skip if control is lost.; technique focus: Extend the lower leg gently and actively place the foot under your centre of mass.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/thoracic-rotation-v1.webp','61098f2cfe12f1b9701f43dd8aaf68e15f7721f37445abfcd8cf562f02b05702',2172,724,'thoracic-rotation','Thoracic Rotation',8,'a8d50ea9d00c22770afdf79546df63e63cac2e7b98a1bdd3f51455be19c7d56c','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 232d263c-58bc-48b6-8d47-0dd7d58ac1f7

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Hüfte / Hips

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: BWS-Rotation
Summary: Mobilitätsübung zur Bewegungsvorbereitung.
Purpose: Bereitet Gelenke kontrolliert auf die Bewegungen der Einheit vor.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Gehe auf der Matte in den Vierfüßlerstand und lege eine Hand an die Schläfe.
2. Drehe den Brustkorb zur Seite und führe den Ellbogen nach oben, das Becken bleibt ruhig.
3. Führe den Ellbogen unter die Brust zurück und wechsle die Seite.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Thoracic Rotation
Summary: Mobility drill for movement preparation.
Purpose: Prepares joints in a controlled way for the session movements.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Start on hands and knees on the mat with one hand at the temple.
2. Rotate the chest sideways to lift the elbow with the hips still.
3. Guide the elbow back under the chest and switch sides.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/club-balance-beam-v1.webp','9b8901375986d7ce8db7622fdfc8abc7a00aaf24382af416507453130b9dc602',2146,733,'club-balance-beam','Balancebalken – OCRFRA',10,'64aab110340d426034a0df5cabbf747fee2c81dfc5e3cc46f0a91494fbd7fd1c','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b95b3eff-fb50-4a44-a27d-312ccef9daa6

Category and type: ocr-skill; obstacle

Difficulty and safety context: intermediate; risk medium; minimum age 10; supervision increased.

Impact and coordination: low; complex.

Space and environment: balance-area; indoor suitable true; outdoor suitable true.

Equipment: Balancierbalken / Balance Beam (quantity 1)

Primary and secondary body regions: primary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Gehen / Walk

German exercise reference
Name: Balancebalken – OCRFRA
Summary: Gehe kontrolliert über den freigegebenen Balancebalken und verlasse ihn seitlich.
Purpose: Schult Balance und Präzision.
Setup: Rutschfester Boden, Seitenzone und Endmarker vorbereiten.
Starting position: Vor dem Aufsteigen die Bahn prüfen.
Ordered execution: 1. Bahn und Endmarker prüfen.
2. Schritt für Schritt mit Blick voraus gehen.
3. Seitlich absteigen und stabilisieren.
Finish and reset: Seitlich absteigen und stabil stehen.
Breathing cue: Ruhig weiteratmen.
Tempo cue: Gleichmäßig, ohne zu eilen.
Coaching cues: Blick voraus; Ruhige Schritte
Quality criteria: Blick voraus, ruhige Schritte und kontrollierter Abstieg.
Common mistakes and corrections: Das Tempo steigt und der Blick geht nach unten. → Tempo reduzieren, Blick voraus und breitere Regression wählen.
Safety notes: Nur freigegebene Höhe; nicht springen oder schubsen.
Prerequisites: Sicheres Auf-/Absteigen.
Fallback: Bodenlinie.
Additional structured coaching: Obstacle configuration: Freigegebener Balancebalken, rutschfester Boden, freie Seitenzone und Endmarker.; approach: Vor dem Aufsteigen Blick auf die gesamte Bahn und Warteposition prüfen.; execution: Schritt für Schritt gehen, Blick voraus und Arme zur Balance nutzen.; exit: Am Endmarker vollständig absteigen, stabilisieren und seitlich aussteigen.

English exercise reference
Name: Balance Beam – OCRFRA
Summary: Walk the approved balance beam under control and exit to the side.
Purpose: Trains balance and precision.
Setup: Prepare non-slip floor, side zone and end marker.
Starting position: Check the lane before stepping up.
Ordered execution: 1. Check the lane and end marker.
2. Walk one step at a time with eyes forward.
3. Dismount to the side and stabilise.
Finish and reset: Dismount to the side and stand stable.
Breathing cue: Keep breathing calmly.
Tempo cue: Move steadily without rushing.
Coaching cues: Eyes forward; Quiet steps
Quality criteria: Eyes forward, quiet steps and controlled dismount.
Common mistakes and corrections: Speed increases and the gaze drops down. → Slow down, look ahead and choose a wider regression.
Safety notes: Use only approved height; no jumping or pushing.
Prerequisites: Safe mounting and dismounting.
Fallback: Floor line.
Additional structured coaching: Obstacle configuration: Approved balance beam, non-slip floor, clear side zone and end marker.; approach: Check the full lane and waiting position before stepping up.; execution: Walk one step at a time, look ahead and use the arms for balance.; exit: Dismount fully at the end marker, stabilise and exit to the side.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/balance-beam-carry-v1.webp','4370eaf18b295b368bda17ac1952ecddf40f406ce72bb1ac205f1721448d6263',2149,732,'balance-beam-carry','Balance Beam Carry',14,'7c3e4f19351a515413afab8b3b8cd7466cee3aae1b8894a443e05621162bade0','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d09353ef-b03e-4fea-b69b-745cd5a8f96e

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: moderate; complex.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Balancierbalken / Balance Beam (quantity 1), Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Agilität / Richtungswechsel / Agility

German exercise reference
Name: Balancierbalken mit Carry
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Prüfe den bodennahen Balken und halte eine leichte Kettlebell am Griff dicht vor der Brust.
2. Gehe langsam mit beiden Händen am Griff über den Balken, Blick voraus.
3. Steige am Ende kontrolliert auf die freie Fläche und stelle das Gewicht ab.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Balance Beam Carry
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Check the ground-level beam and hold one light kettlebell close to the chest by its handle.
2. Walk slowly across the beam looking ahead with both hands on the handle.
3. Step onto clear ground at the end and set the weight down.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/ball-target-throw-v1.webp','b461d243978b3bd616f9f7b91d748b90badfac493070b515b9c2f6c27592a49f',2146,733,'ball-target-throw','Ball Target Throw',8,'78752ace502b01ec0960627f2add7e76e997746d1358747a01373b29f21b80f3','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 62c8f930-16b2-49a8-bfa2-ffa562223255

Category and type: throw; skill

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Medizinball / Medicine Ball (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Latissimus / Lats

Movement patterns: Werfen / Throw

German exercise reference
Name: Ball-Zielwurf
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Prüfe Gerät und freie Sicherheitszone; richte eine klare Warte- und Bewegungsrichtung ein.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Halte den leichten Medizinball vor der Brust und prüfe das freie Zielfeld.
2. Stoße den Ball auf das Signal mit beiden Händen zum markierten Bodenziel.
3. Bleibe hinter der Linie und hole den Ball erst nach Freigabe zurück.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Ball Target Throw
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Check equipment and the clear safety zone; set a waiting area and one-way movement.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Hold the light medicine ball at the chest and check the clear target area.
2. On the signal push the ball with both hands towards the marked ground target.
3. Stay behind the line and retrieve the ball only after the all-clear.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/battle-rope-waves-v1.webp','1477ee11c194111801745280af224072be30164debd4e58cc061970c830645de',2172,724,'battle-rope-waves','Battle Rope Waves',12,'ba9dc3cfb82202f9130f6001073ebbd86da5e20b999cd8427ae78ca54249ace9','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 040801da-e21c-468c-bba1-0fa72373c0c5

Category and type: ocr-skill; endurance

Difficulty and safety context: beginner; risk medium; minimum age 12; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Seil / Rope (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Rumpf stabilisieren / Brace, Ziehen / Pull

German exercise reference
Name: Battle-Rope-Wellen
Summary: Erzeuge abwechselnde Seilwellen aus einer stabilen Ganzkörperposition mit kontrolliertem Rhythmus.
Purpose: Entwickelt rhythmische Ganzkörper-Kraftausdauer und Griffausdauer ohne maximale Geschwindigkeit.
Setup: Verankere das Seil sicher, markiere Abstand und Rücklauf und halte den Boden trocken und frei.
Starting position: Stabile Schrittstellung, Knie weich, Rumpf aufrecht und je ein Seilende in der Hand.
Ordered execution: 1. Stabile Schrittstellung und sicheren Seilabstand prüfen.
2. Abwechselnde Wellen mit ruhigem Rumpf erzeugen.
3. Wellen kontrolliert stoppen und Seil erst danach ablegen.
Finish and reset: Seilenden kontrolliert ablegen, Abstand halten und erst nach dem vollständigen Stoppen wechseln.
Breathing cue: Ruhig weiteratmen und den Rhythmus nicht über Pressatmung erzwingen.
Tempo cue: Wellen aus Schulter und Armen erzeugen, während Beine und Rumpf stabil bleiben.
Coaching cues: Stabil vor schnell; Seil nicht werfen
Quality criteria: Die Wellen bleiben kontrolliert, der Stand bleibt stabil und das Seil wird nicht geworfen.
Common mistakes and corrections: Die Wellen werden aus dem unteren Rücken gerissen. → Schrittstellung stabilisieren, Wellen kleiner machen und die Pause verlängern.
Safety notes: Keine Personen im Wellen- oder Rücklaufbereich; bei Schulter-, Rücken- oder Griffproblemen Belastung reduzieren.
Prerequisites: Schmerzfreier Stand, sichere Griffposition und klare Stoppsignale.
Fallback: Band Pull-Apart oder kontrollierte Armwellen ohne Seil.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Battle Rope Waves
Summary: Create alternating rope waves from a stable whole-body position with a controlled rhythm.
Purpose: Develops rhythmic whole-body strength endurance and grip endurance without maximal speed.
Setup: Anchor the rope securely, mark spacing and return lanes, and keep the floor dry and clear.
Starting position: Use a stable stance, soft knees, upright trunk and one rope end in each hand.
Ordered execution: 1. Check the stable stance and safe rope spacing.
2. Create alternating waves with a quiet trunk.
3. Stop the waves under control before lowering the rope.
Finish and reset: Lower the rope ends under control, keep spacing and change only after the rope has stopped.
Breathing cue: Keep breathing steadily and do not force the rhythm with a held breath.
Tempo cue: Create waves from shoulders and arms while the legs and trunk stay stable.
Coaching cues: Stable before fast; Never throw the rope
Quality criteria: Waves stay controlled, the stance is stable and the rope is never thrown.
Common mistakes and corrections: The waves are driven by the lower back. → Stabilise the stance, reduce the wave size and extend the rest.
Safety notes: Keep people out of the wave and return zones; reduce load for shoulder, back or grip issues.
Prerequisites: Pain-free stance, secure grip and clear stop signals.
Fallback: Band Pull-Apart or controlled arm waves without a rope.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/bear-plank-v1.webp','5b88fa1c53014f3a559d9c5504cd2d343848a199d8678291859e3ee9021bf882',2172,724,'bear-plank','Bear Plank',10,'9d6fc32af58a54c9bcc4117105084fb1cbe95dbcd9c8d82b332c5d0b50ee7809','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 01a42b21-e046-4967-9374-cf0b8921b9d5

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Core / Core, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Bear Plank
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Beginne im Vierfüßlerstand mit aufgestellten Zehen, Hände unter den Schultern.
2. Hebe die Knie knapp vom Boden ab und halte den Rücken ruhig.
3. Setze beide Knie sanft wieder ab.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bear Plank
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Start on all fours with toes tucked and hands under shoulders.
2. Hover the knees just off the ground with a steady back.
3. Rest both knees gently on the ground again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/bear-plank-shoulder-tap-v1.webp','317e0d5a6b71fda62dbd92c5d78d1de2d3eb32bcfccd49eae3c71e969ddb1bc8',2172,724,'bear-plank-shoulder-tap','Bear Plank Shoulder Tap',10,'fca672f9dd5faf73dac47a05eeb76905c5548bd1e9c516d8b627825730ac9984','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 619c242d-129d-4a45-9186-74f8e3b46ae9

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision normal.

Impact and coordination: low; complex.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Core / Core, primary: Schultern / Shoulders, secondary: Oberarme / Upper Arms

Movement patterns: Rumpf stabilisieren / Brace, Crawlen / Crawl

German exercise reference
Name: Bear Plank Shoulder Tap
Summary: Halte die Knie knapp über dem Boden und tippe abwechselnd die gegenüberliegende Schulter an, ohne das Becken zu verdrehen.
Purpose: Verbindet Rumpfspannung, Schulterstabilität und diagonale Lastübertragung in einer bodennahen Position.
Setup: Nutze eine rutschfeste Matte mit freiem Bereich um Hände und Füße.
Starting position: Vierfüßlerstand, Hände unter den Schultern, Knie unter der Hüfte; Knie knapp über dem Boden anheben.
Ordered execution: 1. Richte Hände unter Schultern und Knie unter der Hüfte aus.
2. Hebe die Knie knapp an und verlagere das Gewicht minimal.
3. Tippe die gegenüberliegende Schulter an und wechsle ohne Beckenrotation.
Finish and reset: Knie kontrolliert absetzen, Hände lösen und vor der nächsten Runde neu ausrichten.
Breathing cue: Bei jedem Tap ruhig ausatmen und zwischen den Wechseln einatmen.
Tempo cue: Kleine Gewichtsverlagerung, kurzer Tap, Hand sofort kontrolliert zurücksetzen.
Coaching cues: Knie knapp über Boden; Becken bleibt ruhig
Quality criteria: Becken bleibt nahezu parallel zum Boden und die Stützhand bleibt aktiv unter der Schulter.
Common mistakes and corrections: Das Becken dreht bei jedem Tap deutlich mit. → Füße breiter stellen oder Knie absetzen und kleinere Gewichtswechsel üben.
Safety notes: Stoppe bei Handgelenk- oder Schulterschmerz; Kniehöhe niedrig halten und Beckenrotation vermeiden.
Prerequisites: Schmerzfreier Vierfüßlerstand und stabiler Handstütz.
Fallback: Vierfüßler mit abwechselndem Handheben.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Bear Plank Shoulder Tap
Summary: Hover the knees just above the floor and alternate shoulder taps without rotating the pelvis.
Purpose: Combines trunk control, shoulder stability and diagonal load transfer in a low ground position.
Setup: Use a non-slip mat with clear space around hands and feet.
Starting position: Start on all fours with hands under shoulders and knees under hips; hover the knees just above the floor.
Ordered execution: 1. Set hands under shoulders and knees under hips.
2. Hover the knees and shift weight only slightly.
3. Tap the opposite shoulder and alternate without pelvic rotation.
Finish and reset: Lower the knees with control, release the hands and reset before the next round.
Breathing cue: Exhale on each tap and inhale between alternations.
Tempo cue: Shift weight slightly, make a brief tap and return the hand with control.
Coaching cues: Hover the knees low; Keep the pelvis quiet
Quality criteria: Pelvis stays nearly parallel to the floor and the support hand remains active under the shoulder.
Common mistakes and corrections: The pelvis rotates noticeably on every tap. → Widen the feet or lower the knees and practise smaller weight shifts.
Safety notes: Stop for wrist or shoulder pain; keep the knees low and avoid pelvic rotation.
Prerequisites: Pain-free quadruped position and stable hand support.
Fallback: Quadruped alternating hand lifts.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/hamstring-stretch-v1.webp','7aa7cf1241cda8dbbbb18a45b2eafa9d7a0fb5953ca7bff34eedf6f8db2f90d1',2172,724,'hamstring-stretch','Hamstring Stretch',8,'00ce88abcd75dc40f85788be6c08e8209550e8016fb1935bbf2e80d019cd2605','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 13f7fd03-a66e-45cc-9687-65775158d04b

Category and type: cooldown; recovery

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: body weight / body weight (quantity 1), Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body, primary: Gesäß / Glutes, primary: Oberschenkel hinten / Hamstrings, primary: Oberschenkel vorn / Quadriceps

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Beinbeuger Dehnung
Summary: Cooldown, Mobilitäts- oder Erholungsübung.
Purpose: Cooldown, Mobilitäts- oder Erholungsübung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Lege dich mit aufgestellten Füßen auf die Matte.
2. Fasse einen Oberschenkel von hinten und hebe das Bein mit lockerem Knie.
3. Strecke das Knie sanft bis zu einem leichten Zug an der Oberschenkelrückseite und beuge es dann wieder.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Kontrollierte, schmerzfreie Bewegung mit stabiler Technik.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hamstring Stretch
Summary: Cooldown, mobility or recovery drill.
Purpose: Reduces effort and supports calm breathing and mobility after training.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Lie on the mat with both feet planted.
2. Support one thigh from behind and raise that leg with a soft knee.
3. Gently straighten the knee to feel a mild stretch in the back of the thigh, then bend it again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/hill-repeats-v1.webp','9f14c719f37296ca78ace36ce9d7e0b6ec5f92c6aeb910fed204c99d100b6844',2172,724,'hill-repeats','Hill Repeats',14,'e88a17938420586fb9fee37a51576d855b17ee6a91e7e19e193c20fcbcabd682','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3cf0da2f-4352-4f66-a63c-9e3bc9ad7b6a

Category and type: running; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Bergintervalle
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Bergintervalle: Wähle einen mäßigen, griffigen Hang; verkürze bergauf den Schritt und vermeide aggressives Abstoßen.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Wähle einen mäßigen, griffigen Hang; verkürze bergauf den Schritt und vermeide aggressives Abstoßen. RPE 5–7/10 bergauf; gehe locker bergab zurück und starte erst erholt.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 5–7/10 bergauf; gehe locker bergab zurück und starte erst erholt. Wähle einen mäßigen, griffigen Hang; verkürze bergauf den Schritt und vermeide aggressives Abstoßen.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Wähle einen mäßigen, griffigen Hang; verkürze bergauf den Schritt und vermeide aggressives Abstoßen. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Wähle einen mäßigen, griffigen Hang; verkürze bergauf den Schritt und vermeide aggressives Abstoßen. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: interval; Intensität: RPE 5–7/10 bergauf; gehe locker bergab zurück und starte erst erholt.; Technikfokus: Wähle einen mäßigen, griffigen Hang; verkürze bergauf den Schritt und vermeide aggressives Abstoßen.

English exercise reference
Name: Hill Repeats
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Hill Repeats: Choose a moderate grippy slope; shorten the uphill stride and avoid aggressive push-off.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Choose a moderate grippy slope; shorten the uphill stride and avoid aggressive push-off. RPE 5–7/10 uphill; walk down easily and restart recovered.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 5–7/10 uphill; walk down easily and restart recovered. Choose a moderate grippy slope; shorten the uphill stride and avoid aggressive push-off.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Choose a moderate grippy slope; shorten the uphill stride and avoid aggressive push-off. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Choose a moderate grippy slope; shorten the uphill stride and avoid aggressive push-off. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: interval; intensity: RPE 5–7/10 uphill; walk down easily and restart recovered.; technique focus: Choose a moderate grippy slope; shorten the uphill stride and avoid aggressive push-off.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/acceleration-run-v1.webp','d6feab51e6c4bb4d54e2ac8b4f0d1471b0d33afb8fe49f21e47d303973730292',2172,724,'acceleration-run','Acceleration Run',12,'1d583fdfa8c8dfa95b9f5dbfd0310f987609eb4691f52b104bc8c9f4401ef938','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: afb8c0dd-cebf-475c-954f-5cec6a2c18fe

Category and type: running; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Beschleunigungslauf
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Beschleunigungslauf: Drücke den Boden zunehmend kräftig nach hinten; halte Kopf und Rumpf ruhig.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Drücke den Boden zunehmend kräftig nach hinten; halte Kopf und Rumpf ruhig. RPE 4–7/10: beginne leicht und steigere in mehreren Schritten, ohne abrupten Start.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 4–7/10: beginne leicht und steigere in mehreren Schritten, ohne abrupten Start. Drücke den Boden zunehmend kräftig nach hinten; halte Kopf und Rumpf ruhig.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Drücke den Boden zunehmend kräftig nach hinten; halte Kopf und Rumpf ruhig. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Drücke den Boden zunehmend kräftig nach hinten; halte Kopf und Rumpf ruhig. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: technique; Intensität: RPE 4–7/10: beginne leicht und steigere in mehreren Schritten, ohne abrupten Start.; Technikfokus: Drücke den Boden zunehmend kräftig nach hinten; halte Kopf und Rumpf ruhig.

English exercise reference
Name: Acceleration Run
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Acceleration Run: Push the ground progressively backward; keep head and torso quiet.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Push the ground progressively backward; keep head and torso quiet. RPE 4–7/10: start easy and build over several steps, with no sudden launch.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 4–7/10: start easy and build over several steps, with no sudden launch. Push the ground progressively backward; keep head and torso quiet.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Push the ground progressively backward; keep head and torso quiet. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Push the ground progressively backward; keep head and torso quiet. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: technique; intensity: RPE 4–7/10: start easy and build over several steps, with no sudden launch.; technique focus: Push the ground progressively backward; keep head and torso quiet.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/bucket-carry-v1.webp','e216fe460cc7c9a04edbb3f830449d87f9b0566139b452c217f9808e6e80a681',2172,724,'bucket-carry','Bucket Carry',14,'4cc52e474a9f49358982a5f71eff9e0bd6c06015258836310e858f7f71064429','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b0e5aea1-bd57-4a1e-8301-e4225a79ad50

Category and type: carry-lift; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: low; simple.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Bucket / Eimer / Bucket (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Tragen / Carry

German exercise reference
Name: Bucket Carry
Summary: Carry-/Lift-Übung für funktionelle Kraft und OCR-Belastbarkeit.
Purpose: Bucket Carry: Fülle Eimer nur so, dass Griff und Inhalt sicher bleiben; vermeide schwappendes Übergewicht.
Setup: Prüfe Henkel und Boden, markiere eine kurze ebene Route und halte sie trocken. Stelle dich dicht an die Last, spanne den Rumpf an und hebe aus Hüfte und Knien.
Starting position: Stelle dich dicht an die Last, spanne den Rumpf an und hebe aus Hüfte und Knien.
Ordered execution: 1. Prüfe Henkel und Boden, markiere eine kurze ebene Route und halte sie trocken. Stelle dich dicht an die Last, spanne den Rumpf an und hebe aus Hüfte und Knien.
2. Hebe den Eimer mit neutralem Rücken am Henkel an; halte ihn nahe am Bein. Gehe langsam genug, damit der Inhalt kontrolliert bleibt; wende weit und ohne Ruck.
3. Stelle den Eimer aufrecht ab und lasse den Henkel erst nach sicherem Stand los.
Finish and reset: Stelle den Eimer aufrecht ab und lasse den Henkel erst nach sicherem Stand los.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Fülle Eimer nur so, dass Griff und Inhalt sicher bleiben; vermeide schwappendes Übergewicht. RPE 3–6/10.
Coaching cues: Last nah am Körper; Kurze ruhige Schritte; Kontrolliert absetzen
Quality criteria: Hebe den Eimer mit neutralem Rücken am Henkel an; halte ihn nahe am Bein. Gehe langsam genug, damit der Inhalt kontrolliert bleibt; wende weit und ohne Ruck.
Common mistakes and corrections: Last wird mit rundem Rücken aufgenommen, geschwungen oder unkontrolliert abgesetzt. → Last näher heranholen, Hüfte und Knie beugen, leichter wählen und Aufnahme sowie Absetzen erneut vormachen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Untergrund und Griff vor dem Start prüfen; Last kontrolliert aufnehmen und absetzen. Bei Schmerzen, Stolpern oder unsicherem Griff stoppen.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Leerer oder leichter Eimer auf kürzerer Strecke.
Additional structured coaching: Load: Fülle Eimer nur so, dass Griff und Inhalt sicher bleiben; vermeide schwappendes Übergewicht.; route: Prüfe Henkel und Boden, markiere eine kurze ebene Route und halte sie trocken.; lifting setup: Stelle dich dicht an die Last, spanne den Rumpf an und hebe aus Hüfte und Knien.; movement: Hebe den Eimer mit neutralem Rücken am Henkel an; halte ihn nahe am Bein.; turn: Gehe langsam genug, damit der Inhalt kontrolliert bleibt; wende weit und ohne Ruck.; reset: Stelle den Eimer aufrecht ab und lasse den Henkel erst nach sicherem Stand los.

English exercise reference
Name: Bucket Carry
Summary: Carry or lift drill for functional strength and OCR readiness.
Purpose: Bucket Carry: Fill buckets only so handles and contents stay secure; avoid unstable sloshing loads.
Setup: Check handles and floor, mark a short level route and keep it dry. Stand close to the load, brace your trunk and lift through hips and knees.
Starting position: Stand close to the load, brace your trunk and lift through hips and knees.
Ordered execution: 1. Check handles and floor, mark a short level route and keep it dry. Stand close to the load, brace your trunk and lift through hips and knees.
2. Lift bucket by handle with neutral back; keep it close to the leg. Walk slowly enough to control contents; turn wide without jerking.
3. Set the bucket upright and release handle only once stable.
Finish and reset: Set the bucket upright and release handle only once stable.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Fill buckets only so handles and contents stay secure; avoid unstable sloshing loads. RPE 3–6/10.
Coaching cues: Keep load close; Short steady steps; Set down with control
Quality criteria: Lift bucket by handle with neutral back; keep it close to the leg. Walk slowly enough to control contents; turn wide without jerking.
Common mistakes and corrections: Load is lifted with a rounded back, swung or set down without control. → Bring the load closer, bend hips and knees, reduce the load and demonstrate the lift and set-down again.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Check surface and grip before starting; lift and set down under control. Stop for pain, stumbling or insecure grip.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: Use an empty or lighter bucket over a shorter route.
Additional structured coaching: Load: Fill buckets only so handles and contents stay secure; avoid unstable sloshing loads.; route: Check handles and floor, mark a short level route and keep it dry.; lifting setup: Stand close to the load, brace your trunk and lift through hips and knees.; movement: Lift bucket by handle with neutral back; keep it close to the leg.; turn: Walk slowly enough to control contents; turn wide without jerking.; reset: Set the bucket upright and release handle only once stable.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/cargo-net-climb-v1.webp','b5a46a52edcd3dc8b78f59f57e69d7754f8d93f00cf50bfbe7837bf13170bd43',2172,724,'cargo-net-climb','Cargo Net Climb',12,'ba7b89782c76f4b044b096b9ddff2ba4bf433e60c2db758cb7c42f8bad52cd38','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 74e73d89-8ea1-42de-80bc-5ce10c5c995c

Category and type: ocr-skill; obstacle

Difficulty and safety context: advanced; risk high; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Cargo-Netz / Cargo Net (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Klettern / Climb, Hängen / Hang

German exercise reference
Name: Cargo-Netz klettern
Summary: OCR-spezifische Technik- oder Hindernisübung.
Purpose: Übt eine Hindernisbewegung mit klarer Progression und sicherem Ausstieg.
Setup: Niedrig eingestelltes, verankertes und geprüftes Netz; Matten oder geeigneter Fallschutz und abgesperrte Fallzone.
Starting position: Warte seitlich hinter der Markierung; prüfe Verankerung, Netzspannung und freie Fallzone.
Ordered execution: 1. Warte seitlich hinter der Markierung; prüfe Verankerung, Netzspannung und freie Fallzone.
2. Klettere aufrecht mit Händen und Füßen abwechselnd; halte stets drei Kontaktpunkte und nutze nur die freigegebene Höhe.
3. Steige dieselbe Route rückwärts kontrolliert ab; springe niemals herunter.
Finish and reset: Steige dieselbe Route rückwärts kontrolliert ab; springe niemals herunter.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Klettere aufrecht mit Händen und Füßen abwechselnd; halte stets drei Kontaktpunkte und nutze nur die freigegebene Höhe. Steige dieselbe Route rückwärts kontrolliert ab; springe niemals herunter.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Direkte Stationsaufsicht ist erforderlich. Anker, Griffpunkte und Fallschutz vor jedem Durchgang prüfen; nur eine Person auf der Station. Absteigen statt abspringen und bei Griffverlust, Schmerzen oder beschädigtem Gerät sofort stoppen.
Prerequisites: Kann drei sichere Kontaktpunkte halten und den Abstieg kontrolliert ausführen.
Fallback: Bodennahes Netzqueren oder Kletterbewegung an einer niedrigen Sprossenwand.
Additional structured coaching: Obstacle configuration: Niedrig eingestelltes, verankertes und geprüftes Netz; Matten oder geeigneter Fallschutz und abgesperrte Fallzone.; approach: Warte seitlich hinter der Markierung; prüfe Verankerung, Netzspannung und freie Fallzone.; execution: Klettere aufrecht mit Händen und Füßen abwechselnd; halte stets drei Kontaktpunkte und nutze nur die freigegebene Höhe.; exit: Steige dieselbe Route rückwärts kontrolliert ab; springe niemals herunter.

English exercise reference
Name: Cargo Net Climb
Summary: OCR-specific obstacle or technique drill.
Purpose: Practises an obstacle movement with a clear progression and safe exit.
Setup: Use a low, anchored and inspected net; add mats or suitable fall protection and close the fall zone.
Starting position: Wait to the side behind the marker; check anchors, net tension and clear fall zone.
Ordered execution: 1. Wait to the side behind the marker; check anchors, net tension and clear fall zone.
2. Climb upright by alternating hands and feet; keep three points of contact and stay within the approved height.
3. Descend the same route under control; never jump down.
Finish and reset: Descend the same route under control; never jump down.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Climb upright by alternating hands and feet; keep three points of contact and stay within the approved height. Descend the same route under control; never jump down.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Direct station supervision is required. Check anchors, holds and fall protection before each turn; allow one person on the station. Dismount instead of jumping and stop for grip failure, pain or damaged equipment.
Prerequisites: Can maintain three secure points of contact and descend under control.
Fallback: Use a ground-level net traverse or climb on a low ladder wall.
Additional structured coaching: Obstacle configuration: Use a low, anchored and inspected net; add mats or suitable fall protection and close the fall zone.; approach: Wait to the side behind the marker; check anchors, net tension and clear fall zone.; execution: Climb upright by alternating hands and feet; keep three points of contact and stay within the approved height.; exit: Descend the same route under control; never jump down.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/cargo-net-traverse-v1.webp','2ab515f94749a1d93685b06643b627b5930ffae5a182fcff7b1e77e2913487c1',2172,724,'cargo-net-traverse','Cargo Net Traverse',14,'f75bdc03d2cd03ab81837796fc36e4411a91d7ad22f130a506974708844f6676','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 16a5de0f-57b3-40b7-91e2-990c7b9706c5

Category and type: ocr-skill; obstacle

Difficulty and safety context: advanced; risk high; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Cargo-Netz / Cargo Net (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Klettern / Climb, Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Cargo-Netz queren
Summary: OCR-spezifische Technik- oder Hindernisübung.
Purpose: Übt eine Hindernisbewegung mit klarer Progression und sicherem Ausstieg.
Setup: Seitlich niedriges, straff verankertes Netz mit Fallschutz; Ein- und Ausstieg markieren, Fallzone sperren.
Starting position: Warte bis die vorherige Person vollständig ausgestiegen ist; prüfe Netz und Landebereich.
Ordered execution: 1. Warte bis die vorherige Person vollständig ausgestiegen ist; prüfe Netz und Landebereich.
2. Bewege dich seitlich mit Händen und Füßen über benachbarte Maschen; löse immer nur einen Kontaktpunkt.
3. Erreiche den markierten Ausgang und steige dort kontrolliert ab.
Finish and reset: Erreiche den markierten Ausgang und steige dort kontrolliert ab.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewege dich seitlich mit Händen und Füßen über benachbarte Maschen; löse immer nur einen Kontaktpunkt. Erreiche den markierten Ausgang und steige dort kontrolliert ab.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Direkte Stationsaufsicht ist erforderlich. Anker, Griffpunkte und Fallschutz vor jedem Durchgang prüfen; nur eine Person auf der Station. Absteigen statt abspringen und bei Griffverlust, Schmerzen oder beschädigtem Gerät sofort stoppen.
Prerequisites: Kann stabil am Netz stehen und jederzeit zur sicheren Seite zurückkehren.
Fallback: Seitliches Gehen an einer niedrigen, stabilen Stange oder Bodenlinie.
Additional structured coaching: Obstacle configuration: Seitlich niedriges, straff verankertes Netz mit Fallschutz; Ein- und Ausstieg markieren, Fallzone sperren.; approach: Warte bis die vorherige Person vollständig ausgestiegen ist; prüfe Netz und Landebereich.; execution: Bewege dich seitlich mit Händen und Füßen über benachbarte Maschen; löse immer nur einen Kontaktpunkt.; exit: Erreiche den markierten Ausgang und steige dort kontrolliert ab.

English exercise reference
Name: Cargo Net Traverse
Summary: OCR-specific obstacle or technique drill.
Purpose: Practises an obstacle movement with a clear progression and safe exit.
Setup: Use a low side net secured tautly with fall protection; mark entry and exit and close fall zone.
Starting position: Wait until the previous person has fully exited; check net and landing area.
Ordered execution: 1. Wait until the previous person has fully exited; check net and landing area.
2. Move sideways using hands and feet on adjacent squares; release only one contact point at a time.
3. Reach the marked exit and descend there under control.
Finish and reset: Reach the marked exit and descend there under control.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Move sideways using hands and feet on adjacent squares; release only one contact point at a time. Reach the marked exit and descend there under control.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Direct station supervision is required. Check anchors, holds and fall protection before each turn; allow one person on the station. Dismount instead of jumping and stop for grip failure, pain or damaged equipment.
Prerequisites: Can stand steadily at the net and return to the safe side at any time.
Fallback: Practise side steps along a low stable rail or floor line.
Additional structured coaching: Obstacle configuration: Use a low side net secured tautly with fall protection; mark entry and exit and close fall zone.; approach: Wait until the previous person has fully exited; check net and landing area.; execution: Move sideways using hands and feet on adjacent squares; release only one contact point at a time.; exit: Reach the marked exit and descend there under control.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/child-pose-v1.webp','f1657ed9bdb972d6d45297d1b6b2c374664368bddb95f988a240d786b1a982f2',2172,724,'child-pose','Child''s Pose',6,'dac3ee9ede5acc2f089a2758f25819a862b228a5db94e44bce9008787bcdcafe','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a3ce8e45-056c-499e-8455-c1ee08cf07d4

Category and type: cooldown; recovery

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Child''s Pose
Summary: Cooldown-, Mobility- oder Regenerationsübung.
Purpose: Senkt das Tempo und unterstützt ruhige Atmung und Beweglichkeit nach der Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Knie auf der Matte und stütze die Hände vor dir auf.
2. Schiebe das Becken langsam in Richtung Fersen und strecke die Arme nach vorne.
3. Atme ruhig und richte dich über die Hände wieder auf.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Child''s Pose
Summary: Cooldown, mobility or recovery drill.
Purpose: Reduces effort and supports calm breathing and mobility after training.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Kneel on the mat with hands on the mat ahead of you.
2. Ease hips towards heels and reach arms forward along the mat.
3. Breathe calmly and press into the hands to rise again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/game-code-run-v1.webp','dd4271373cc0c4b1987fddb6bd982ee54699933e8702053b4555a574cf34a7c3',2172,724,'game-code-run','Code Run',8,'ac28a7d7f48d31bceb54a2a2aad1fe50051ed252cbf99e31052578cb5045e914','adult_woman',4,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 4 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: db9357c9-ae0f-4dfc-af82-45f7890eb79d

Category and type: running; game

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: moderate; moderate.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Waden / Calves

Movement patterns: Laufen / Run

German exercise reference
Name: Code-Lauf
Summary: Lauf- und Merkspiel: Kurze Wege führen zu Farb-/Zahlencodes, die am Start in richtiger Reihenfolge gelöst werden.
Purpose: Lauf- und Merkspiel: Kurze Wege führen zu Farb-/Zahlencodes, die am Start in richtiger Reihenfolge gelöst werden.
Setup: Spielfläche, Start-/Wartezonen und Bewegungsrichtung klar markieren. Regeln und Stoppsignal vor dem Start demonstrieren.
Starting position: Alle starten hinter der Markierung mit freiem Blick auf den eigenen Bewegungsweg und warten auf das Signal.
Ordered execution: 1. Ziel, Spielfeld, Rollen und Stoppsignal kurz erklären; eine Proberunde ohne Zeitdruck durchführen.
2. Eine Person läuft zu einem Codepunkt, merkt sich ein Element und kehrt zurück. Das Team setzt die Information zusammen; Tempo bleibt kontrolliert und Wege sind eindeutig getrennt.
3. Während der Runde Abstände halten, Rollen fair wechseln und nur freigegebene Wege bzw. Stationen benutzen.
4. Auf Stoppsignal vollständig anhalten, Ergebnis ohne Ausscheiden auswerten und für die nächste Runde sicher zurücksetzen.
Finish and reset: Auf Stoppsignal Bewegung kontrolliert beenden, Material zurücklegen und die Fläche für die nächste Runde ordnen.
Breathing cue: Gleichmäßig weiteratmen; Intensität so wählen, dass kurze Anweisungen verstanden werden.
Tempo cue: Saubere Wege und Regeln vor Geschwindigkeit; nach jedem Signal erst orientieren, dann beschleunigen.
Coaching cues: Erst schauen, dann bewegen; Fair wechseln und Abstand halten; Sauber vor schnell
Quality criteria: Regeln werden verstanden, Abstände bleiben erhalten und Aufgaben werden technisch kontrolliert statt hektisch ausgeführt.
Common mistakes and corrections: Das Spiel wird zum Sprint und Abstände gehen verloren. → Tempo reduzieren, Laufwege verbreitern und die Runde erst nach sicherer Neuordnung starten.; Einzelne Personen dominieren Rollen oder Entscheidungen. → Rollen nach jeder Runde verbindlich wechseln und Erfolg als Teamziel definieren.
Safety notes: Keine Körperkontakte erzwingen, Laufwege trennen und bei rutschigem Boden, Schmerz oder Kontrollverlust sofort stoppen.
Prerequisites: Stoppsignal und Spielfeldgrenzen verstehen; benötigte Grundbewegungen schmerzfrei ausführen können.
Fallback: Gleiche Spielidee ohne Zeitdruck als Geh-/Markierungsaufgabe mit vereinfachter Regel durchführen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Code Run
Summary: Running and memory game: short routes lead to color/number codes that are reconstructed at the start.
Purpose: Running and memory game: short routes lead to color/number codes that are reconstructed at the start.
Setup: Clearly mark the play area, start/wait zones and direction of travel. Demonstrate the rules and stop signal before starting.
Starting position: Everyone starts behind the marker with a clear view of their movement path and waits for the signal.
Ordered execution: 1. Explain the goal, area, roles and stop signal; run one untimed practice round.
2. One person runs to a code point, remembers one element and returns. The team reconstructs the sequence; pace stays controlled and routes remain clearly separated.
3. During the round maintain spacing, rotate roles fairly and use approved routes/stations only.
4. Stop fully on the signal, review the result without elimination and reset safely for the next round.
Finish and reset: On the stop signal, finish under control, return equipment and reset the area for the next round.
Breathing cue: Keep breathing steadily; choose an intensity that still allows short instructions to be understood.
Tempo cue: Clean routes and rules before speed; orient first after each signal, then accelerate.
Coaching cues: Look first, then move; Rotate fairly and keep spacing; Quality before speed
Quality criteria: Rules are understood, spacing is maintained and tasks are performed with control rather than rushing.
Common mistakes and corrections: The game turns into a sprint and spacing is lost. → Reduce pace, widen routes and restart only after the area is safely reset.; Individual players dominate roles or decisions. → Rotate roles after every round and define success as a team outcome.
Safety notes: Do not force physical contact, keep routes separated and stop immediately for slippery footing, pain or loss of control.
Prerequisites: Understand the stop signal and play-area boundaries; be able to perform the required basic movements pain-free.
Fallback: Use the same game idea without time pressure as a walking/marker task with simplified rules.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/crawl-run-transition-v1.webp','07cb046803a0386f8cf8e7c433fa654c93d58f191009df54908122cf738eb94c',2172,724,'crawl-run-transition','Crawl-to-Run Transition',10,'c0a80617d2ad550832974b43a070d035edc31b3ceb8d4fa9a4ffd50e1f0f5b53','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6c96a1ed-f1bd-4c9e-ac61-dd3be1ab2590

Category and type: ocr-skill; obstacle

Difficulty and safety context: intermediate; risk medium; minimum age 10; supervision direct.

Impact and coordination: low; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Crawlen / Crawl, Laufen / Run

German exercise reference
Name: Crawl-Run-Übergang
Summary: OCR-spezifische Technik- oder Hindernisübung.
Purpose: Übt eine Hindernisbewegung mit klarer Progression und sicherem Ausstieg.
Setup: Ebene weiche Crawlmatte an einer geraden, getrennten Laufspur; Ein- und Ausstieg markieren.
Starting position: Beende den Lauf vor der Matte und warte auf freie Crawlbahn.
Ordered execution: 1. Beende den Lauf vor der Matte und warte auf freie Crawlbahn.
2. Krieche die kurze markierte Strecke, stehe außerhalb der Laufspur auf und orientiere dich neu.
3. Gehe bis zur Startmarkierung und beginne den nächsten Laufabschnitt erst auf Signal.
Finish and reset: Gehe bis zur Startmarkierung und beginne den nächsten Laufabschnitt erst auf Signal.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Krieche die kurze markierte Strecke, stehe außerhalb der Laufspur auf und orientiere dich neu. Gehe bis zur Startmarkierung und beginne den nächsten Laufabschnitt erst auf Signal.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Trainer prüft Gerät und Landefläche, lässt nacheinander starten und erinnert daran, vor Ermüdung kontrolliert abzusteigen.
Prerequisites: Kann kontrolliert kriechen, aufstehen und vor der Laufspur warten.
Fallback: Kurze Gehstrecke plus Vierfüßlerbewegung, Lauf und Crawl zunächst getrennt.
Additional structured coaching: Obstacle configuration: Ebene weiche Crawlmatte an einer geraden, getrennten Laufspur; Ein- und Ausstieg markieren.; approach: Beende den Lauf vor der Matte und warte auf freie Crawlbahn.; execution: Krieche die kurze markierte Strecke, stehe außerhalb der Laufspur auf und orientiere dich neu.; exit: Gehe bis zur Startmarkierung und beginne den nächsten Laufabschnitt erst auf Signal.

English exercise reference
Name: Crawl-to-Run Transition
Summary: OCR-specific obstacle or technique drill.
Purpose: Practises an obstacle movement with a clear progression and safe exit.
Setup: Place a level soft crawl mat beside a straight separate running lane; mark entry and exit.
Starting position: Finish the run before the mat and wait until crawl lane is clear.
Ordered execution: 1. Finish the run before the mat and wait until crawl lane is clear.
2. Crawl the short marked lane, stand outside the running route and reorient.
3. Walk to the start marker and begin the next running segment only on cue.
Finish and reset: Walk to the start marker and begin the next running segment only on cue.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Crawl the short marked lane, stand outside the running route and reorient. Walk to the start marker and begin the next running segment only on cue.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Coach checks equipment and landing area, sends athletes one at a time and reminds them to dismount under control before fatigue.
Prerequisites: Can crawl under control, stand up and wait before entering the running lane.
Fallback: Use a short walk and all-fours movement; practise running and crawling separately first.
Additional structured coaching: Obstacle configuration: Place a level soft crawl mat beside a straight separate running lane; mark entry and exit.; approach: Finish the run before the mat and wait until crawl lane is clear.; execution: Crawl the short marked lane, stand outside the running route and reorient.; exit: Walk to the start marker and begin the next running segment only on cue.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/crawl-to-stand-transition-v1.webp','bdd2a96b4e0cccbec97ff7273d41a36961ad9af4fd5656d41f0901e8dfad92df',2172,724,'crawl-to-stand-transition','Crawl-to-Stand Transition',10,'88badc86e0453c59b242b739ce2066f5ab184ba5f8fbec94a5477bee4c65a82e','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3e9f90b7-f9e2-43c7-8c43-59c5e9c2dead

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 10; supervision increased.

Impact and coordination: low; complex.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Core / Core, secondary: Hüfte / Hips

Movement patterns: Agilität / Richtungswechsel / Agility, Crawlen / Crawl, Kniebeuge / Squat

German exercise reference
Name: Crawl-to-Stand Übergang
Summary: Wechsle aus einer bodennahen Crawl-Position kontrolliert in einen stabilen Stand und wieder zurück.
Purpose: Übt den sicheren Wechsel zwischen bodennaher Fortbewegung und aufrechtem Stand als OCR-relevante Übergangskompetenz.
Setup: Nutze eine Matte oder trockene ebene Fläche mit mindestens zwei Metern freiem Raum.
Starting position: Starte im stabilen Vierfüßler oder Bear Crawl mit Blick auf die freie Bewegungsrichtung.
Ordered execution: 1. Starte stabil im Vierfüßler oder einer niedrigen Crawl-Position.
2. Setze einen Fuß nach vorn und verlagere das Gewicht kontrolliert über die Beine.
3. Richte dich stabil auf und kehre in umgekehrter Reihenfolge zum Boden zurück.
Finish and reset: Nach dem Aufstehen zwei Sekunden stabilisieren, dann über Kniebeuge oder Ausfallschritt kontrolliert zurück zum Boden.
Breathing cue: Beim Aufstehen ausatmen und beim Absenken ruhig einatmen.
Tempo cue: Übergang in klaren Teilschritten; kein Hochspringen aus der Bodenposition.
Coaching cues: Boden ruhig verlassen; Stand stabil abschließen
Quality criteria: Hände und Füße werden kontrolliert gesetzt, der Stand endet stabil und der Rückweg zum Boden bleibt leise.
Common mistakes and corrections: Aus der Bodenposition wird hektisch hochgesprungen. → Übergang in Fußsetzen, Gewichtsverlagerung und Aufrichten zerlegen.
Safety notes: Hände nur auf sicheren Boden setzen; bei Schwindel langsam aufrichten und bei Knie-/Handgelenkschmerz vereinfachen.
Prerequisites: Sicherer Vierfüßlerstand und schmerzfreies Aufstehen vom Boden.
Fallback: Vom Halbkniestand mit Handstütze aufstehen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Crawl-to-Stand Transition
Summary: Move under control from a low crawl position into stable standing and back down again.
Purpose: Practises a safe change between low ground locomotion and upright standing as an OCR-relevant transition skill.
Setup: Use a mat or dry level area with at least two metres of clear space.
Starting position: Start in a stable quadruped or bear-crawl position and look toward the clear movement path.
Ordered execution: 1. Start stable in quadruped or a low crawl position.
2. Step one foot forward and shift weight under control onto the legs.
3. Stand up stably and reverse the sequence to return to the floor.
Finish and reset: After standing, stabilise for two seconds, then return to the floor through a squat or lunge under control.
Breathing cue: Exhale while standing and inhale calmly while lowering.
Tempo cue: Use clear transition steps and do not jump up from the floor position.
Coaching cues: Leave the floor smoothly; Finish in a stable stand
Quality criteria: Hands and feet are placed with control, standing ends stable and the return to the floor stays quiet.
Common mistakes and corrections: The athlete jumps up hurriedly from the floor. → Break the transition into foot placement, weight shift and standing.
Safety notes: Place hands only on safe ground; rise slowly if dizzy and simplify for knee or wrist pain.
Prerequisites: Stable quadruped position and pain-free rising from the floor.
Fallback: Stand from half-kneeling with hand support.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/dead-bug-heel-tap-v1.webp','6cb40dfb6473ee592b0bde350d189f62bd34cec79d8a9aa3bbff32a642552cee',2172,724,'dead-bug-heel-tap','Dead Bug Heel Tap',8,'d36df8de8d725ec2d866b6479235563532a31fc723ce34c3b4809f62e26aadfe','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 67da2946-9838-4ebf-b407-563141dd49f3

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: low; moderate.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Bauchmuskulatur / Abdominals, primary: Core / Core, secondary: Hüfte / Hips

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Dead Bug mit Fersentipp
Summary: Stabilisiere den Rumpf in Rückenlage und tippe abwechselnd eine Ferse kontrolliert zum Boden.
Purpose: Schult Rumpfspannung und die Kontrolle von Becken und Lendenwirbelsäule bei wechselnder Beinbewegung.
Setup: Nutze eine ebene Matte mit freiem Raum für Arme und Beine.
Starting position: Rückenlage, Hüfte und Knie etwa 90 Grad gebeugt; Rippen ruhig und Lendenbereich neutral am Boden.
Ordered execution: 1. Richte Rückenlage und 90-Grad-Beinposition ein.
2. Senke eine Ferse langsam zum Boden, ohne das Becken zu bewegen.
3. Führe das Bein zurück und wechsle kontrolliert die Seite.
Finish and reset: Beide Beine zurück in die Ausgangsposition führen, kurz entspannen und neu ausrichten.
Breathing cue: Ruhig ausatmen, während die Ferse sinkt; beim Zurückführen einatmen.
Tempo cue: Langsam absenken, kurz tippen und ohne Schwung zurückführen.
Coaching cues: Rippen ruhig halten; Ferse leise tippen
Quality criteria: Becken bleibt ruhig, Atmung fließt und die Ferse berührt den Boden ohne dass der Rücken ausweicht.
Common mistakes and corrections: Der Rücken hebt beim Absenken sichtbar ab. → Bewegungsweg verkürzen und zuerst die Ausatmung stabilisieren.
Safety notes: Nur so tief tippen, dass Rücken und Becken stabil bleiben; bei Rückenschmerz Bewegungsweg verkürzen.
Prerequisites: Schmerzfreie Rückenlage und kontrolliertes Anheben der Beine.
Fallback: Marching in Rückenlage mit abwechselndem Fußheben.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Dead Bug Heel Tap
Summary: Stabilise the trunk on your back and alternately tap one heel to the floor with control.
Purpose: Builds trunk control and pelvic stability while the legs move alternately.
Setup: Use a level mat with clear space for arms and legs.
Starting position: Lie on your back with hips and knees near 90 degrees; keep ribs quiet and the lower back neutral.
Ordered execution: 1. Set the supine position with hips and knees near 90 degrees.
2. Lower one heel slowly without moving the pelvis.
3. Return the leg and alternate sides with control.
Finish and reset: Return both legs to the start, relax briefly and reset.
Breathing cue: Exhale as the heel lowers and inhale while returning.
Tempo cue: Lower slowly, tap lightly and return without momentum.
Coaching cues: Keep the ribs quiet; Tap the heel softly
Quality criteria: Pelvis stays quiet, breathing continues and the heel reaches the floor without the back shifting.
Common mistakes and corrections: The lower back visibly lifts as the heel lowers. → Shorten the range and stabilise the exhale first.
Safety notes: Only lower as far as the pelvis and back remain stable; shorten the range for back discomfort.
Prerequisites: Pain-free supine position and controlled leg lifting.
Fallback: Supine marching with alternating foot lifts.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/supported-single-leg-hinge-v1.webp','01a9cc3ada69342ff41c7c295af13316c56590c91b1d3799e34cd7d48d39588c',2172,724,'supported-single-leg-hinge','Supported Single-Leg Hip Hinge',10,'3c95b651b004e7330a259468296a40f3a8723d1a037fc58181ea719f10aff905','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: de045a21-3101-4ed5-ba5b-f2ca1871d80c

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision normal.

Impact and coordination: low; moderate.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Gesäß / Glutes, primary: Oberschenkel hinten / Hamstrings, secondary: Core / Core

Movement patterns: Balancieren / Balance, Hüftbeuge / Hinge

German exercise reference
Name: Einbeinige Hüftbeuge mit Halt
Summary: Beuge dich mit einer Hand an der Wand aus der Hüfte nach vorn und führe ein Bein nach hinten.
Purpose: Trainiert Hüftbeuge, hintere Muskelkette und Gleichgewicht mit einer Hand als Sicherung.
Setup: Stelle dich seitlich neben eine feste Wand oder einen stabilen Pfosten.
Starting position: Lege eine Hand leicht an die Stütze, belaste ein Bein und halte das andere Bein locker bereit.
Ordered execution: 1. Stelle dich neben eine feste Stütze und halte sie locker mit einer Hand.
2. Schiebe die Hüfte zurück und führe das freie Bein nach hinten.
3. Richte dich auf und setze den freien Fuß bei Bedarf sicher ab.
Finish and reset: Kehre in den aufrechten Einbeinstand zurück und setze bei Bedarf den freien Fuß kurz ab.
Breathing cue: Atme beim Vorbeugen aus und beim Aufrichten ein.
Tempo cue: Schiebe die Hüfte langsam zurück; halte die Bewegung ruhig und ohne Schwung.
Coaching cues: Hüfte nach hinten; Standknie ruhig halten
Quality criteria: Rücken bleibt lang, Becken bleibt weitgehend gerade und Standknie stabil.
Common mistakes and corrections: Der Rücken rundet sich beim Vorbeugen. → Verkleinere den Weg und schiebe die Hüfte nach hinten.; Belastung oder Tempo zu früh steigern. → Nur eine Schwierigkeit zugleich erhöhen und die saubere Technik bestätigen.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Die Stütze muss fest sein; bei Gleichgewichtsverlust den freien Fuß sofort absetzen.
Prerequisites: Sicherer Einbeinstand mit Handstütze und schmerzfreie Hüftbeuge.
Fallback: Beidbeinige Hüftbeuge zur Wand.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported Single-Leg Hip Hinge
Summary: Hinge forward from the hips with one hand supported and move the other leg back.
Purpose: Trains the hip hinge, posterior chain and balance with one hand available for support.
Setup: Stand beside a firm wall or stable post.
Starting position: Rest one hand lightly on support, load one leg and keep the other leg relaxed and ready.
Ordered execution: 1. Stand beside firm support and hold it lightly with one hand.
2. Send the hips back and move the free leg behind you.
3. Stand tall and place the free foot down safely if needed.
Finish and reset: Return to a tall single-leg stand and briefly place the free foot down if needed.
Breathing cue: Exhale while hinging and inhale as you rise.
Tempo cue: Send the hips back slowly and keep the movement smooth.
Coaching cues: Send hips back; Keep the standing knee steady
Quality criteria: Back stays long, pelvis mostly level and the standing knee controlled.
Common mistakes and corrections: The back rounds during the hinge. → Shorten the range and send the hips back.; Increasing load or pace too early. → Increase one difficulty only and confirm clean technique first.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Support must be firm; place the free foot down immediately if balance is lost.
Prerequisites: Steady supported single-leg stance and a pain-free hip hinge.
Fallback: Two-leg hip hinge toward a wall.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/single-leg-balance-v1.webp','c515a2e062a6934c1dbf375bbc63b90edad31abd15956beb34e4ee349500e604',2172,724,'single-leg-balance','Single-Leg Balance',6,'a4976fff23774a0323f82d51f3d3851effc79555feb65ca2e118dcf2fdd0d2d1','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 86432722-2008-4200-9c86-622f5fce5838

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: moderate; complex.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Agilität / Richtungswechsel / Agility

German exercise reference
Name: Einbeinstand
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stehe hüftbreit und richte den Blick auf einen festen Punkt.
2. Hebe einen Fuß, halte das Standknie locker und balanciere mit seitlich ausgestreckten Armen.
3. Setze den Fuß kontrolliert ab, senke die Arme und wechsle die Seite.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Single-Leg Balance
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand hip-width apart looking at a fixed point.
2. Raise one foot with the standing knee soft and arms reaching out for balance.
3. Lower the foot and arms under control and switch sides.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/club-escaladierwand-v1.webp','1b1f19b882245da8989040d30cc7c233775f45e3554911ef27e24a618c5b2ce5',2172,724,'club-escaladierwand','Eskaladierwand – OCRFRA',14,'aacb06db592b6d3263d1301936f708316588cddfa7ddee0513c6839d762b4861','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c9a37c2d-ab3d-4d22-961a-71737ddf59b5

Category and type: ocr-skill; obstacle

Difficulty and safety context: advanced; risk high; minimum age 14; supervision direct.

Impact and coordination: high; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Oberschenkel vorn / Quadriceps, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Klettern / Climb, Landen / Land

German exercise reference
Name: Eskaladierwand – OCRFRA
Summary: Überwinde die freigegebene Eskaladierwand mit vorbereiteten Kontaktpunkten und sicherem Abstieg.
Purpose: Schult Wandaufstieg und Abstieg.
Setup: Matten, Wartezone und freie Auf-/Abstiegsseite markieren.
Starting position: Gehend zur Wand und ersten Tritt prüfen.
Ordered execution: 1. Oberfläche, Tritte und Landefläche prüfen.
2. Kontaktpunkt für Kontaktpunkt aufsteigen.
3. Kontrolliert absteigen und Bahn freigeben.
Finish and reset: Seitlich absteigen und Bahn freigeben.
Breathing cue: Beim Hochdrücken ausatmen.
Tempo cue: Kontakt für Kontakt, kein Sprung.
Coaching cues: Ein Kontaktpunkt pro Wechsel; Nicht abspringen
Quality criteria: Beide Füße landen stabil und die Wand bleibt frei.
Common mistakes and corrections: Die Wand wird mit Anlauf oder Sprung angegangen. → Tempo reduzieren und den Step-up einzeln mit Trainerfreigabe üben.
Safety notes: Höhe, Oberfläche und Landung vor jeder Nutzung prüfen.
Prerequisites: Sicherer Step-up und Stoppzeichen.
Fallback: Niedriger Wand-Step-over.
Additional structured coaching: Obstacle configuration: Geprüfte Eskaladierwand, Matten, freie Auf-/Abstiegsseite und Wartezone.; approach: Gehend an die Wand kommen und Oberfläche, Tritte und Ausstieg prüfen.; execution: Einen Fuß oder vorgesehenen Griff nach dem anderen setzen; nicht über die Wand springen.; exit: Beidbeinig stabilisieren, über die markierte Seite absteigen und Zone freigeben.

English exercise reference
Name: Scaling Wall – OCRFRA
Summary: Negotiate the approved scaling wall using prepared contact points and a controlled dismount.
Purpose: Trains wall ascent and dismount.
Setup: Mark mats, waiting zone and clear ascent/descent side.
Starting position: Walk to the wall and check the first foothold.
Ordered execution: 1. Check surface, footholds and landing area.
2. Ascend one contact point at a time.
3. Dismount under control and clear the lane.
Finish and reset: Dismount to the side and clear the lane.
Breathing cue: Exhale while pressing up.
Tempo cue: Contact by contact, no jumping.
Coaching cues: One contact per transfer; Do not jump down
Quality criteria: Both feet land stable and the wall stays clear.
Common mistakes and corrections: The wall is approached with a run-up or jump. → Slow down and practise the step-up one contact at a time after clearance.
Safety notes: Check height, surface and landing before every use.
Prerequisites: Safe step-up and stop signal.
Fallback: Low wall step-over.
Additional structured coaching: Obstacle configuration: Inspected scaling wall, mats, clear ascent/descent side and waiting zone.; approach: Walk to the wall and check surface, footholds and exit.; execution: Place one foot or designated handhold at a time; do not jump over the wall.; exit: Stabilise on both feet, dismount on the marked side and clear the zone.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/fartlek-v1.webp','ebdbde3cec1a0f8b4861abb0c2e43644783bde63ea42aa77945860d660b70163',2172,724,'fartlek','Fartlek',12,'dec4c4e9a4cb3dd235e5e31d13704eb7ab102e290507da96af8e9971c921e65b','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: af384e5e-c485-45d5-a72d-598463396cbc

Category and type: running; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Fahrtspiel
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Fahrtspiel: Wechsle nach klaren Landmarken oder Zeitfenstern; jede schnelle Passage bleibt technisch kontrolliert.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Wechsle nach klaren Landmarken oder Zeitfenstern; jede schnelle Passage bleibt technisch kontrolliert. RPE 3–7/10: locker in Erholungsabschnitten, zügig in den Belastungen.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 3–7/10: locker in Erholungsabschnitten, zügig in den Belastungen. Wechsle nach klaren Landmarken oder Zeitfenstern; jede schnelle Passage bleibt technisch kontrolliert.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Wechsle nach klaren Landmarken oder Zeitfenstern; jede schnelle Passage bleibt technisch kontrolliert. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Wechsle nach klaren Landmarken oder Zeitfenstern; jede schnelle Passage bleibt technisch kontrolliert. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: interval; Intensität: RPE 3–7/10: locker in Erholungsabschnitten, zügig in den Belastungen.; Technikfokus: Wechsle nach klaren Landmarken oder Zeitfenstern; jede schnelle Passage bleibt technisch kontrolliert.

English exercise reference
Name: Fartlek
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Fartlek: Alternate at clear landmarks or timed windows; keep every faster segment technically controlled.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Alternate at clear landmarks or timed windows; keep every faster segment technically controlled. RPE 3–7/10: easy during recovery, brisk during work periods.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 3–7/10: easy during recovery, brisk during work periods. Alternate at clear landmarks or timed windows; keep every faster segment technically controlled.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Alternate at clear landmarks or timed windows; keep every faster segment technically controlled. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Alternate at clear landmarks or timed windows; keep every faster segment technically controlled. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: interval; intensity: RPE 3–7/10: easy during recovery, brisk during work periods.; technique focus: Alternate at clear landmarks or timed windows; keep every faster segment technically controlled.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/game-color-island-sprint-v1.webp','8bee6a3056f974a73e2d18c813aaf3229223ccecfe0090abcfbf0ab70017141a',2172,724,'game-color-island-sprint','Color Island Sprint',6,'41ac84a5bf60756bd27b5533699405786c01f513aa8981778c54545d962ebe06','adult_man',4,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 4 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 65129966-e66e-4961-979f-b4c2351fc4cc

Category and type: balance-agility; game

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: moderate; moderate.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Agilität / Richtungswechsel / Agility, Laufen / Run

German exercise reference
Name: Farbinsel-Sprint
Summary: Reaktions- und Laufspiel: Auf ein Farbsignal wechseln alle kontrolliert zur passenden markierten Insel.
Purpose: Reaktions- und Laufspiel: Auf ein Farbsignal wechseln alle kontrolliert zur passenden markierten Insel.
Setup: Spielfläche, Start-/Wartezonen und Bewegungsrichtung klar markieren. Regeln und Stoppsignal vor dem Start demonstrieren.
Starting position: Alle starten hinter der Markierung mit freiem Blick auf den eigenen Bewegungsweg und warten auf das Signal.
Ordered execution: 1. Ziel, Spielfeld, Rollen und Stoppsignal kurz erklären; eine Proberunde ohne Zeitdruck durchführen.
2. Mehrere Farbflächen markieren. Der Trainer ruft eine Farbe und optional eine Bewegungsart; alle erreichen ohne Rempeln die passende Fläche. Niemand scheidet aus.
3. Während der Runde Abstände halten, Rollen fair wechseln und nur freigegebene Wege bzw. Stationen benutzen.
4. Auf Stoppsignal vollständig anhalten, Ergebnis ohne Ausscheiden auswerten und für die nächste Runde sicher zurücksetzen.
Finish and reset: Auf Stoppsignal Bewegung kontrolliert beenden, Material zurücklegen und die Fläche für die nächste Runde ordnen.
Breathing cue: Gleichmäßig weiteratmen; Intensität so wählen, dass kurze Anweisungen verstanden werden.
Tempo cue: Saubere Wege und Regeln vor Geschwindigkeit; nach jedem Signal erst orientieren, dann beschleunigen.
Coaching cues: Erst schauen, dann bewegen; Fair wechseln und Abstand halten; Sauber vor schnell
Quality criteria: Regeln werden verstanden, Abstände bleiben erhalten und Aufgaben werden technisch kontrolliert statt hektisch ausgeführt.
Common mistakes and corrections: Das Spiel wird zum Sprint und Abstände gehen verloren. → Tempo reduzieren, Laufwege verbreitern und die Runde erst nach sicherer Neuordnung starten.; Einzelne Personen dominieren Rollen oder Entscheidungen. → Rollen nach jeder Runde verbindlich wechseln und Erfolg als Teamziel definieren.
Safety notes: Keine Körperkontakte erzwingen, Laufwege trennen und bei rutschigem Boden, Schmerz oder Kontrollverlust sofort stoppen.
Prerequisites: Stoppsignal und Spielfeldgrenzen verstehen; benötigte Grundbewegungen schmerzfrei ausführen können.
Fallback: Gleiche Spielidee ohne Zeitdruck als Geh-/Markierungsaufgabe mit vereinfachter Regel durchführen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Color Island Sprint
Summary: Reaction and running game: on a color signal everyone moves under control to the matching marked island.
Purpose: Reaction and running game: on a color signal everyone moves under control to the matching marked island.
Setup: Clearly mark the play area, start/wait zones and direction of travel. Demonstrate the rules and stop signal before starting.
Starting position: Everyone starts behind the marker with a clear view of their movement path and waits for the signal.
Ordered execution: 1. Explain the goal, area, roles and stop signal; run one untimed practice round.
2. Mark several colored zones. The coach calls a color and optionally a locomotion style; everyone reaches the matching zone without contact. Nobody is eliminated.
3. During the round maintain spacing, rotate roles fairly and use approved routes/stations only.
4. Stop fully on the signal, review the result without elimination and reset safely for the next round.
Finish and reset: On the stop signal, finish under control, return equipment and reset the area for the next round.
Breathing cue: Keep breathing steadily; choose an intensity that still allows short instructions to be understood.
Tempo cue: Clean routes and rules before speed; orient first after each signal, then accelerate.
Coaching cues: Look first, then move; Rotate fairly and keep spacing; Quality before speed
Quality criteria: Rules are understood, spacing is maintained and tasks are performed with control rather than rushing.
Common mistakes and corrections: The game turns into a sprint and spacing is lost. → Reduce pace, widen routes and restart only after the area is safely reset.; Individual players dominate roles or decisions. → Rotate roles after every round and define success as a team outcome.
Safety notes: Do not force physical contact, keep routes separated and stop immediately for slippery footing, pain or loss of control.
Prerequisites: Understand the stop signal and play-area boundaries; be able to perform the required basic movements pain-free.
Fallback: Use the same game idea without time pressure as a walking/marker task with simplified rules.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/farmer-march-v1.webp','47db26cccf4b83bae32825d8e91295bdca958581a077649ec04fe0a6f5db4c4a',2172,724,'farmer-march','Farmer March',14,'ad81785efa12df9198a6ccd20fab8a29012f2aa28c616dc5d847e2228a67f4f0','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 73131223-4962-4dec-8f3e-a2e8fb530bd0

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Kettlebell / Kettlebell (quantity 1)

Primary and secondary body regions: primary: Core / Core, secondary: Unterer Rücken / Lower Back

Movement patterns: Rumpf stabilisieren / Brace

German exercise reference
Name: Farmer March
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stehe aufrecht mit einer leichten Kettlebell in einer Hand neben dem Körper.
2. Hebe im Wechsel ein Knie, bleibe aufrecht und halte das Gewicht ruhig.
3. Setze beide Füße auf und wechsle im sicheren Stand die Hand.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Farmer March
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand tall with one light kettlebell held by your side in one hand.
2. March in place lifting alternate knees while keeping the torso upright and the load still.
3. Plant both feet and change hands in a stable stance.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/ankling-v1.webp','ff9f16edc4558924a575ef29f7bdec4187aa5ab3a6668bd55bf93fefbf5eec0c',2172,724,'ankling','Ankling',8,'8610cbffb2a08c5303d94d18e69449b9c7798312eb99d0c463f71c192cb0a8d7','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c03ee4f0-8b4c-4d3c-9763-29c469b94f44

Category and type: running; endurance

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Fußgelenksarbeit / Ankling
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Fußgelenksarbeit / Ankling: Laufe mit kleinen Schritten aus dem Sprunggelenk und halte Knie und Rumpf entspannt.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die freie markierte Laufbahn und gehe locker an.
2. Rolle in kleinen schnellen Wechselschritten über die Füße. Hebe jeweils nur eine Ferse und halte die Knie locker, ohne beidbeinige Sprünge.
3. Verringere die Frequenz und gehe zur Erholung weiter.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 2–4/10: kurze lockere Bahnen; kein schmerzhaftes oder maximales Federn. Laufe mit kleinen Schritten aus dem Sprunggelenk und halte Knie und Rumpf entspannt.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Laufe mit kleinen Schritten aus dem Sprunggelenk und halte Knie und Rumpf entspannt. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Laufe mit kleinen Schritten aus dem Sprunggelenk und halte Knie und Rumpf entspannt. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: technique; Intensität: RPE 2–4/10: kurze lockere Bahnen; kein schmerzhaftes oder maximales Federn.; Technikfokus: Laufe mit kleinen Schritten aus dem Sprunggelenk und halte Knie und Rumpf entspannt.

English exercise reference
Name: Ankling
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Ankling: Use small ankle-driven steps and keep knees and torso relaxed.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane is clear and start walking easily.
2. Roll through the feet in tiny quick alternating steps, lifting one heel at a time with knees relaxed and no two-foot jumps.
3. Slow the cadence and walk to recover.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 2–4/10: short relaxed runs; avoid painful or maximal bouncing. Use small ankle-driven steps and keep knees and torso relaxed.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Use small ankle-driven steps and keep knees and torso relaxed. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Use small ankle-driven steps and keep knees and torso relaxed. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: technique; intensity: RPE 2–4/10: short relaxed runs; avoid painful or maximal bouncing.; technique focus: Use small ankle-driven steps and keep knees and torso relaxed.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/walk-jog-v1.webp','f5db2913ed02c01d0ee117448225603414e15e4c4de3e06d58928c3567fd7dca',2172,724,'walk-jog','Walk-Jog Alternation',6,'79ce904afe9c30c38674490bc2e4a3d8caf6ad1cc194f451204cae1e2f65620c','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5156cd95-a688-4a0b-945f-435d3c68eb37

Category and type: warmup; drill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run, Gehen / Walk

German exercise reference
Name: Gehen-Laufen-Wechsel
Summary: Der Wechsel aus Gehen und lockerem Laufen übt einen selbst gesteuerten Einstieg in Ausdauerbelastung.
Purpose: Vermittelt, Belastung und Erholung bewusst zu wechseln und ein Tempo zu finden, das über mehrere Abschnitte tragbar ist.
Setup: Lege eine ebene Wendestrecke fest und erkläre gut hörbar das Wechselzeichen; halte Gegenverkehr aus der Bahn.
Starting position: Starte gehend mit aufrechtem Oberkörper und beginne den Trab erst auf das vereinbarte Signal.
Ordered execution: 1. Gehe bis zum Startsignal in aufrechter Haltung.
2. Wechsle auf das Signal in einen lockeren Trab.
3. Kehre beim nächsten Signal ins Gehen zurück und atme ruhig.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Wechsel ohne Sprint; Erholung zählt
Quality criteria: Der Wechsel erfolgt ohne abrupten Sprint; im Laufabschnitt bleibt ruhige Nasen- oder Lippenatmung möglich.
Common mistakes and corrections: Der Laufabschnitt beginnt als Sprint. → Mit kleinen Schritten anlaufen und das Gesprächstempo einhalten.; Beim Wechsel bleibt der Oberkörper angespannt. → Beim Gehen die Arme lockern und vollständig ausatmen.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei rutschigem Boden, stechendem Schmerz oder Schwindel aussteigen und den Trainer informieren.
Prerequisites: Auf der markierten Route sicher gehen und auf die Wechselzeichen reagieren können.
Fallback: Statt Traben durch zügiges Gehen mit denselben Wechselzeiten ersetzen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Walk-Jog Alternation
Summary: Alternating walking and easy jogging practises self-paced entry into endurance work.
Purpose: Teaches athletes to switch deliberately between effort and recovery and choose a pace they can sustain.
Setup: Set a flat out-and-back route and explain the audible change signal; keep opposing traffic out of the lane.
Starting position: Begin walking upright and start jogging only at the agreed signal.
Ordered execution: 1. Walk upright until the start signal.
2. Change to an easy jog when signalled.
3. Return to walking at the next cue and let breathing settle.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Change without sprinting; Recovery counts
Quality criteria: Transitions are smooth rather than sprinting; breathing stays calm during each jogging interval.
Common mistakes and corrections: The jogging interval starts as a sprint. → Start with short steps and stay at conversational effort.; The torso stays tense during the walking recovery. → Relax the arms and let a full exhale out while walking.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop and tell the coach if the surface is slippery or sharp pain or dizziness occurs.
Prerequisites: Walk the marked route safely and respond to the change signal.
Fallback: Replace jogging with brisk walking for the same intervals.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/glute-stretch-v1.webp','0b15c051d8ffa1b33a417b0451ff58d52b8c2e3e369abb1df0cf58608fbf4dfb',2172,724,'glute-stretch','Glute Stretch',8,'87ec40ec1b5dbaa733b44780d96bdb6e677ca3e2b9a05095eb9653adaea5239a','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2da20d85-ad30-4803-abc6-5054e6d03b3c

Category and type: cooldown; recovery

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Gesäß Stretch
Summary: Cooldown-, Mobility- oder Regenerationsübung.
Purpose: Senkt das Tempo und unterstützt ruhige Atmung und Beweglichkeit nach der Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Lege dich auf die Matte und stelle beide Füße auf.
2. Lege einen Knöchel über den anderen Oberschenkel und ziehe diesen mit den Händen an der Rückseite sanft zu dir.
3. Löse den Griff und stelle beide Füße ab, bevor du wechselst.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Glute Stretch
Summary: Cooldown, mobility or recovery drill.
Purpose: Reduces effort and supports calm breathing and mobility after training.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Lie on the mat with feet planted.
2. Cross one ankle over the other thigh and gently draw that thigh towards you with hands behind it.
3. Release and plant both feet before switching sides.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/game-grip-token-hunt-v1.webp','22be4d21aa84d9ca67d34cc9af6e629d57d233814adf3b49d31a5a3061b9e6a5',2172,724,'game-grip-token-hunt','Grip Token Hunt',12,'2de3cd22a251e696e780972462a07f89aa3a361504e69a0ef368780babcbee72','adult_man',4,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 4 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 616e9b14-9a1c-4399-8eb5-d7ee978026b7

Category and type: grip-rig; game

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: low; moderate.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Core / Core, secondary: Latissimus / Lats

Movement patterns: Hängen / Hang

German exercise reference
Name: Grip-Markenjagd
Summary: OCR-Spiel für Jugendliche: An niedrigen, freigegebenen Griffstationen werden nach sauberer Technik Spielmarken gesammelt.
Purpose: OCR-Spiel für Jugendliche: An niedrigen, freigegebenen Griffstationen werden nach sauberer Technik Spielmarken gesammelt.
Setup: Spielfläche, Start-/Wartezonen und Bewegungsrichtung klar markieren. Regeln und Stoppsignal vor dem Start demonstrieren.
Starting position: Alle starten hinter der Markierung mit freiem Blick auf den eigenen Bewegungsweg und warten auf das Signal.
Ordered execution: 1. Ziel, Spielfeld, Rollen und Stoppsignal kurz erklären; eine Proberunde ohne Zeitdruck durchführen.
2. Nur eine Person nutzt eine Griffstation. Nach einer kurzen, vom Trainer festgelegten Griffaufgabe wird eine Marke genommen und die Station vollständig verlassen, bevor die nächste Person startet.
3. Während der Runde Abstände halten, Rollen fair wechseln und nur freigegebene Wege bzw. Stationen benutzen.
4. Auf Stoppsignal vollständig anhalten, Ergebnis ohne Ausscheiden auswerten und für die nächste Runde sicher zurücksetzen.
Finish and reset: Auf Stoppsignal Bewegung kontrolliert beenden, Material zurücklegen und die Fläche für die nächste Runde ordnen.
Breathing cue: Gleichmäßig weiteratmen; Intensität so wählen, dass kurze Anweisungen verstanden werden.
Tempo cue: Saubere Wege und Regeln vor Geschwindigkeit; nach jedem Signal erst orientieren, dann beschleunigen.
Coaching cues: Erst schauen, dann bewegen; Fair wechseln und Abstand halten; Sauber vor schnell
Quality criteria: Regeln werden verstanden, Abstände bleiben erhalten und Aufgaben werden technisch kontrolliert statt hektisch ausgeführt.
Common mistakes and corrections: Das Spiel wird zum Sprint und Abstände gehen verloren. → Tempo reduzieren, Laufwege verbreitern und die Runde erst nach sicherer Neuordnung starten.; Einzelne Personen dominieren Rollen oder Entscheidungen. → Rollen nach jeder Runde verbindlich wechseln und Erfolg als Teamziel definieren.
Safety notes: Nur freigegebene Stationen nutzen, Abstände konsequent einhalten und bei Griff-/OCR-Aufgaben immer nur die erlaubte Personenzahl starten lassen.
Prerequisites: Stoppsignal und Spielfeldgrenzen verstehen; benötigte Grundbewegungen schmerzfrei ausführen können.
Fallback: Gleiche Spielidee ohne Zeitdruck als Geh-/Markierungsaufgabe mit vereinfachter Regel durchführen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Grip Token Hunt
Summary: Youth OCR game: players collect tokens after clean technique at low, approved grip stations.
Purpose: Youth OCR game: players collect tokens after clean technique at low, approved grip stations.
Setup: Clearly mark the play area, start/wait zones and direction of travel. Demonstrate the rules and stop signal before starting.
Starting position: Everyone starts behind the marker with a clear view of their movement path and waits for the signal.
Ordered execution: 1. Explain the goal, area, roles and stop signal; run one untimed practice round.
2. Only one person uses a grip station at a time. After a short coach-defined grip task, take one token and fully clear the station before the next person starts.
3. During the round maintain spacing, rotate roles fairly and use approved routes/stations only.
4. Stop fully on the signal, review the result without elimination and reset safely for the next round.
Finish and reset: On the stop signal, finish under control, return equipment and reset the area for the next round.
Breathing cue: Keep breathing steadily; choose an intensity that still allows short instructions to be understood.
Tempo cue: Clean routes and rules before speed; orient first after each signal, then accelerate.
Coaching cues: Look first, then move; Rotate fairly and keep spacing; Quality before speed
Quality criteria: Rules are understood, spacing is maintained and tasks are performed with control rather than rushing.
Common mistakes and corrections: The game turns into a sprint and spacing is lost. → Reduce pace, widen routes and restart only after the area is safely reset.; Individual players dominate roles or decisions. → Rotate roles after every round and define success as a team outcome.
Safety notes: Use approved stations only, maintain spacing and allow only the approved number of people onto grip/OCR tasks.
Prerequisites: Understand the stop signal and play-area boundaries; be able to perform the required basic movements pain-free.
Fallback: Use the same game idea without time pressure as a walking/marker task with simplified rules.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/towel-hang-v1.webp','2a833f065a872ea53e79dbfeb48d2b252791ed8ade43a512d56a53f37dd48aac',2172,724,'towel-hang','Towel Hang',14,'f5a795e16d1673ea3f975241a973f1c484ed7499ff3fbb5a05227c18fc8a6ff0','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b0638504-9a18-475e-9878-d989eb395d3a

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision direct.

Impact and coordination: low; moderate.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Handtuch / Hand towel (quantity 2), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hängen / Hang

German exercise reference
Name: Handtuch-Hang
Summary: Grip- und Rig-Übung mit Fokus auf kontrollierte OCR-Technik.
Purpose: Entwickelt Griffkraft und sicheres Bewegen am Rig in kleinen, kontrollierten Schritten.
Setup: Zwei gleich lange, unbeschädigte Handtücher sicher über niedriger Stange fixieren; Matte darunter.
Starting position: Prüfe beide Tücher, greife sie gleich hoch und stelle die Füße unter die Stange.
Ordered execution: 1. Greife im Stand mit fast gestreckten Armen über Kopf je ein fest über die Stange gelegtes Handtuch pro Hand.
2. Belaste die Tücher schrittweise, indem du die Knie leicht beugst. Halte den Körper kurz ruhig, die Arme bleiben lang.
3. Stelle beide Füße sicher auf die Matte und öffne dann die Hände, beide Tücher bleiben an der Stange.
Finish and reset: Setze Gewicht auf die Füße zurück und löse beide Tücher ohne Fallenlassen.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Belaste den Tuchgriff schrittweise und halte den Körper ruhig; Dauer kurz halten. Setze Gewicht auf die Füße zurück und löse beide Tücher ohne Fallenlassen.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Trainer prüft Gerät und Landefläche, lässt nacheinander starten und erinnert daran, vor Ermüdung kontrolliert abzusteigen.
Prerequisites: Kann den Griff selbstständig lösen; beginnt mit belasteten Füßen.
Fallback: Sitzender Tuchzug oder stehender Zug mit Füßen am Boden.
Additional structured coaching: Obstacle configuration: Zwei gleich lange, unbeschädigte Handtücher sicher über niedriger Stange fixieren; Matte darunter.; approach: Prüfe beide Tücher, greife sie gleich hoch und stelle die Füße unter die Stange.; execution: Belaste den Tuchgriff schrittweise und halte den Körper ruhig; Dauer kurz halten.; exit: Setze Gewicht auf die Füße zurück und löse beide Tücher ohne Fallenlassen.

English exercise reference
Name: Towel Hang
Summary: Grip and rig drill focused on controlled OCR technique.
Purpose: Develops grip strength and controlled movement on the rig.
Setup: Secure two equal undamaged towels over a low bar; place a mat beneath.
Starting position: Check both towels, grip at equal height and place feet beneath the bar.
Ordered execution: 1. Stand with arms reaching overhead and grip one secured towel in each hand, both towels draped over the bar.
2. Bend the knees slightly to load both towels gradually, arms long overhead and body still for a brief hold.
3. Plant both feet securely on the mat and then open the hands, leaving both towels on the bar.
Finish and reset: Transfer weight back to feet and release both towels without dropping.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Load the towel grip gradually and keep body still; keep the hold brief. Transfer weight back to feet and release both towels without dropping.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Coach checks equipment and landing area, sends athletes one at a time and reminds them to dismount under control before fatigue.
Prerequisites: Can release grip independently; start with feet bearing some weight.
Fallback: Use a seated towel pull or standing pull with feet on the floor.
Additional structured coaching: Obstacle configuration: Secure two equal undamaged towels over a low bar; place a mat beneath.; approach: Check both towels, grip at equal height and place feet beneath the bar.; execution: Load the towel grip gradually and keep body still; keep the hold brief.; exit: Transfer weight back to feet and release both towels without dropping.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/hanging-knee-raise-v1.webp','11a85375d314440100e7c9bc1bfccf54700a6bd07a6f32c0230b39f3508fe8bc',2172,724,'hanging-knee-raise','Hanging Knee Raise',12,'b8ab0f4ffcce75e4484d661d6f612435ccee6240a79fdc29e5e0e444577536e4','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3e54bd5f-a3db-42ed-8bd4-0f91f089ce3c

Category and type: core; strength

Difficulty and safety context: beginner; risk medium; minimum age 12; supervision increased.

Impact and coordination: low; moderate.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Hängen / Hang

German exercise reference
Name: Hanging Knee Raise
Summary: Hänge an einer stabilen Stange und ziehe die Knie kontrolliert zur Körpermitte, ohne zu schwingen.
Purpose: Baut aktive Hang- und Rumpfkontrolle für Hindernisübergänge auf.
Setup: Nutze eine geprüfte Stange mit freiem Raum unter und vor dem Körper.
Starting position: Aktiver Hang, Schultern weg von den Ohren, Beine ruhig unter dem Becken.
Ordered execution: 1. Aktiven Hang an einer geprüften Stange einnehmen.
2. Knie ohne Schwung zur Körpermitte heben.
3. Knie langsam absenken und den Hang stabilisieren.
Finish and reset: Knie absenken, ohne aus dem Hang zu fallen, kurz neu ordnen und erst dann lösen.
Breathing cue: Beim Anheben ausatmen und beim Absenken ruhig einatmen.
Tempo cue: Knie langsam heben und senken; kein Schwung aus der Hüfte.
Coaching cues: Schultern aktiv halten; Kein Schwung
Quality criteria: Der Körper bleibt ruhig, die Schultern bleiben aktiv und die Knie bewegen sich kontrolliert.
Common mistakes and corrections: Die Knie werden aus dem Schwung angehoben. → Bewegungsweg verkürzen und zwischen Wiederholungen vollständig beruhigen.
Safety notes: Bei Schulter-, Hand- oder Rückenbeschwerden abbrechen; Sturzbereich und Kapazität vorher prüfen.
Prerequisites: Sicherer aktiver Hang und schmerzfreies Knieheben im Stand.
Fallback: Sitzendes Knieheben oder Dead Bug Heel Tap.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hanging Knee Raise
Summary: Hang from a stable bar and draw the knees toward the trunk under control without swinging.
Purpose: Builds active hanging and trunk control for obstacle transitions.
Setup: Use an inspected bar with clear space below and in front of the body.
Starting position: Active hang with shoulders away from the ears and legs quiet below the pelvis.
Ordered execution: 1. Take an active hang on an inspected bar.
2. Lift the knees toward the trunk without swinging.
3. Lower the knees slowly and stabilise the hang.
Finish and reset: Lower the knees without dropping from the hang, reset briefly and then release.
Breathing cue: Exhale while lifting and inhale calmly while lowering.
Tempo cue: Lift and lower slowly; do not swing from the hips.
Coaching cues: Keep the shoulders active; No swinging
Quality criteria: The body stays quiet, shoulders stay active and the knees move with control.
Common mistakes and corrections: The knees are lifted with momentum. → Shorten the range and fully settle between repetitions.
Safety notes: Stop for shoulder, hand or back discomfort; check the fall zone and capacity first.
Prerequisites: Safe active hang and pain-free standing knee lift.
Fallback: Seated knee lift or Dead Bug Heel Tap.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/hanging-pike-v1.webp','28893b0aea6668127c12553c684a8c6ca615c97f86956f58221ab5faad752e85',2172,724,'hanging-pike','Hanging Pike',16,'1ee278f69492fd0d7e85170aa54c42f4900a81ab550ad000ced58479824b8f00','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 41f9872d-4045-4528-aaf9-fba6ef3249fb

Category and type: core; strength

Difficulty and safety context: advanced; risk high; minimum age 16; supervision increased.

Impact and coordination: low; complex.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Hängen / Hang

German exercise reference
Name: Hanging Pike
Summary: Führe die gestreckten Beine aus dem Hang in Richtung Stange und behalte die Bewegung vollständig unter Kontrolle.
Purpose: Verbindet starke Rumpfspannung mit kontrollierter Hüftbeugung für anspruchsvolle OCR-Hangaufgaben.
Setup: Nutze nur eine geprüfte hohe Stange mit freier Zone und geschütztem Untergrund.
Starting position: Aktiver Hang, Beine geschlossen und Schultern stabil nach unten organisiert.
Ordered execution: 1. Aktiven Hang mit geschlossenen Beinen aufbauen.
2. Beine ohne Anschwingen in Richtung Stange führen.
3. Langsam zurückkehren und erst am Boden lösen.
Finish and reset: Beine langsam zurückführen, ohne in einen passiven Hang zu fallen.
Breathing cue: Ausatmen in der Hebephase, ruhig einatmen beim Zurückführen.
Tempo cue: Langsam arbeiten; kein Kippen oder Anschwingen in die Endposition.
Coaching cues: Griff geschlossen; Endposition nicht erzwingen
Quality criteria: Die Beine steigen kontrolliert, der Griff bleibt geschlossen und der Körper schwingt nicht.
Common mistakes and corrections: Die Endposition wird mit Schwung erzwungen. → Zur Hanging-Knee-Raise-Regression zurückkehren und den Bewegungsweg verkürzen.
Safety notes: Nur für fortgeschrittene Erwachsene oder ausdrücklich freigegebene Jugendliche; Station einzeln und beaufsichtigt nutzen.
Prerequisites: Sicherer aktiver Hang, mehrere kontrollierte Knee Raises und schmerzfreie Schulterbewegung.
Fallback: Hanging Straight-Leg Raise oder Hanging Knee Raise.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hanging Pike
Summary: Move straight legs from a hang toward the bar while keeping the entire action controlled.
Purpose: Combines strong trunk tension with controlled hip flexion for demanding OCR hanging tasks.
Setup: Use only an inspected high bar with a clear zone and protected landing surface.
Starting position: Active hang with legs together and shoulders organised down and stable.
Ordered execution: 1. Build an active hang with legs together.
2. Move the legs toward the bar without swinging.
3. Return slowly and release only at the ground.
Finish and reset: Return the legs slowly without dropping into a passive hang.
Breathing cue: Exhale during the lift and inhale calmly while returning.
Tempo cue: Move slowly; do not tip or swing into the end position.
Coaching cues: Keep a closed grip; Do not force the end range
Quality criteria: Legs rise under control, the grip stays closed and the body does not swing.
Common mistakes and corrections: Momentum is used to force the end position. → Return to the hanging knee raise regression and shorten the range.
Safety notes: For advanced adults or explicitly approved youth only; use one athlete at a time under supervision.
Prerequisites: Secure active hang, several controlled knee raises and pain-free shoulders.
Fallback: Hanging Straight-Leg Raise or Hanging Knee Raise.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/hip-hinge-drill-v1.webp','bce6ec666edd6b90714363acd02e385d6fe7a4c97d4be10cfa1ba4bed27f0d47',2172,724,'hip-hinge-drill','Hip Hinge Drill',10,'5e76fca4e2c38e5742ea3b0cb23bf13dd8ebb2f3a57e3802cdec771ce15f2af9','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 57655f4a-b29a-4b3c-a62b-38fb8420c48c

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Hüftbeuge / Hinge

German exercise reference
Name: Hip-Hinge Drill
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stehe hüftbreit mit lockeren Knien und Händen an den Hüften.
2. Schiebe das Becken nach hinten und neige den geraden Oberkörper aus der Hüfte nach vorn.
3. Drücke die Füße in den Boden und strecke die Hüfte wieder.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hip Hinge Drill
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand hip-width apart with soft knees and hands on hips.
2. Send hips back and tip the torso forwards at the hips with a long back.
3. Press the feet down and extend the hips to stand tall.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/hanging-straight-leg-raise-v1.webp','4c090924f4937e2c9f97563eac2c3a18bd81062e7b28fd3276bc5661ccec6167',2172,724,'hanging-straight-leg-raise','Hanging Straight-Leg Raise',14,'2c3f26fd5155463406478cb9b0d35fe9fa658323c3acb19f10b6ed33c1298d10','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 3e208b2a-7611-4adf-a433-5a7f1c7689fa

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: low; complex.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip, secondary: Hüftbeuger / Hip Flexors

Movement patterns: Rumpf stabilisieren / Brace, Hängen / Hang

German exercise reference
Name: Hängendes Beinheben
Summary: Hebe aus einem aktiven Hang die gestreckten Beine nur so weit, wie Schulter und Rumpf stabil bleiben.
Purpose: Entwickelt Rumpfspannung und Hüftkontrolle unter der Belastung eines aktiven Hangs.
Setup: Nutze eine geprüfte Stange, weiche Landefläche und einen vollständig freien Schwingbereich.
Starting position: Aktiver Hang mit langen Beinen; Rippen und Becken bleiben kontrolliert.
Ordered execution: 1. Aktiven Hang mit langen Beinen und ruhigem Becken einnehmen.
2. Beine kontrolliert nach vorn heben.
3. Beine langsam senken und den Griff neu ordnen.
Finish and reset: Beine langsam absenken, Hang neu stabilisieren und erst danach entspannen.
Breathing cue: Ausatmen beim Heben, ruhig einatmen beim Absenken.
Tempo cue: Nur so weit heben, wie kein Schwung und kein Schulterverlust entsteht.
Coaching cues: Rippen ruhig; Beine langsam
Quality criteria: Beine bleiben möglichst lang, ohne dass der Oberkörper pendelt oder die Schulter hochzieht.
Common mistakes and corrections: Die Schultern ziehen hoch und der Körper pendelt. → Aktiven Hang neu aufbauen und die Wiederholung früher beenden.
Safety notes: Nur für Personen mit sicherem Hang; direkte Aufsicht und freier Sturzbereich sind Pflicht.
Prerequisites: Sicherer aktiver Hang und kontrolliertes Knieheben.
Fallback: Hanging Knee Raise.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hanging Straight-Leg Raise
Summary: From an active hang, lift straight legs only as far as the shoulders and trunk stay controlled.
Purpose: Develops trunk tension and hip control under the load of an active hang.
Setup: Use an inspected bar, a forgiving landing surface and a fully clear swing zone.
Starting position: Active hang with long legs while ribs and pelvis stay controlled.
Ordered execution: 1. Take an active hang with long legs and a quiet pelvis.
2. Lift the legs forward under control.
3. Lower the legs slowly and reset the grip.
Finish and reset: Lower the legs slowly, stabilise the hang and only then relax.
Breathing cue: Exhale while lifting and inhale calmly while lowering.
Tempo cue: Lift only as far as there is no swing or loss of shoulder control.
Coaching cues: Keep the ribs quiet; Move slowly
Quality criteria: Legs stay long without the trunk swinging or shoulders shrugging.
Common mistakes and corrections: The shoulders shrug and the body swings. → Rebuild the active hang and finish the repetition earlier.
Safety notes: Only for athletes with a secure hang; direct supervision and a clear fall zone are required.
Prerequisites: Secure active hang and controlled knee raise.
Fallback: Hanging Knee Raise.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/hip-flexor-stretch-v1.webp','4d453d43941ebadce497530d909d0b923c8047b2e70289db38702619c1ec2303',2172,724,'hip-flexor-stretch','Hip Flexor Stretch',8,'406bdeded5cd2bee5324793ceb817d64cc1af8fd94af38bbb3973ce610ce14d0','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f8de2b44-454d-4c99-83ec-2f313ff39627

Category and type: cooldown; recovery

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Hüftbeuger Stretch
Summary: Cooldown-, Mobility- oder Regenerationsübung.
Purpose: Senkt das Tempo und unterstützt ruhige Atmung und Beweglichkeit nach der Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Gehe auf der Matte in den Halbkniestand mit einem Fuß vor dir.
2. Halte den Oberkörper aufrecht und verlagere das Becken leicht nach vorn, bis die vordere Hüfte des hinteren Beins sanft zieht.
3. Nimm das Becken zurück und wechsle die Seite.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hip Flexor Stretch
Summary: Cooldown, mobility or recovery drill.
Purpose: Reduces effort and supports calm breathing and mobility after training.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Half kneel on the mat with one foot in front.
2. Stay upright and shift the pelvis slightly forward until the front of the trailing hip stretches gently.
3. Shift back and switch sides.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/hip-circles-v1.webp','3c0dfeb72d97b5e15339f181ffb551775fb148f51d7a3bcc64affd51faf3a476',2172,724,'hip-circles','Hip Circles',6,'9e28b8dcb2b2c6ccfd3c729a2bbcec55b7d97fb1f5e70fc47d9ee40e40351308','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 36fd010f-9eac-49f8-8b18-37954a5816a0

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Hüfte / Hips

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Hüftkreisen
Summary: Mobilitätsübung zur Bewegungsvorbereitung.
Purpose: Bereitet Gelenke kontrolliert auf die Bewegungen der Einheit vor.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stehe stabil mit entspannten Knien und den Händen an den Hüften.
2. Beschreibe mit dem Becken einen kleinen Kreis, beide Füße bleiben am Boden.
3. Wechsle die Richtung und kehre zur Mitte zurück.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hip Circles
Summary: Mobility drill for movement preparation.
Purpose: Prepares joints in a controlled way for the session movements.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand steadily with soft knees and hands on hips.
2. Draw a small circle with the pelvis while keeping both feet grounded.
3. Change direction and return to centre.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/cone-change-direction-v1.webp','315b805be62f2cd0746244d58689aa96db34adcbadf589f7ff50d027a2f939ed',2172,724,'cone-change-direction','Cone Change of Direction',10,'ae70e6573b4b10f0229b22eb06f8649db567e5f2796080e08b71fbef15da59b7','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 390c00f9-1ea1-4592-95ff-d7aad82bd105

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 10; supervision increased.

Impact and coordination: moderate; complex.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 1)

Primary and secondary body regions: primary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Agilität / Richtungswechsel / Agility

German exercise reference
Name: Hütchen Richtungswechsel
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Laufe kontrolliert auf das Hütchen zu.
2. Bremse mit kurzen Schritten und lenke um das Hütchen in die freie Bahn.
3. Beschleunige gleichmäßig in der neuen Richtung.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Cone Change of Direction
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Run towards the cone at a controlled pace.
2. Slow down with short steps and turn around the cone into the clear lane.
3. Accelerate smoothly in the new direction.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/cone-slalom-run-v1.webp','6f158ae6fe4c629e9ab8d8ed0c3931f4147303e5464419d1b39f4142ac7a2003',2149,732,'cone-slalom-run','Cone Slalom Run',8,'c85aad001cd75fba47cd9365cd37dc07ade216eaabd13610224a718a91210745','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: dc665821-b625-486c-8ad9-5fc7c17d755e

Category and type: running; endurance

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Hütchen-Slalomlauf
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Hütchen-Slalomlauf: Blicke zur nächsten freien Lücke, lenke mit kleinen Schritten und schneide keine Kurve eng ab.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Blicke zur nächsten freien Lücke, lenke mit kleinen Schritten und schneide keine Kurve eng ab. RPE 3–5/10: kontrolliertes Tempo; genügend Abstand zwischen Hütchen und Läufern.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 3–5/10: kontrolliertes Tempo; genügend Abstand zwischen Hütchen und Läufern. Blicke zur nächsten freien Lücke, lenke mit kleinen Schritten und schneide keine Kurve eng ab.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Blicke zur nächsten freien Lücke, lenke mit kleinen Schritten und schneide keine Kurve eng ab. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Blicke zur nächsten freien Lücke, lenke mit kleinen Schritten und schneide keine Kurve eng ab. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: technique; Intensität: RPE 3–5/10: kontrolliertes Tempo; genügend Abstand zwischen Hütchen und Läufern.; Technikfokus: Blicke zur nächsten freien Lücke, lenke mit kleinen Schritten und schneide keine Kurve eng ab.

English exercise reference
Name: Cone Slalom Run
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Cone Slalom Run: Look to the next open gap, steer with small steps and do not cut turns tightly.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Look to the next open gap, steer with small steps and do not cut turns tightly. RPE 3–5/10: controlled pace; leave enough space between cones and runners.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 3–5/10: controlled pace; leave enough space between cones and runners. Look to the next open gap, steer with small steps and do not cut turns tightly.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Look to the next open gap, steer with small steps and do not cut turns tightly. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Look to the next open gap, steer with small steps and do not cut turns tightly. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: technique; intensity: RPE 3–5/10: controlled pace; leave enough space between cones and runners.; technique focus: Look to the next open gap, steer with small steps and do not cut turns tightly.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/club-inverse-wall-v1.webp','715b2f1201719de9716339867e38f37bcb9102e3ee17c70d4a5388470ec7d32c',2172,724,'club-inverse-wall','Inverse Wand – OCRFRA',16,'ee1eef069443b80216213de71148b1e3272e483020378846520eba02beae3df8','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 66a30e32-c724-4ee3-828b-9ea5f73206aa

Category and type: ocr-skill; obstacle

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: high; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body, primary: Schultern / Shoulders, secondary: Core / Core

Movement patterns: Klettern / Climb, Landen / Land, Ziehen / Pull

German exercise reference
Name: Inverse Wand – OCRFRA
Summary: Übe die umgekehrte Wandpassage mit klarer Einstieg-, Ausstieg- und Fallschutzregel.
Purpose: Schult kontrollierte inverse Wandübergänge.
Setup: Fallschutz, Ein-/Ausstieg und Trainerposition festlegen.
Starting position: Seitlich warten und Kontaktpunkte prüfen.
Ordered execution: 1. Prüfe im Stand auf der Matte den Überhang der inversen Wand, deren Oberkante zur Einstiegsseite geneigt ist.
2. Verlagere das Gewicht langsam über Hände und Füße zur Oberkante der überhängenden Wand, sichere den Überstieg unter Aufsicht.
3. Steige auf der anderen Seite kontrolliert zur Matte ab und gehe seitlich aus dem Bereich.
Finish and reset: Stabil landen und nicht rückwärts abspringen.
Breathing cue: Bei der Gewichtsverlagerung ausatmen.
Tempo cue: Langsam, ein Kontaktpunkt nach dem anderen.
Coaching cues: Sicht- und Stoppzeichen beachten; Seitlich aussteigen
Quality criteria: Kontaktpunkte, Sicht und Abstieg bleiben kontrolliert.
Common mistakes and corrections: Der Abstieg erfolgt rückwärts oder ohne freie Landefläche. → Abbruch, Sichtlinie herstellen und seitlich über die markierte Zone absteigen.
Safety notes: Nur freigegebene Höhe und direkte Aufsicht.
Prerequisites: Wand-Step-over und sicherer Abstieg.
Fallback: Niedrige Wand mit Handhilfe.
Additional structured coaching: Obstacle configuration: Geprüfte inverse Wand, Fallschutz, direkter Trainerblick und freie Landefläche.; approach: Nur nach Einweisung seitlich warten und Einstiegs-/Ausstiegsrichtung bestätigen.; execution: Kontaktpunkte einzeln setzen, Gewicht kontrolliert verlagern und Sicht-/Stoppzeichen beachten.; exit: Mit beiden Füßen stabil landen, seitlich aussteigen und die Wand nicht rückwärts verlassen.

English exercise reference
Name: Inverse Wall – OCRFRA
Summary: Practise the inverse wall passage with clear entry, exit and fall-protection rules.
Purpose: Trains controlled inverse wall passages.
Setup: Define fall protection, entry/exit and coach position.
Starting position: Wait to the side and check contact points.
Ordered execution: 1. From the mat inspect the overhanging wall in side view, its top edge projecting towards the approaching athlete.
2. Transfer weight slowly through hands and feet to the upper lip of the overhanging panel and negotiate the top under supervision.
3. Descend under control onto the far mat and exit sideways.
Finish and reset: Land stable and never reverse-jump.
Breathing cue: Exhale during weight transfer.
Tempo cue: Slowly, one contact at a time.
Coaching cues: Follow sight and stop signals; Exit to the side
Quality criteria: Contact points, sight line and dismount stay controlled.
Common mistakes and corrections: The dismount is backward or the landing area is not clear. → Stop, restore the sight line and dismount to the side through the marked zone.
Safety notes: Use only approved height under direct supervision.
Prerequisites: Wall step-over and safe dismount.
Fallback: Low wall with hand support.
Additional structured coaching: Obstacle configuration: Inspected inverse wall, fall protection, direct coach view and clear landing area.; approach: Wait to the side after briefing and confirm entry and exit direction.; execution: Use contact points one at a time, shift weight under control and follow stop signals.; exit: Land on both feet, exit to the side and never reverse-jump from the wall.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/club-irish-table-v1.webp','38a302c564715e2a320dc92ba6f618eec1c9d8775fc977dd837eeb6d54300c4c',2172,724,'club-irish-table','Irish Table – OCRFRA',14,'5f70ce0a41e4e83637487b9383fbf40cd8dc2e9fb99f04c946d91266636f44f0','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e7e7bcd4-2c8e-4cbe-8624-cc12243c4cc8

Category and type: ocr-skill; obstacle

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: moderate; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Unterarme / Grip / Forearms / Grip, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace, Klettern / Climb

German exercise reference
Name: Irish Table – OCRFRA
Summary: Übe das kontrollierte Übersteigen eines freigegebenen Irish Table mit klarer Anlauf-, Warte- und Ausstiegszone.
Purpose: Übt einen kontrollierten Club-Obstacle-Übergang.
Setup: Freigegebener Table mit Matten und markierten Zonen.
Starting position: Warte hinter der Linie und prüfe den Einstieg.
Ordered execution: 1. Prüfe die Matten auf beiden Seiten des waagerechten stabilen Tischhindernisses und warte seitlich.
2. Stütze beide Hände auf der flachen Tischplatte ab und steige ohne Anlauf kontrolliert über die waagerechte Fläche.
3. Steige auf der anderen Seite zur Matte ab und verlasse die Bahn seitlich.
Finish and reset: Stabil landen und seitlich aussteigen.
Breathing cue: Ruhig ausatmen beim Übersteigen.
Tempo cue: Schritt für Schritt, kein Sprung.
Coaching cues: Kontakt vor Tempo; Seitlich aussteigen
Quality criteria: Kontaktpunkte bleiben kontrolliert und der Ausstieg ist stabil.
Common mistakes and corrections: Der Table wird mit Schwung oder ohne freie Landefläche angegangen. → Zur Wartezone zurückkehren und Schrittfolge mit Trainerfreigabe wiederholen.
Safety notes: Nur Vereinsfreigabe, sichere Höhe und freie Landefläche.
Prerequisites: Step-over sicher beherrschen.
Fallback: Niedrige Bank.
Additional structured coaching: Obstacle configuration: Freigegebener Irish Table, Matten/Fallschutz, markierte Warte- und Ausstiegszone.; approach: Aus der Wartezone gehend an die markierte Einstiegsseite kommen und Aufbau prüfen.; execution: Hände oder vorgesehenen Griff setzen, Gewicht kontrolliert verlagern und den Tisch Schritt für Schritt übersteigen.; exit: Beidbeinig stabil landen, seitlich aussteigen und Station vollständig freigeben.

English exercise reference
Name: Irish Table – OCRFRA
Summary: Practise stepping over an approved Irish table with clear approach, waiting and exit zones.
Purpose: Practises a controlled club obstacle transition.
Setup: Approved table with mats and marked zones.
Starting position: Wait behind the line and inspect the entry.
Ordered execution: 1. Check mats on both sides of the raised horizontal flat tabletop obstacle and wait beside it.
2. Support yourself with both hands on the horizontal tabletop and carefully step across the flat top without a run-up.
3. Step down onto the mat on the far side and clear the lane sideways.
Finish and reset: Land stable and exit to the side.
Breathing cue: Exhale calmly while stepping over.
Tempo cue: One step at a time, no jumping.
Coaching cues: Contact before speed; Exit to the side
Quality criteria: Contact points stay controlled and the exit is stable.
Common mistakes and corrections: The table is approached with momentum or without a clear landing area. → Return to the waiting zone and repeat the steps after coach clearance.
Safety notes: Use only after club approval with safe height and clear landing.
Prerequisites: Master a safe step-over.
Fallback: Low bench.
Additional structured coaching: Obstacle configuration: Approved Irish table, mats/fall protection and marked waiting and exit zones.; approach: Walk from the waiting zone to the marked entry side and inspect the setup.; execution: Use the designated handhold, shift weight under control and step over one action at a time.; exit: Land stable on both feet, move aside and fully clear the station.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/cadence-run-v1.webp','553a2e3312a81452f4e6bc0850f863e8400dc267468efd3107e0e10eac47d9a0',2172,724,'cadence-run','Cadence Run',12,'92945b02293c3172d512650d992f735e150831ad756a571b0ef672613187e6d9','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 44c04ad8-a844-4ea2-8215-43103b1dd343

Category and type: running; endurance

Difficulty and safety context: beginner; risk low; minimum age 12; supervision normal.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Kadenzlauf
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Kadenzlauf: Nutze einen kurzen Zeitabschnitt zum Zählen und verkürze bei höherer Frequenz den Schritt.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Nutze einen kurzen Zeitabschnitt zum Zählen und verkürze bei höherer Frequenz den Schritt. RPE 3–5/10: komfortables Lauftempo; ändere die Schrittfrequenz nur leicht.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 3–5/10: komfortables Lauftempo; ändere die Schrittfrequenz nur leicht. Nutze einen kurzen Zeitabschnitt zum Zählen und verkürze bei höherer Frequenz den Schritt.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Nutze einen kurzen Zeitabschnitt zum Zählen und verkürze bei höherer Frequenz den Schritt. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Nutze einen kurzen Zeitabschnitt zum Zählen und verkürze bei höherer Frequenz den Schritt. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: technique; Intensität: RPE 3–5/10: komfortables Lauftempo; ändere die Schrittfrequenz nur leicht.; Technikfokus: Nutze einen kurzen Zeitabschnitt zum Zählen und verkürze bei höherer Frequenz den Schritt.

English exercise reference
Name: Cadence Run
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Cadence Run: Count for a short timed segment and shorten the stride when cadence rises.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Count for a short timed segment and shorten the stride when cadence rises. RPE 3–5/10: comfortable running effort; adjust cadence only slightly.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 3–5/10: comfortable running effort; adjust cadence only slightly. Count for a short timed segment and shorten the stride when cadence rises.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Count for a short timed segment and shorten the stride when cadence rises. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Count for a short timed segment and shorten the stride when cadence rises. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: technique; intensity: RPE 3–5/10: comfortable running effort; adjust cadence only slightly.; technique focus: Count for a short timed segment and shorten the stride when cadence rises.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/knee-pushup-v1.webp','f6630fe2b24966ceaa18760968bdf10a8a8d05476193ac8b97f5f18e26cdb3ba',2172,724,'knee-pushup','Knee Push-up',8,'b0d0a34575fb9cd479b76d4278be1de7859d75477af26cd609fe151f5287c360','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5a032176-0def-4a3e-b041-0c0112f4e6ee

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Drücken / Push

German exercise reference
Name: Knie-Liegestütz
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stütze Hände und Knie auf der Matte auf und bilde von Kopf bis Knie eine Linie.
2. Beuge die Arme und senke den Brustkorb mit dem Becken gemeinsam ab.
3. Drücke dich über beide Hände zurück in den Kniestütz.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Knee Push-up
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Support yourself on hands and knees on the mat with head, hips and knees aligned.
2. Bend the elbows and lower the chest and hips together.
3. Push through both hands to return to the kneeling plank.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/cooperative-cone-collect-v1.webp','9a1b290f1665c4f2156fee2965295fa64675ad892b02e5f41e788d8b2f5f1ef7',2172,724,'cooperative-cone-collect','Cooperative Cone Collect',6,'86f29310d88f061e9d7aa505558d6ca07d127560daf6f778e73faf667a74a575','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 6560e4aa-cf42-4b18-ad03-3578ae3261a4

Category and type: warmup; game

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 6)

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Waden / Calves

Movement patterns: Agilität / Richtungswechsel / Agility, Laufen / Run

German exercise reference
Name: Kooperatives Hütchensammeln
Summary: Ein Team sammelt Hütchen nacheinander über getrennte Laufwege und löst die Aufgabe gemeinsam ohne Wettlauf.
Purpose: Verbindet lockere Fortbewegung, Orientierung und Teamabsprachen in einer kooperativen Aufgabe.
Setup: Stelle sechs Hütchen in eine Sammelzone und markiere zwei getrennte, hindernisfreie Laufwege mit je einer Ablagezone.
Starting position: Die Gruppe steht hinter der Startlinie; pro Laufweg startet höchstens eine Person und die nächste wartet auf freie Bahn.
Ordered execution: 1. Prüft freie, getrennte Laufwege und verteilt die Startreihenfolge.
2. Geht oder lauft kontrolliert zu einem Hütchen und legt es in der Teamzone ab.
3. Geht auf dem eigenen Weg zurück und startet erst, wenn die Bahn frei ist.
Finish and reset: Nach jeder Runde Hütchen sicher in die Teamablage legen, zurückgehen und den nächsten Start freigeben.
Breathing cue: Atmet gleichmäßig; niemand muss sprinten oder die Luft anhalten.
Tempo cue: Lauft oder geht in kontrolliertem Tempo, wendet mit mehreren kleinen Schritten und kehrt gehend zurück.
Coaching cues: Weg frei? Dann starten; Gemeinsam ans Ziel
Quality criteria: Alle Hütchen werden ohne Kollision gesammelt, die Wege bleiben frei und das Team beendet die Aufgabe gemeinsam.
Common mistakes and corrections: Zwei Personen laufen gleichzeitig in dieselbe Bahn. → Startreihenfolge neu festlegen und erst bei freier Bahn losgehen.; Das Hütchen wird geworfen oder die Wendung erfolgt abrupt. → Hütchen ablegen und die Richtung mit mehreren kleinen Schritten wechseln.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Laufwege kreuzen sich nicht; keine Hütchen werfen; bei Zusammenstoßgefahr sofort stoppen und neu ordnen.
Prerequisites: Auf ein Start-/Stoppsignal reagieren und einen freien Laufweg erkennen können.
Fallback: Hütchen in getrennten Gehwegen einzeln einsammeln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Cooperative Cone Collect
Summary: A team collects cones one at a time along separate lanes and completes the task together without racing.
Purpose: Combines easy locomotion, orientation and team communication in a cooperative task.
Setup: Place six cones in a collection area and mark two separate, obstacle-free lanes with one drop-off area each.
Starting position: The group waits behind the start line; at most one person uses each lane and the next person waits until it is clear.
Ordered execution: 1. Check that the lanes are clear and separate, then agree on the start order.
2. Walk or jog under control to one cone and place it in the team area.
3. Return in your own lane and start again only when it is clear.
Finish and reset: After each turn, place the cone safely in the team area, walk back and release the next start.
Breathing cue: Breathe steadily; nobody needs to sprint or hold their breath.
Tempo cue: Move at a controlled jog or walk, turn with several small steps and walk back.
Coaching cues: Lane clear? Then go; Finish as a team
Quality criteria: All cones are collected without collision, lanes stay clear and the team completes the task together.
Common mistakes and corrections: Two people enter the same lane at once. → Reset the order and move only when the lane is clear.; A cone is thrown or the turn is abrupt. → Place the cone down and turn with several small steps.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Lanes must not cross; never throw cones; stop and reset if there is a collision risk.
Prerequisites: Able to respond to a start/stop signal and identify a clear lane.
Fallback: Collect cones one at a time by walking in separated lanes.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/agility-ladder-inout-v1.webp','30b90b8df04dd2bba8a1a48b6c9aad8111f35589ee6f5a4dc9ee2a015fae9a8d',2172,724,'agility-ladder-inout','Agility Ladder In-Out',8,'ae909a92966be0a719137344b8a6a36cfe83b51074f703381af7b3f26ddbdf96','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a8e2f303-6022-461f-bd53-ed7fea0824b5

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: moderate; complex.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Koordinationsleiter / Agility Ladder (quantity 1)

Primary and secondary body regions: primary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Agilität / Richtungswechsel / Agility

German exercise reference
Name: Koordinationsleiter In-Out
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stelle dich vor das erste Feld der flach ausgelegten Leiter.
2. Setze nacheinander beide Füße in dasselbe Feld.
3. Setze die Füße rechts und links neben die Leiter und gehe zum nächsten Feld über.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Agility Ladder In-Out
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand before the first square of the flat agility ladder.
2. Step both feet in sequence into the same square.
3. Step out to either side of the ladder and advance to the next square.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/agility-ladder-one-in-v1.webp','a83cbc9486076bf62df0fb8f959b62facf2d7bc15c618994d6d371641b26874a',2172,724,'agility-ladder-one-in','Agility Ladder One-In',8,'7a185cb65d426dea3fc6d56bb0f8512010dc6116f572821868cd9bf36a3b50d0','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 8e66b2a1-f680-4b42-844e-671d14cb65aa

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: moderate; complex.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Koordinationsleiter / Agility Ladder (quantity 1)

Primary and secondary body regions: primary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Agilität / Richtungswechsel / Agility

German exercise reference
Name: Koordinationsleiter One-In
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stelle dich vor das erste Feld der flach ausgelegten Leiter.
2. Setze einen Fuß in das erste Feld und den anderen in das nächste.
3. Gehe mit genau einem Kontakt je Feld weiter und laufe gerade aus der Leiter.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Agility Ladder One-In
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand before the first square of the flat agility ladder.
2. Step one foot into the first square and the other into the next.
3. Continue with one step per square and exit straight ahead.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/short-intervals-v1.webp','4f2c62ac4f5328db709f4ad9ccad6eebc0189d33cf0f40f589bcfa55936bbe87',2172,724,'short-intervals','Short Run Intervals',12,'c6859ae126e72082ad5078d6b0ef4a201a5fd52934213e18e12f1c113c91b29a','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 76c8e989-439b-4394-84f2-b8224dfde2a1

Category and type: running; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Kurze Laufintervalle
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Kurze Laufintervalle: Nutze 10–30 Sekunden oder 60–150 m; brich die Serie ab, wenn Tempo oder Haltung deutlich zerfallen.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Nutze 10–30 Sekunden oder 60–150 m; brich die Serie ab, wenn Tempo oder Haltung deutlich zerfallen. RPE 6–8/10: kurze zügige Abschnitte; erhole dich vollständig genug für gleichmäßige Wiederholungen.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 6–8/10: kurze zügige Abschnitte; erhole dich vollständig genug für gleichmäßige Wiederholungen. Nutze 10–30 Sekunden oder 60–150 m; brich die Serie ab, wenn Tempo oder Haltung deutlich zerfallen.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Nutze 10–30 Sekunden oder 60–150 m; brich die Serie ab, wenn Tempo oder Haltung deutlich zerfallen. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Nutze 10–30 Sekunden oder 60–150 m; brich die Serie ab, wenn Tempo oder Haltung deutlich zerfallen. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: interval; Intensität: RPE 6–8/10: kurze zügige Abschnitte; erhole dich vollständig genug für gleichmäßige Wiederholungen.; Technikfokus: Nutze 10–30 Sekunden oder 60–150 m; brich die Serie ab, wenn Tempo oder Haltung deutlich zerfallen.

English exercise reference
Name: Short Run Intervals
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Short Run Intervals: Use 10–30 seconds or 60–150 m; end the set if pace or posture clearly breaks down.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Use 10–30 seconds or 60–150 m; end the set if pace or posture clearly breaks down. RPE 6–8/10: short brisk efforts; recover enough to keep repetitions even.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 6–8/10: short brisk efforts; recover enough to keep repetitions even. Use 10–30 seconds or 60–150 m; end the set if pace or posture clearly breaks down.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Use 10–30 seconds or 60–150 m; end the set if pace or posture clearly breaks down. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Use 10–30 seconds or 60–150 m; end the set if pace or posture clearly breaks down. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: interval; intensity: RPE 6–8/10: short brisk efforts; recover enough to keep repetitions even.; technique focus: Use 10–30 seconds or 60–150 m; end the set if pace or posture clearly breaks down.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/body-row-v1.webp','f2b236e84a1660558f82115252ffaf46a28cc08c4eb3f7e5ba669ca494155cb7',2172,724,'body-row','Inverted Row',12,'186b9c5500b1fde769fe956d6acb97a0fe4b2714be3365c3d0a91e7231f459d5','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: e23b9893-5817-4149-938a-ee79e4fe9f31

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Ziehen / Pull

German exercise reference
Name: Körperrudern
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Fasse beide geprüften Ringe und lehne dich mit festen Füßen und langen Armen leicht zurück.
2. Ziehe die Ringe an die Rippen und halte den Körper in einer Linie.
3. Strecke die Arme langsam und richte dich vor dem Loslassen auf.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Inverted Row
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Grip both checked rings and lean back slightly with feet planted and arms long.
2. Draw the rings to the ribs with the body in a straight line.
3. Extend the arms slowly and stand upright before releasing.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/long-intervals-v1.webp','d5dca3583be75af5c053e8511e860c842fde46ea362604e3de21e2a4b7e9c021',2191,718,'long-intervals','Long Run Intervals',14,'1344fc691cdeb083f22356fef263238773d869591d9e5b89a36ee1f0dc95a503','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1d1dabcd-b046-4a6b-a87c-14674608602e

Category and type: running; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Lange Laufintervalle
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Lange Laufintervalle: Arbeite etwa 2–5 Minuten und trabe oder gehe 1–3 Minuten; halte die Wiederholungen gleichmäßig.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Arbeite etwa 2–5 Minuten und trabe oder gehe 1–3 Minuten; halte die Wiederholungen gleichmäßig. RPE 5–7/10: längere kontrollierte Abschnitte, deutlich unter maximalem Tempo.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 5–7/10: längere kontrollierte Abschnitte, deutlich unter maximalem Tempo. Arbeite etwa 2–5 Minuten und trabe oder gehe 1–3 Minuten; halte die Wiederholungen gleichmäßig.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Arbeite etwa 2–5 Minuten und trabe oder gehe 1–3 Minuten; halte die Wiederholungen gleichmäßig. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Arbeite etwa 2–5 Minuten und trabe oder gehe 1–3 Minuten; halte die Wiederholungen gleichmäßig. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: interval; Intensität: RPE 5–7/10: längere kontrollierte Abschnitte, deutlich unter maximalem Tempo.; Technikfokus: Arbeite etwa 2–5 Minuten und trabe oder gehe 1–3 Minuten; halte die Wiederholungen gleichmäßig.

English exercise reference
Name: Long Run Intervals
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Long Run Intervals: Work for about 2–5 minutes and jog or walk for 1–3 minutes; keep repetitions even.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Work for about 2–5 minutes and jog or walk for 1–3 minutes; keep repetitions even. RPE 5–7/10: longer controlled efforts, well below maximum pace.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 5–7/10: longer controlled efforts, well below maximum pace. Work for about 2–5 minutes and jog or walk for 1–3 minutes; keep repetitions even.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Work for about 2–5 minutes and jog or walk for 1–3 minutes; keep repetitions even. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Work for about 2–5 minutes and jog or walk for 1–3 minutes; keep repetitions even. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: interval; intensity: RPE 5–7/10: longer controlled efforts, well below maximum pace.; technique focus: Work for about 2–5 minutes and jog or walk for 1–3 minutes; keep repetitions even.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/game-carry-collect-v1.webp','c559991738abb25b48d3af7577c177c90e60835de27ea13dea07cf673bc7d3f8',2172,724,'game-carry-collect','Carry Collect',16,'b75b316331767f91bb176ee11b34e340569e905b8b7b1c7b37c807a8a57825d4','adult_man',4,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 4 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1c4b6d3f-7584-4653-86d3-56367dc10ab9

Category and type: carry-lift; game

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision increased.

Impact and coordination: low; moderate.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Tragen / Carry, Gehen / Walk

German exercise reference
Name: Lasten-Sammellauf
Summary: Erwachsenen-Teamspiel: Leichte, sichere Transportobjekte werden kontrolliert aus einem Depot gesammelt.
Purpose: Erwachsenen-Teamspiel: Leichte, sichere Transportobjekte werden kontrolliert aus einem Depot gesammelt.
Setup: Spielfläche, Start-/Wartezonen und Bewegungsrichtung klar markieren. Regeln und Stoppsignal vor dem Start demonstrieren.
Starting position: Alle starten hinter der Markierung mit freiem Blick auf den eigenen Bewegungsweg und warten auf das Signal.
Ordered execution: 1. Ziel, Spielfeld, Rollen und Stoppsignal kurz erklären; eine Proberunde ohne Zeitdruck durchführen.
2. Pro Weg wird ein freigegebenes Objekt sicher aufgenommen, getragen und vollständig in der Teamzone abgelegt. Kein Werfen, keine instabilen Lasten und kein Überholen im engen Tragekorridor.
3. Während der Runde Abstände halten, Rollen fair wechseln und nur freigegebene Wege bzw. Stationen benutzen.
4. Auf Stoppsignal vollständig anhalten, Ergebnis ohne Ausscheiden auswerten und für die nächste Runde sicher zurücksetzen.
Finish and reset: Auf Stoppsignal Bewegung kontrolliert beenden, Material zurücklegen und die Fläche für die nächste Runde ordnen.
Breathing cue: Gleichmäßig weiteratmen; Intensität so wählen, dass kurze Anweisungen verstanden werden.
Tempo cue: Saubere Wege und Regeln vor Geschwindigkeit; nach jedem Signal erst orientieren, dann beschleunigen.
Coaching cues: Erst schauen, dann bewegen; Fair wechseln und Abstand halten; Sauber vor schnell
Quality criteria: Regeln werden verstanden, Abstände bleiben erhalten und Aufgaben werden technisch kontrolliert statt hektisch ausgeführt.
Common mistakes and corrections: Das Spiel wird zum Sprint und Abstände gehen verloren. → Tempo reduzieren, Laufwege verbreitern und die Runde erst nach sicherer Neuordnung starten.; Einzelne Personen dominieren Rollen oder Entscheidungen. → Rollen nach jeder Runde verbindlich wechseln und Erfolg als Teamziel definieren.
Safety notes: Nur freigegebene Stationen nutzen, Abstände konsequent einhalten und bei Griff-/OCR-Aufgaben immer nur die erlaubte Personenzahl starten lassen.
Prerequisites: Stoppsignal und Spielfeldgrenzen verstehen; benötigte Grundbewegungen schmerzfrei ausführen können.
Fallback: Gleiche Spielidee ohne Zeitdruck als Geh-/Markierungsaufgabe mit vereinfachter Regel durchführen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Carry Collect
Summary: Adult team game: lightweight approved carry objects are collected under control from a depot.
Purpose: Adult team game: lightweight approved carry objects are collected under control from a depot.
Setup: Clearly mark the play area, start/wait zones and direction of travel. Demonstrate the rules and stop signal before starting.
Starting position: Everyone starts behind the marker with a clear view of their movement path and waits for the signal.
Ordered execution: 1. Explain the goal, area, roles and stop signal; run one untimed practice round.
2. Carry one approved object per trip, lift it safely and place it fully inside the team zone. No throwing, unstable loads or overtaking in narrow carry lanes.
3. During the round maintain spacing, rotate roles fairly and use approved routes/stations only.
4. Stop fully on the signal, review the result without elimination and reset safely for the next round.
Finish and reset: On the stop signal, finish under control, return equipment and reset the area for the next round.
Breathing cue: Keep breathing steadily; choose an intensity that still allows short instructions to be understood.
Tempo cue: Clean routes and rules before speed; orient first after each signal, then accelerate.
Coaching cues: Look first, then move; Rotate fairly and keep spacing; Quality before speed
Quality criteria: Rules are understood, spacing is maintained and tasks are performed with control rather than rushing.
Common mistakes and corrections: The game turns into a sprint and spacing is lost. → Reduce pace, widen routes and restart only after the area is safely reset.; Individual players dominate roles or decisions. → Rotate roles after every round and define success as a team outcome.
Safety notes: Use approved stations only, maintain spacing and allow only the approved number of people onto grip/OCR tasks.
Prerequisites: Understand the stop signal and play-area boundaries; be able to perform the required basic movements pain-free.
Fallback: Use the same game idea without time pressure as a walking/marker task with simplified rules.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/lat-stretch-v1.webp','f2f67612f848c95db2ed990b4f8a517cc423d178fed4fe4ec0a5ff5986e4a228',2172,724,'lat-stretch','Lat Stretch',8,'5c11623c7312c90d3e294b0b682055bc3c949304aadc3e33dda0e2f225db34e0','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: dbc7a7c2-5bdb-4c87-9d9a-352242b82259

Category and type: cooldown; recovery

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Lat Stretch
Summary: Cooldown-, Mobility- oder Regenerationsübung.
Purpose: Senkt das Tempo und unterstützt ruhige Atmung und Beweglichkeit nach der Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stehe aufrecht und hebe einen Arm bequem über den Kopf.
2. Neige den Oberkörper sanft zur Gegenseite und strecke die Flanke lang.
3. Kehre zur Mitte zurück und senke den Arm vor dem Seitenwechsel.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Lat Stretch
Summary: Cooldown, mobility or recovery drill.
Purpose: Reduces effort and supports calm breathing and mobility after training.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand tall and reach one arm comfortably overhead.
2. Lean gently to the other side to lengthen the side of the torso.
3. Return to centre and lower the arm before switching sides.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/running-butt-kicks-v1.webp','d1559d7e91ec3713362a9be02b63b7e241eaab91aaaa942c1d5b439f3fe49a77',2172,724,'running-butt-kicks','Running ABC Butt Kicks',8,'3ba1ebf68fc959eea0ee523bbb9eac507a2c5bd1dc5dd6acbea2ed4fad680a5e','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d4b86cb7-231d-4b97-ba75-955d5a06a788

Category and type: running; endurance

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Lauf-ABC Anfersen
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Lauf-ABC Anfersen: Lass die Ferse locker nach hinten schwingen und führe das Knie wieder nach vorn.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Lass die Ferse locker nach hinten schwingen und führe das Knie wieder nach vorn. RPE 2–5/10: kurze lockere Abschnitte, keine erzwungene Fersenhöhe.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 2–5/10: kurze lockere Abschnitte, keine erzwungene Fersenhöhe. Lass die Ferse locker nach hinten schwingen und führe das Knie wieder nach vorn.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Lass die Ferse locker nach hinten schwingen und führe das Knie wieder nach vorn. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Lass die Ferse locker nach hinten schwingen und führe das Knie wieder nach vorn. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: technique; Intensität: RPE 2–5/10: kurze lockere Abschnitte, keine erzwungene Fersenhöhe.; Technikfokus: Lass die Ferse locker nach hinten schwingen und führe das Knie wieder nach vorn.

English exercise reference
Name: Running ABC Butt Kicks
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Running ABC Butt Kicks: Let the heel swing loosely back and then drive the knee forward again.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Let the heel swing loosely back and then drive the knee forward again. RPE 2–5/10: short relaxed bouts; do not force heel height.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 2–5/10: short relaxed bouts; do not force heel height. Let the heel swing loosely back and then drive the knee forward again.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Let the heel swing loosely back and then drive the knee forward again. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Let the heel swing loosely back and then drive the knee forward again. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: technique; intensity: RPE 2–5/10: short relaxed bouts; do not force heel height.; technique focus: Let the heel swing loosely back and then drive the knee forward again.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/run-obstacle-transition-v1.webp','8d63a3adc00f3474f42d8b5cac90196b2ba7e99fc3d9d6a82286bb308e0ebb64',2149,732,'run-obstacle-transition','Run-to-Obstacle Transition',12,'efbdac95b019d832fb4a0f3ab78657641e76532ffc4009aaf8c16e1e1916974a','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 448fbdd1-753d-4dba-8942-06b10074f347

Category and type: running; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Lauf-Hindernis-Übergang
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Lauf-Hindernis-Übergang: Markiere Brems- und Wartezone; erst starten, wenn das Hindernis frei und freigegeben ist.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Markiere Brems- und Wartezone; erst starten, wenn das Hindernis frei und freigegeben ist. RPE 3–6/10: laufe den Anlauf kontrolliert und gehe vor dem Hindernis in eine sichere Arbeitsgeschwindigkeit.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 3–6/10: laufe den Anlauf kontrolliert und gehe vor dem Hindernis in eine sichere Arbeitsgeschwindigkeit. Markiere Brems- und Wartezone; erst starten, wenn das Hindernis frei und freigegeben ist.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Markiere Brems- und Wartezone; erst starten, wenn das Hindernis frei und freigegeben ist. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Markiere Brems- und Wartezone; erst starten, wenn das Hindernis frei und freigegeben ist. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: transition; Intensität: RPE 3–6/10: laufe den Anlauf kontrolliert und gehe vor dem Hindernis in eine sichere Arbeitsgeschwindigkeit.; Technikfokus: Markiere Brems- und Wartezone; erst starten, wenn das Hindernis frei und freigegeben ist.

English exercise reference
Name: Run-to-Obstacle Transition
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Run-to-Obstacle Transition: Mark a braking and waiting zone; start only when the obstacle is clear and approved.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Mark a braking and waiting zone; start only when the obstacle is clear and approved. RPE 3–6/10: approach at a controlled pace and slow to a safe working speed before the obstacle.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 3–6/10: approach at a controlled pace and slow to a safe working speed before the obstacle. Mark a braking and waiting zone; start only when the obstacle is clear and approved.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Mark a braking and waiting zone; start only when the obstacle is clear and approved. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Mark a braking and waiting zone; start only when the obstacle is clear and approved. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: transition; intensity: RPE 3–6/10: approach at a controlled pace and slow to a safe working speed before the obstacle.; technique focus: Mark a braking and waiting zone; start only when the obstacle is clear and approved.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/wall-run-transition-v1.webp','5e3fb271d2b120581afcada6caae9cddc223a48e1a5ffff50227c47267b09eb7',2172,724,'wall-run-transition','Run-to-Wall Transition',14,'89aea8ca7b32af3cfdbb8d148f5852e14167208c544658d4ed8ac6e0288c016c','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2b6d7e43-2083-436e-a0ee-2af7dd5db76a

Category and type: ocr-skill; obstacle

Difficulty and safety context: advanced; risk high; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Klettern / Climb, Laufen / Run

German exercise reference
Name: Lauf-Wand-Übergang
Summary: OCR-spezifische Technik- oder Hindernisübung.
Purpose: Übt eine Hindernisbewegung mit klarer Progression und sicherem Ausstieg.
Setup: Niedrige freigegebene Wand mit weicher Landefläche; Laufspur endet vor Wartezone und Wandbereich.
Starting position: Laufe kontrolliert zur Bremsmarkierung, reduziere Tempo und warte bis die Wand frei ist.
Ordered execution: 1. Laufe kontrolliert zur Bremsmarkierung, reduziere Tempo und warte bis die Wand frei ist.
2. Gehe an die Wand und übersteige sie mit der geübten niedrigen Variante; kein Anlauf direkt in den Sprung.
3. Lande stabil, verlasse die Landefläche und setze den Lauf erst nach dem Ausgangspunkt fort.
Finish and reset: Lande stabil, verlasse die Landefläche und setze den Lauf erst nach dem Ausgangspunkt fort.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Gehe an die Wand und übersteige sie mit der geübten niedrigen Variante; kein Anlauf direkt in den Sprung. Lande stabil, verlasse die Landefläche und setze den Lauf erst nach dem Ausgangspunkt fort.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Direkte Stationsaufsicht ist erforderlich. Anker, Griffpunkte und Fallschutz vor jedem Durchgang prüfen; nur eine Person auf der Station. Absteigen statt abspringen und bei Griffverlust, Schmerzen oder beschädigtem Gerät sofort stoppen.
Prerequisites: Kann auf ebener Strecke abbremsen und eine niedrige Wand sicher übersteigen.
Fallback: Lauf-Bremsübung plus niedriger Step-over als getrennte Aufgaben.
Additional structured coaching: Obstacle configuration: Niedrige freigegebene Wand mit weicher Landefläche; Laufspur endet vor Wartezone und Wandbereich.; approach: Laufe kontrolliert zur Bremsmarkierung, reduziere Tempo und warte bis die Wand frei ist.; execution: Gehe an die Wand und übersteige sie mit der geübten niedrigen Variante; kein Anlauf direkt in den Sprung.; exit: Lande stabil, verlasse die Landefläche und setze den Lauf erst nach dem Ausgangspunkt fort.

English exercise reference
Name: Run-to-Wall Transition
Summary: OCR-specific obstacle or technique drill.
Purpose: Practises an obstacle movement with a clear progression and safe exit.
Setup: Use an approved low wall with soft landing; end the running lane before the waiting and wall zone.
Starting position: Run under control to the braking marker, slow down and wait until the wall is clear.
Ordered execution: 1. Run under control to the braking marker, slow down and wait until the wall is clear.
2. Walk to the wall and step over using the practised low variation; do not sprint into a jump.
3. Land steadily, clear the landing area and resume running only beyond the exit marker.
Finish and reset: Land steadily, clear the landing area and resume running only beyond the exit marker.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Walk to the wall and step over using the practised low variation; do not sprint into a jump. Land steadily, clear the landing area and resume running only beyond the exit marker.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Direct station supervision is required. Check anchors, holds and fall protection before each turn; allow one person on the station. Dismount instead of jumping and stop for grip failure, pain or damaged equipment.
Prerequisites: Can decelerate on level ground and step over a low wall safely.
Fallback: Practise running deceleration and a low step-over as separate tasks.
Additional structured coaching: Obstacle configuration: Use an approved low wall with soft landing; end the running lane before the waiting and wall zone.; approach: Run under control to the braking marker, slow down and wait until the wall is clear.; execution: Walk to the wall and step over using the practised low variation; do not sprint into a jump.; exit: Land steadily, clear the landing area and resume running only beyond the exit marker.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/game-lava-path-builders-v1.webp','0651ae0bdb58e2de071f6417bbca31eca23d6fc40da351659029ca60608e3909',2172,724,'game-lava-path-builders','Lava Path Builders',7,'94ff29f56034a40e09016c5e9d3e0556ea8ab5426e9a49658b898a0b055bf0e4','adult_woman',4,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 4 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1bf84dda-3a77-4bdb-9868-0d47b19711d8

Category and type: balance-agility; game

Difficulty and safety context: beginner; risk low; minimum age 7; supervision normal.

Impact and coordination: moderate; moderate.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Core / Core, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Balancieren / Balance, Gehen / Walk

German exercise reference
Name: Lavaweg-Baumeister
Summary: Kooperations- und Balancespiel: Ein Team überquert eine Zone nur über begrenzte sichere Trittflächen.
Purpose: Kooperations- und Balancespiel: Ein Team überquert eine Zone nur über begrenzte sichere Trittflächen.
Setup: Spielfläche, Start-/Wartezonen und Bewegungsrichtung klar markieren. Regeln und Stoppsignal vor dem Start demonstrieren.
Starting position: Alle starten hinter der Markierung mit freiem Blick auf den eigenen Bewegungsweg und warten auf das Signal.
Ordered execution: 1. Ziel, Spielfeld, Rollen und Stoppsignal kurz erklären; eine Proberunde ohne Zeitdruck durchführen.
2. Das Team legt verfügbare Bodenmarker innerhalb sicherer Reichweite aus und bewegt sie weiter. Kein Weitspringen, Werfen von Markern oder Körperkontakt zum Schieben.
3. Während der Runde Abstände halten, Rollen fair wechseln und nur freigegebene Wege bzw. Stationen benutzen.
4. Auf Stoppsignal vollständig anhalten, Ergebnis ohne Ausscheiden auswerten und für die nächste Runde sicher zurücksetzen.
Finish and reset: Auf Stoppsignal Bewegung kontrolliert beenden, Material zurücklegen und die Fläche für die nächste Runde ordnen.
Breathing cue: Gleichmäßig weiteratmen; Intensität so wählen, dass kurze Anweisungen verstanden werden.
Tempo cue: Saubere Wege und Regeln vor Geschwindigkeit; nach jedem Signal erst orientieren, dann beschleunigen.
Coaching cues: Erst schauen, dann bewegen; Fair wechseln und Abstand halten; Sauber vor schnell
Quality criteria: Regeln werden verstanden, Abstände bleiben erhalten und Aufgaben werden technisch kontrolliert statt hektisch ausgeführt.
Common mistakes and corrections: Das Spiel wird zum Sprint und Abstände gehen verloren. → Tempo reduzieren, Laufwege verbreitern und die Runde erst nach sicherer Neuordnung starten.; Einzelne Personen dominieren Rollen oder Entscheidungen. → Rollen nach jeder Runde verbindlich wechseln und Erfolg als Teamziel definieren.
Safety notes: Keine Körperkontakte erzwingen, Laufwege trennen und bei rutschigem Boden, Schmerz oder Kontrollverlust sofort stoppen.
Prerequisites: Stoppsignal und Spielfeldgrenzen verstehen; benötigte Grundbewegungen schmerzfrei ausführen können.
Fallback: Gleiche Spielidee ohne Zeitdruck als Geh-/Markierungsaufgabe mit vereinfachter Regel durchführen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Lava Path Builders
Summary: Cooperation and balance game: a team crosses a zone using only a limited number of safe stepping spots.
Purpose: Cooperation and balance game: a team crosses a zone using only a limited number of safe stepping spots.
Setup: Clearly mark the play area, start/wait zones and direction of travel. Demonstrate the rules and stop signal before starting.
Starting position: Everyone starts behind the marker with a clear view of their movement path and waits for the signal.
Ordered execution: 1. Explain the goal, area, roles and stop signal; run one untimed practice round.
2. The team places available floor markers within safe reach and moves them forward. No long jumps, throwing markers or pushing other players.
3. During the round maintain spacing, rotate roles fairly and use approved routes/stations only.
4. Stop fully on the signal, review the result without elimination and reset safely for the next round.
Finish and reset: On the stop signal, finish under control, return equipment and reset the area for the next round.
Breathing cue: Keep breathing steadily; choose an intensity that still allows short instructions to be understood.
Tempo cue: Clean routes and rules before speed; orient first after each signal, then accelerate.
Coaching cues: Look first, then move; Rotate fairly and keep spacing; Quality before speed
Quality criteria: Rules are understood, spacing is maintained and tasks are performed with control rather than rushing.
Common mistakes and corrections: The game turns into a sprint and spacing is lost. → Reduce pace, widen routes and restart only after the area is safely reset.; Individual players dominate roles or decisions. → Rotate roles after every round and define success as a team outcome.
Safety notes: Do not force physical contact, keep routes separated and stop immediately for slippery footing, pain or loss of control.
Prerequisites: Understand the stop signal and play-area boundaries; be able to perform the required basic movements pain-free.
Fallback: Use the same game idea without time pressure as a walking/marker task with simplified rules.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/quiet-landing-practice-v1.webp','ca519d5a3a5672cb94f4a9ac5709e24925cb538801226eec748fcec9edd81ab4',2172,724,'quiet-landing-practice','Quiet Landing Practice',8,'d46aba1b217f6201bb716a79524d9f699ee3a035b530e8fe5a19c8203e545428','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cee6087a-00c2-4cc4-b867-1da2bce5da4f

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: moderate; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Gesäß / Glutes, primary: Oberschenkel vorn / Quadriceps, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Waden / Calves

Movement patterns: Balancieren / Balance, Springen / Jump, Landen / Land

German exercise reference
Name: Leise Landung üben
Summary: Kurze, niedrige Sprünge mit stabiler und leiser Landung schulen die Kontrolle beim Abbremsen.
Purpose: Übt das Abbremsen nach einem sehr niedrigen beidbeinigen Sprung und stärkt die Wahrnehmung für stabile Landungen.
Setup: Nutze ebenen, rutschfesten Boden und markiere pro Person eine freie Landefläche; keine Boxen oder erhöhten Absprünge verwenden.
Starting position: Stehe hüftbreit, Knie locker, Arme entspannt und Blick nach vorn; beginne mit einem kleinen federnden Kniebeugenimpuls.
Ordered execution: 1. Prüfe die freie Landefläche und beuge Knie und Hüfte leicht.
2. Springe nur wenige Zentimeter gerade nach oben und lande auf beiden Füßen.
3. Halte die stabile Landung zwei Sekunden und setze neu an.
Finish and reset: Halte die Landeposition zwei Sekunden, richte dich auf und setze für die nächste Wiederholung neu an.
Breathing cue: Atme beim kleinen Absprung aus und lande mit weiterlaufender ruhiger Atmung.
Tempo cue: Springe nur wenige Zentimeter; lande weich und halte stabil, statt Wiederholungen schnell aneinanderzureihen.
Coaching cues: Leise landen; Knie zeigen zu den Zehen
Quality criteria: Beide Füße landen leise und gleichzeitig, Knie folgen den Fußspitzen und der Rumpf bleibt kontrolliert.
Common mistakes and corrections: Die Landung ist laut und die Knie kippen nach innen. → Sprunghöhe senken oder auf die Schrittvariante wechseln; Knie über den Füßen halten.; Die nächste Wiederholung beginnt vor der stabilen Halteposition. → Zwei Sekunden ruhig stehen und erst dann neu abspringen.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Nur niedrige Sprünge auf geeignetem Boden; bei Schmerz, Unsicherheit oder lauter unkontrollierter Landung auf Schrittvariante wechseln.
Prerequisites: Schmerzfreies beidbeiniges Stehen und kontrolliertes Beugen der Knie.
Fallback: Zügig auf die Zehenspitzen steigen und kontrolliert in eine Viertelkniebeuge sinken.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Quiet Landing Practice
Summary: Short, low jumps with stable and quiet landings practise control while decelerating.
Purpose: Practises deceleration after a very low two-foot jump and builds awareness of stable landings.
Setup: Use level, non-slip flooring and mark a clear landing area for each person; do not use boxes or raised take-offs.
Starting position: Stand hip-width with soft knees, relaxed arms and eyes forward; begin with a small knee bend.
Ordered execution: 1. Check the clear landing area and bend the knees and hips slightly.
2. Jump only a few centimetres straight up and land on both feet.
3. Hold the stable landing for two seconds and reset.
Finish and reset: Hold the landing for two seconds, stand tall and reset before the next repetition.
Breathing cue: Exhale during the small take-off and keep breathing calmly through the landing.
Tempo cue: Jump only a few centimetres; land softly and hold steady instead of linking repetitions quickly.
Coaching cues: Land quietly; Knees track over toes
Quality criteria: Both feet land quietly together, knees track toward the toes and the trunk stays controlled.
Common mistakes and corrections: The landing is loud and the knees collapse inward. → Lower the jump or use the step version; keep knees aligned over the feet.; The next repetition starts before the landing is stable. → Stand quietly for two seconds before jumping again.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Use only low jumps on a suitable surface; switch to a step version for pain, uncertainty or a loud uncontrolled landing.
Prerequisites: Pain-free two-foot standing and controlled knee bending.
Fallback: Rise quickly onto the toes and lower into a quarter squat under control.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/supine-twist-v1.webp','1da30ea0da6b22145ee5e557949647cd1d6134ca95af7b0f7d2ccabba4da2dce',2172,724,'supine-twist','Supine Twist',8,'ddfe12d568f1dad347c073545fe5c4704a0306a1227bb254e6fa7b06636feeb7','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: f06ae4b7-e8a6-4b18-8057-98331a727fb7

Category and type: cooldown; recovery

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Matte / Mat (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Liegende Rotation
Summary: Cooldown-, Mobility- oder Regenerationsübung.
Purpose: Senkt das Tempo und unterstützt ruhige Atmung und Beweglichkeit nach der Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Lege dich auf die Matte, stelle beide Füße auf und breite die Arme aus.
2. Lass die gebeugten Knie zusammen leicht zur Seite sinken, die Schultern bleiben auf der Matte.
3. Führe beide Knie zur Mitte zurück und wechsle die Seite.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supine Twist
Summary: Cooldown, mobility or recovery drill.
Purpose: Reduces effort and supports calm breathing and mobility after training.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Lie on the mat with feet planted and arms open.
2. Let the bent knees roll gently together to one side with shoulders on the mat.
3. Bring both knees back to centre and switch sides.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/line-hops-v1.webp','df2b42fc4977d58ef91441be3f42896e2e004d635a665ad22235bda8a2650407',2172,724,'line-hops','Line Hops',8,'f5481f5d8d0316b43fa1c6043f966ae09d60741a4899c00b02adcbcbf91d8162','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 546ce1bb-5cbf-4386-a7f3-cb738893a7fb

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: moderate; complex.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Agilität / Richtungswechsel / Agility

German exercise reference
Name: Linienhüpfer
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stehe mit beiden Füßen neben einer Bodenlinie, Knie locker.
2. Hüpfe mit beiden Füßen niedrig seitlich über die Linie.
3. Lande weich auf beiden Füßen und stabilisiere dich vor dem Rücksprung.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Line Hops
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand with feet together beside a ground line, knees soft.
2. Hop sideways just over the line with both feet.
3. Land softly on both feet and steady yourself before hopping back.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/easy-walk-cooldown-v1.webp','7f084218d080df66d5f284335a2ba375f539b9e62782129a198d403cdf864d1f',2172,724,'easy-walk-cooldown','Easy Walk Cooldown',6,'8b130635f29b162d25e6488ac0d73499684216541ace0f63b3855f72535a9765','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5b309e87-4bcc-4e67-affc-941184fb2250

Category and type: cooldown; recovery

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Lockeres Ausgehen
Summary: Cooldown-, Mobility- oder Regenerationsübung.
Purpose: Senkt das Tempo und unterstützt ruhige Atmung und Beweglichkeit nach der Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Gehe nach der Belastung locker los und entspanne die Arme.
2. Verkürze allmählich die Schritte und lass die Schultern locker.
3. Komme mit ruhiger Atmung langsam zum Stehen.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Easy Walk Cooldown
Summary: Cooldown, mobility or recovery drill.
Purpose: Reduces effort and supports calm breathing and mobility after training.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Start walking easily after the effort with relaxed arms.
2. Gradually shorten the stride and relax the shoulders.
3. Slow to a stop with steady breathing.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/medicine-ball-rotational-v1.webp','b0c7c3b7ba0eb61af89f51a5f2d54d0469eb0368beb57b72f7bbf0f6f0a70e74',2149,732,'medicine-ball-rotational','Medicine Ball Rotational Throw',14,'c202856f886b0def3c9939de6eed2c92ee8fc307ff0e45fc5e0826f39077beba','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4688ee24-a4f8-4d3f-94f9-991f1b9fde19

Category and type: throw; skill

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Medizinball / Medicine Ball (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Latissimus / Lats

Movement patterns: Werfen / Throw

German exercise reference
Name: Medizinball Rotationswurf
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Prüfe Gerät und freie Sicherheitszone; richte eine klare Warte- und Bewegungsrichtung ein.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stehe seitlich zum freien Wurffeld und halte den leichten Medizinball mit beiden Händen vor der Hüfte.
2. Drehe Füße und Rumpf zum Ziel und wirf den Ball auf das Signal mit beiden Händen in die freie Zone.
3. Fange die Drehung im sicheren Stand ab und warte auf die Freigabe.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Medicine Ball Rotational Throw
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Check equipment and the clear safety zone; set a waiting area and one-way movement.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand side-on to a clear throwing lane holding a light medicine ball in both hands near the hip.
2. On the signal pivot feet and torso towards the target and throw with both hands into the clear zone.
3. Finish balanced and wait for the all-clear.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/medicine-ball-overhead-v1.webp','5959ba8a5e9e63729981e8092bb81d0e32951d5f82f61f56d2cd87def515b28a',2172,724,'medicine-ball-overhead','Medicine Ball Overhead Throw',12,'a2e31c40265361b4e1a872cedd88c5804c22e870c4fafd3a915acad68c02ce5e','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7890885e-bf50-4904-87a8-81d1c3c47648

Category and type: throw; skill

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Medizinball / Medicine Ball (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Latissimus / Lats

Movement patterns: Werfen / Throw

German exercise reference
Name: Medizinball Überkopfwurf
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Prüfe Gerät und freie Sicherheitszone; richte eine klare Warte- und Bewegungsrichtung ein.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Halte den leichten Medizinball mit beiden Händen vor der Brust und prüfe das freie Wurffeld.
2. Führe den Ball über den Kopf und wirf ihn auf das Signal mit beiden Händen nach vorn.
3. Bleibe im Gleichgewicht hinter der Linie und warte auf Freigabe.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Medicine Ball Overhead Throw
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Check equipment and the clear safety zone; set a waiting area and one-way movement.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Hold a light medicine ball at chest height with both hands and check the empty throwing lane.
2. Raise the ball overhead and throw it forwards with both hands on the signal.
3. Stay balanced behind the line and wait for the all-clear.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/mini-hurdle-step-v1.webp','7d7f76a3d4db282bb86b0cedb171995779b9f427941de6291ebb9dd77208550d',2172,724,'mini-hurdle-step','Mini Hurdle Steps',8,'c17a4e1ccb50eeae8b7642e534ea0b18f73e25723f831e4dff77af4af80e994a','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2143342f-96f7-4dfa-91bf-885d7099be26

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: moderate; complex.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Minihürden / Mini Hurdles (quantity 1)

Primary and secondary body regions: primary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Agilität / Richtungswechsel / Agility

German exercise reference
Name: Minihürden Schrittfolge
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Gehe auf die erste niedrige Minihürde zu.
2. Hebe ein Knie und setze den Fuß kontrolliert hinter der Hürde auf.
3. Führe den anderen Fuß ohne Sprung nach und gehe zur nächsten Hürde.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Mini Hurdle Steps
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Walk up to the first low mini hurdle.
2. Lift one knee and plant the foot just beyond the hurdle.
3. Bring the other foot across without jumping and walk on to the next hurdle.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/monkeybars-skip-v1.webp','eb222fb18c9e214642e9cebfc2946f6311521dbdebb5d2be53b430933d0d8235',2172,724,'monkeybars-skip','Monkey Bars Skip Rungs',14,'63d1a100dd1b4147dd19f80c7fb1707f2d934415358bd10a4b91a488735081d9','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b93959c2-894d-48cf-9848-f3e8da8f47e7

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Monkey Bars / Monkey Bars (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hängen / Hang

German exercise reference
Name: Monkey Bars Sprossen überspringen
Summary: Grip- und Rig-Übung mit Fokus auf kontrollierte OCR-Technik.
Purpose: Entwickelt Griffkraft und sicheres Bewegen am Rig in kleinen, kontrollierten Schritten.
Setup: Niedrige Sprossen mit engem Abstand, Matten und direkter Aufsicht; keine ermüdete oder nasse Nutzung.
Starting position: Beginne an der ersten Sprosse mit beiden Händen stabil; Trainer bestätigt freien Bereich.
Ordered execution: 1. Beginne an der ersten Sprosse mit beiden Händen stabil; Trainer bestätigt freien Bereich.
2. Überspringe höchstens eine Sprosse, greife zuerst sicher und verlagere Gewicht erst nach geschlossenem Griff.
3. Beende vor Griffverlust am vorgesehenen Punkt und steige kontrolliert ab.
Finish and reset: Beende vor Griffverlust am vorgesehenen Punkt und steige kontrolliert ab.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Überspringe höchstens eine Sprosse, greife zuerst sicher und verlagere Gewicht erst nach geschlossenem Griff. Beende vor Griffverlust am vorgesehenen Punkt und steige kontrolliert ab.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Direkte Stationsaufsicht ist erforderlich. Anker, Griffpunkte und Fallschutz vor jedem Durchgang prüfen; nur eine Person auf der Station. Absteigen statt abspringen und bei Griffverlust, Schmerzen oder beschädigtem Gerät sofort stoppen.
Prerequisites: Beherrscht mehrere normale Sprossenübergänge und kontrollierten Abstieg.
Fallback: Monkey Bars Basis ohne übersprungene Sprossen.
Additional structured coaching: Obstacle configuration: Niedrige Sprossen mit engem Abstand, Matten und direkter Aufsicht; keine ermüdete oder nasse Nutzung.; approach: Beginne an der ersten Sprosse mit beiden Händen stabil; Trainer bestätigt freien Bereich.; execution: Überspringe höchstens eine Sprosse, greife zuerst sicher und verlagere Gewicht erst nach geschlossenem Griff.; exit: Beende vor Griffverlust am vorgesehenen Punkt und steige kontrolliert ab.

English exercise reference
Name: Monkey Bars Skip Rungs
Summary: Grip and rig drill focused on controlled OCR technique.
Purpose: Develops grip strength and controlled movement on the rig.
Setup: Use low bars with close rung spacing, mats and direct supervision; no fatigued or wet attempts.
Starting position: Start at the first rung with both hands secure; coach confirms the area is clear.
Ordered execution: 1. Start at the first rung with both hands secure; coach confirms the area is clear.
2. Skip at most one rung, secure the grip first and transfer weight only after the hold is closed.
3. Finish before grip failure at the designated point and dismount under control.
Finish and reset: Finish before grip failure at the designated point and dismount under control.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Skip at most one rung, secure the grip first and transfer weight only after the hold is closed. Finish before grip failure at the designated point and dismount under control.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Direct station supervision is required. Check anchors, holds and fall protection before each turn; allow one person on the station. Dismount instead of jumping and stop for grip failure, pain or damaged equipment.
Prerequisites: Has mastered several normal rung transfers and a controlled dismount.
Fallback: Use basic monkey bars without skipping rungs.
Additional structured coaching: Obstacle configuration: Use low bars with close rung spacing, mats and direct supervision; no fatigued or wet attempts.; approach: Start at the first rung with both hands secure; coach confirms the area is clear.; execution: Skip at most one rung, secure the grip first and transfer weight only after the hold is closed.; exit: Finish before grip failure at the designated point and dismount under control.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/club-multirig-ring-traverse-v1.webp','f88fa6a182ab0c9f244842e6721aacdb41ddf167ec1514a0e2c43af8c5d64e60',2172,724,'club-multirig-ring-traverse','Multirig-Ringtraverse – OCRFRA',14,'d769416fb68a8182beec885ba3d92a19d45f8d53c59c569e5378438b73d4a579','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: d4eaace5-87d9-4778-8338-bd0202cea180

Category and type: ocr-skill; obstacle

Difficulty and safety context: advanced; risk high; minimum age 14; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, secondary: Core / Core, secondary: Schultern / Shoulders

Movement patterns: Rumpf stabilisieren / Brace, Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Multirig-Ringtraverse – OCRFRA
Summary: Traverse einen freigegebenen Ringabschnitt des Multirigs mit einem Element nach dem anderen.
Purpose: Schult die Ringtraverse im lokalen Multirig.
Setup: Ringe, Fallschutz, Richtung und Ein-/Ausstieg markieren.
Starting position: Ersten Ring aus sicherem Stand greifen.
Ordered execution: 1. Ersten Ring aus sicherem Stand greifen.
2. Ring für Ring mit geschlossenem Griff weiterziehen.
3. Am Ausgang stabil aufsetzen und seitlich aussteigen.
Finish and reset: Ring für Ring mit geschlossenem Griff weiterziehen.
Breathing cue: Ruhig atmen und vor jedem Wechsel ausatmen.
Tempo cue: Keine hektischen Umgriffe.
Coaching cues: Griff schließen; Schulter ruhig halten
Quality criteria: Jeder Umgriff wird erst nach sicherem Griff begonnen.
Common mistakes and corrections: Der nächste Ring wird vor geschlossenem Griff belastet. → Griff schließen, Schulterposition prüfen und erst dann weiterziehen.
Safety notes: Nur freigegebene Ringhöhe und direkte Aufsicht.
Prerequisites: Aktiver Hang und Ringgriff.
Fallback: Ring-Hang.
Additional structured coaching: Obstacle configuration: Freigegebene Ringe am Multirig, Fallschutz, klare Richtung und direkte Aufsicht.; approach: Warten bis der Abschnitt frei ist; ersten Ring aus sicherem Stand greifen.; execution: Ring für Ring greifen, Körper ruhig halten und erst nach geschlossenem Griff weiterziehen.; exit: Am Ausgang beide Füße sicher aufsetzen und seitlich aus der Fallzone gehen.

English exercise reference
Name: Multirig Ring Traverse – OCRFRA
Summary: Traverse an approved multirig ring section one element at a time.
Purpose: Practises ring traversal on the local multirig.
Setup: Mark rings, fall protection, direction and entry/exit.
Starting position: Reach the first ring from a secure stance.
Ordered execution: 1. Reach the first ring from a secure stance.
2. Move ring by ring with a closed grip.
3. Place the feet safely at the exit and move aside.
Finish and reset: Move ring by ring with a closed grip.
Breathing cue: Breathe steadily and exhale before each transfer.
Tempo cue: Avoid rushed hand changes.
Coaching cues: Close the grip; Keep the shoulder quiet
Quality criteria: Each transfer starts only after the grip is secure.
Common mistakes and corrections: The next ring is loaded before the grip closes. → Close the grip, check the shoulder position and then transfer.
Safety notes: Use only the approved ring height under direct supervision.
Prerequisites: Active hang and ring grip.
Fallback: Ring hang.
Additional structured coaching: Obstacle configuration: Approved multirig rings, fall protection, clear direction and direct supervision.; approach: Wait until the section is clear and reach the first ring from a secure stance.; execution: Take one ring at a time, keep the body controlled and move only after the grip is closed.; exit: Place both feet safely at the exit and move to the side of the fall zone.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/wall-stepover-low-v1.webp','8061a6adecf0ac325e73e4bc7ee4355ddf5b283ea92f1f68415835a5edce9c4e',2172,724,'wall-stepover-low','Low Wall Step-over',10,'bceb777e686ba51d5246a469437b7dde6a31299e788a5d8a2f9ddedbcb3ce501','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7d74a2bf-8084-479e-b788-185482c9bfa8

Category and type: ocr-skill; obstacle

Difficulty and safety context: intermediate; risk medium; minimum age 10; supervision direct.

Impact and coordination: low; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Klettern / Climb, Ausfallschritt / Lunge

German exercise reference
Name: Niedrige Wand übersteigen
Summary: OCR-spezifische Technik- oder Hindernisübung.
Purpose: Übt eine Hindernisbewegung mit klarer Progression und sicherem Ausstieg.
Setup: Nur freigegebene niedrige, feste Wand mit sicherem Tritt und freier, weicher Landefläche auf beiden Seiten.
Starting position: Warte hinter der Linie, prüfe Wand und Landefläche, gehe frontal ohne Anlauf heran.
Ordered execution: 1. Warte hinter der Linie, prüfe Wand und Landefläche, gehe frontal ohne Anlauf heran.
2. Setze einen Fuß auf den vorgesehenen Tritt, drücke dich kontrolliert hoch und steige einzeln über die Wand.
3. Lande mit beiden Füßen stabil, entferne dich seitlich und gib die Bahn frei.
Finish and reset: Lande mit beiden Füßen stabil, entferne dich seitlich und gib die Bahn frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Setze einen Fuß auf den vorgesehenen Tritt, drücke dich kontrolliert hoch und steige einzeln über die Wand. Lande mit beiden Füßen stabil, entferne dich seitlich und gib die Bahn frei.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Trainer prüft Gerät und Landefläche, lässt nacheinander starten und erinnert daran, vor Ermüdung kontrolliert abzusteigen.
Prerequisites: Kann kontrolliert aufsteigen und absteigen; kennt Stoppzeichen und Wartelinie.
Fallback: Niedriger Step-up über eine Bodenmarkierung oder niedrige feste Bank.
Additional structured coaching: Obstacle configuration: Nur freigegebene niedrige, feste Wand mit sicherem Tritt und freier, weicher Landefläche auf beiden Seiten.; approach: Warte hinter der Linie, prüfe Wand und Landefläche, gehe frontal ohne Anlauf heran.; execution: Setze einen Fuß auf den vorgesehenen Tritt, drücke dich kontrolliert hoch und steige einzeln über die Wand.; exit: Lande mit beiden Füßen stabil, entferne dich seitlich und gib die Bahn frei.

English exercise reference
Name: Low Wall Step-over
Summary: OCR-specific obstacle or technique drill.
Purpose: Practises an obstacle movement with a clear progression and safe exit.
Setup: Use only an approved low stable wall with a secure step and clear soft landing on both sides.
Starting position: Wait behind the line, check wall and landing, approach front-on without a run-up.
Ordered execution: 1. Wait behind the line, check wall and landing, approach front-on without a run-up.
2. Place one foot on the designated step, rise under control and step over one at a time.
3. Land with both feet stable, move aside and clear the lane.
Finish and reset: Land with both feet stable, move aside and clear the lane.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Place one foot on the designated step, rise under control and step over one at a time. Land with both feet stable, move aside and clear the lane.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Coach checks equipment and landing area, sends athletes one at a time and reminds them to dismount under control before fatigue.
Prerequisites: Can step up and down under control; knows stop signal and waiting line.
Fallback: Use a low step-up over a floor marker or stable low bench.
Additional structured coaching: Obstacle configuration: Use only an approved low stable wall with a secure step and clear soft landing on both sides.; approach: Wait behind the line, check wall and landing, approach front-on without a run-up.; execution: Place one foot on the designated step, rise under control and step over one at a time.; exit: Land with both feet stable, move aside and clear the lane.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/obstacle-burpee-penalty-v1.webp','6dc78a72ca37e553e4127c8819ee6a37521863588f5614e73adb2e85e0f5bc31',2182,721,'obstacle-burpee-penalty','OCR Penalty Burpees',12,'9a184d77cd282bbdfb989647236a8bcd116793aa3e535d7d8e9d98750df2b49d','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1217e7a2-17d1-4af7-80fc-0e7cc0d5b677

Category and type: ocr-skill; obstacle

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Springen / Jump, Landen / Land, Drücken / Push, Kniebeuge / Squat

German exercise reference
Name: OCR Penalty Burpees
Summary: OCR-spezifische Technik- oder Hindernisübung.
Purpose: Übt eine Hindernisbewegung mit klarer Progression und sicherem Ausstieg.
Setup: Ebene rutschfeste Fläche mit Abstand zur Laufspur; Burpee-Variante und Umfang vorher ansagen.
Starting position: Gehe aus der Laufspur in den markierten Bereich und nimm eine stabile Standposition ein.
Ordered execution: 1. Gehe aus der Laufspur in den markierten Bereich und nimm eine stabile Standposition ein.
2. Setze Hände ab, steige die Füße einzeln zurück, kehre einzeln zurück und richte dich ohne Sprung auf.
3. Prüfe den freien Weg und gehe erst nach dem Signal zurück auf die Laufbahn.
Finish and reset: Prüfe den freien Weg und gehe erst nach dem Signal zurück auf die Laufbahn.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Setze Hände ab, steige die Füße einzeln zurück, kehre einzeln zurück und richte dich ohne Sprung auf. Prüfe den freien Weg und gehe erst nach dem Signal zurück auf die Laufbahn.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Trainer prüft Gerät und Landefläche, lässt nacheinander starten und erinnert daran, vor Ermüdung kontrolliert abzusteigen.
Prerequisites: Kann schmerzfrei in die Hocke und wieder zum Stand kommen; Liegestütz ist keine Voraussetzung.
Fallback: Erhöhte Hände auf Bank oder reine Kniebeuge ohne Bodenphase.
Additional structured coaching: Obstacle configuration: Ebene rutschfeste Fläche mit Abstand zur Laufspur; Burpee-Variante und Umfang vorher ansagen.; approach: Gehe aus der Laufspur in den markierten Bereich und nimm eine stabile Standposition ein.; execution: Setze Hände ab, steige die Füße einzeln zurück, kehre einzeln zurück und richte dich ohne Sprung auf.; exit: Prüfe den freien Weg und gehe erst nach dem Signal zurück auf die Laufbahn.

English exercise reference
Name: OCR Penalty Burpees
Summary: OCR-specific obstacle or technique drill.
Purpose: Practises an obstacle movement with a clear progression and safe exit.
Setup: Use a level non-slip surface away from running lanes; explain the burpee version and dose first.
Starting position: Move out of the running lane into the marked area and stand steadily.
Ordered execution: 1. Move out of the running lane into the marked area and stand steadily.
2. Place hands down, step feet back one at a time, step them in and stand without a jump.
3. Check the lane is clear and return only on the signal.
Finish and reset: Check the lane is clear and return only on the signal.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Place hands down, step feet back one at a time, step them in and stand without a jump. Check the lane is clear and return only on the signal.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Coach checks equipment and landing area, sends athletes one at a time and reminds them to dismount under control before fatigue.
Prerequisites: Can squat and stand without pain; a push-up is not required.
Fallback: Use hands on a raised bench or a squat without the floor phase.
Additional structured coaching: Obstacle configuration: Use a level non-slip surface away from running lanes; explain the burpee version and dose first.; approach: Move out of the running lane into the marked area and stand steadily.; execution: Place hands down, step feet back one at a time, step them in and stand without a jump.; exit: Check the lane is clear and return only on the signal.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/game-ocr-task-grid-v1.webp','13943eca5b2c5ff1c132e62f706739570ec1e4b9a74f8f2814707efb45a0eef0',2172,724,'game-ocr-task-grid','OCR Task Grid',16,'3b2bb66d1f93624ae273e2aef88d715d5810ba1c040627526701cd980ab8438e','adult_woman',4,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 4 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5d0052db-e6a0-4a26-8ba4-56b85180d48d

Category and type: ocr-skill; game

Difficulty and safety context: intermediate; risk medium; minimum age 16; supervision increased.

Impact and coordination: low; moderate.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Core / Core

Movement patterns: Gemischte Bewegungsaufgabe / Mixed Movement

German exercise reference
Name: OCR-Aufgabenraster
Summary: Erwachsenen-Teamspiel: Teams wählen Felder aus einem vom Trainer vorbereiteten Raster mit freigegebenen OCR-, Kraft- und Koordinationsaufgaben.
Purpose: Erwachsenen-Teamspiel: Teams wählen Felder aus einem vom Trainer vorbereiteten Raster mit freigegebenen OCR-, Kraft- und Koordinationsaufgaben.
Setup: Spielfläche, Start-/Wartezonen und Bewegungsrichtung klar markieren. Regeln und Stoppsignal vor dem Start demonstrieren.
Starting position: Alle starten hinter der Markierung mit freiem Blick auf den eigenen Bewegungsweg und warten auf das Signal.
Ordered execution: 1. Ziel, Spielfeld, Rollen und Stoppsignal kurz erklären; eine Proberunde ohne Zeitdruck durchführen.
2. Der Trainer füllt vorab ein Raster ausschließlich mit passenden Katalogübungen. Teams wählen ein freies Feld, führen die Aufgabe sauber aus und markieren es; Qualität und sichere Stationskapazität zählen vor Geschwindigkeit.
3. Während der Runde Abstände halten, Rollen fair wechseln und nur freigegebene Wege bzw. Stationen benutzen.
4. Auf Stoppsignal vollständig anhalten, Ergebnis ohne Ausscheiden auswerten und für die nächste Runde sicher zurücksetzen.
Finish and reset: Auf Stoppsignal Bewegung kontrolliert beenden, Material zurücklegen und die Fläche für die nächste Runde ordnen.
Breathing cue: Gleichmäßig weiteratmen; Intensität so wählen, dass kurze Anweisungen verstanden werden.
Tempo cue: Saubere Wege und Regeln vor Geschwindigkeit; nach jedem Signal erst orientieren, dann beschleunigen.
Coaching cues: Erst schauen, dann bewegen; Fair wechseln und Abstand halten; Sauber vor schnell
Quality criteria: Regeln werden verstanden, Abstände bleiben erhalten und Aufgaben werden technisch kontrolliert statt hektisch ausgeführt.
Common mistakes and corrections: Das Spiel wird zum Sprint und Abstände gehen verloren. → Tempo reduzieren, Laufwege verbreitern und die Runde erst nach sicherer Neuordnung starten.; Einzelne Personen dominieren Rollen oder Entscheidungen. → Rollen nach jeder Runde verbindlich wechseln und Erfolg als Teamziel definieren.
Safety notes: Nur freigegebene Stationen nutzen, Abstände konsequent einhalten und bei Griff-/OCR-Aufgaben immer nur die erlaubte Personenzahl starten lassen.
Prerequisites: Stoppsignal und Spielfeldgrenzen verstehen; benötigte Grundbewegungen schmerzfrei ausführen können.
Fallback: Gleiche Spielidee ohne Zeitdruck als Geh-/Markierungsaufgabe mit vereinfachter Regel durchführen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: OCR Task Grid
Summary: Adult team game: teams choose cells from a coach-prepared grid of approved OCR, strength and coordination tasks.
Purpose: Adult team game: teams choose cells from a coach-prepared grid of approved OCR, strength and coordination tasks.
Setup: Clearly mark the play area, start/wait zones and direction of travel. Demonstrate the rules and stop signal before starting.
Starting position: Everyone starts behind the marker with a clear view of their movement path and waits for the signal.
Ordered execution: 1. Explain the goal, area, roles and stop signal; run one untimed practice round.
2. The coach fills the grid beforehand using only suitable catalog exercises. Teams choose an open cell, complete the task cleanly and mark it; quality and safe station capacity come before speed.
3. During the round maintain spacing, rotate roles fairly and use approved routes/stations only.
4. Stop fully on the signal, review the result without elimination and reset safely for the next round.
Finish and reset: On the stop signal, finish under control, return equipment and reset the area for the next round.
Breathing cue: Keep breathing steadily; choose an intensity that still allows short instructions to be understood.
Tempo cue: Clean routes and rules before speed; orient first after each signal, then accelerate.
Coaching cues: Look first, then move; Rotate fairly and keep spacing; Quality before speed
Quality criteria: Rules are understood, spacing is maintained and tasks are performed with control rather than rushing.
Common mistakes and corrections: The game turns into a sprint and spacing is lost. → Reduce pace, widen routes and restart only after the area is safely reset.; Individual players dominate roles or decisions. → Rotate roles after every round and define success as a team outcome.
Safety notes: Use approved stations only, maintain spacing and allow only the approved number of people onto grip/OCR tasks.
Prerequisites: Understand the stop signal and play-area boundaries; be able to perform the required basic movements pain-free.
Fallback: Use the same game idea without time pressure as a walking/marker task with simplified rules.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/game-ocr-memory-relay-v1.webp','1e92dbddf9d4b3acd758bff61b965147228d4cb8d2f358e8e50c03f56534484b',2172,724,'game-ocr-memory-relay','OCR Memory Relay',12,'10e7b9ea53da7e9ab7c6f866eea9cc4a21e9d1e2f98a8e90d164a30cec2a14a3','adult_man',4,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 4 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: bd1b88c6-7125-4538-9c40-2a7d264694a5

Category and type: ocr-skill; game

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: low; moderate.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Core / Core

Movement patterns: Gemischte Bewegungsaufgabe / Mixed Movement, Laufen / Run

German exercise reference
Name: OCR-Memory-Staffel
Summary: Jugend-Teamspiel: Eine kurze Laufstrecke verbindet einen Merkpunkt mit einer Folge freigegebener OCR-Technikaufgaben.
Purpose: Jugend-Teamspiel: Eine kurze Laufstrecke verbindet einen Merkpunkt mit einer Folge freigegebener OCR-Technikaufgaben.
Setup: Spielfläche, Start-/Wartezonen und Bewegungsrichtung klar markieren. Regeln und Stoppsignal vor dem Start demonstrieren.
Starting position: Alle starten hinter der Markierung mit freiem Blick auf den eigenen Bewegungsweg und warten auf das Signal.
Ordered execution: 1. Ziel, Spielfeld, Rollen und Stoppsignal kurz erklären; eine Proberunde ohne Zeitdruck durchführen.
2. Ein Teammitglied merkt sich am Wendepunkt eine kurze Aufgabenfolge und bringt sie zurück. Das Team führt nur vorher freigegebene, niedrig skalierte Technikaufgaben aus; danach wechselt die Rolle.
3. Während der Runde Abstände halten, Rollen fair wechseln und nur freigegebene Wege bzw. Stationen benutzen.
4. Auf Stoppsignal vollständig anhalten, Ergebnis ohne Ausscheiden auswerten und für die nächste Runde sicher zurücksetzen.
Finish and reset: Auf Stoppsignal Bewegung kontrolliert beenden, Material zurücklegen und die Fläche für die nächste Runde ordnen.
Breathing cue: Gleichmäßig weiteratmen; Intensität so wählen, dass kurze Anweisungen verstanden werden.
Tempo cue: Saubere Wege und Regeln vor Geschwindigkeit; nach jedem Signal erst orientieren, dann beschleunigen.
Coaching cues: Erst schauen, dann bewegen; Fair wechseln und Abstand halten; Sauber vor schnell
Quality criteria: Regeln werden verstanden, Abstände bleiben erhalten und Aufgaben werden technisch kontrolliert statt hektisch ausgeführt.
Common mistakes and corrections: Das Spiel wird zum Sprint und Abstände gehen verloren. → Tempo reduzieren, Laufwege verbreitern und die Runde erst nach sicherer Neuordnung starten.; Einzelne Personen dominieren Rollen oder Entscheidungen. → Rollen nach jeder Runde verbindlich wechseln und Erfolg als Teamziel definieren.
Safety notes: Nur freigegebene Stationen nutzen, Abstände konsequent einhalten und bei Griff-/OCR-Aufgaben immer nur die erlaubte Personenzahl starten lassen.
Prerequisites: Stoppsignal und Spielfeldgrenzen verstehen; benötigte Grundbewegungen schmerzfrei ausführen können.
Fallback: Gleiche Spielidee ohne Zeitdruck als Geh-/Markierungsaufgabe mit vereinfachter Regel durchführen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: OCR Memory Relay
Summary: Youth team game: a short run links a memory point with a sequence of approved OCR skill tasks.
Purpose: Youth team game: a short run links a memory point with a sequence of approved OCR skill tasks.
Setup: Clearly mark the play area, start/wait zones and direction of travel. Demonstrate the rules and stop signal before starting.
Starting position: Everyone starts behind the marker with a clear view of their movement path and waits for the signal.
Ordered execution: 1. Explain the goal, area, roles and stop signal; run one untimed practice round.
2. One team member memorizes a short task sequence at the turn point and returns. The team performs only pre-approved, low-scaled skill tasks, then rotates roles.
3. During the round maintain spacing, rotate roles fairly and use approved routes/stations only.
4. Stop fully on the signal, review the result without elimination and reset safely for the next round.
Finish and reset: On the stop signal, finish under control, return equipment and reset the area for the next round.
Breathing cue: Keep breathing steadily; choose an intensity that still allows short instructions to be understood.
Tempo cue: Clean routes and rules before speed; orient first after each signal, then accelerate.
Coaching cues: Look first, then move; Rotate fairly and keep spacing; Quality before speed
Quality criteria: Rules are understood, spacing is maintained and tasks are performed with control rather than rushing.
Common mistakes and corrections: The game turns into a sprint and spacing is lost. → Reduce pace, widen routes and restart only after the area is safely reset.; Individual players dominate roles or decisions. → Rotate roles after every round and define success as a team outcome.
Safety notes: Use approved stations only, maintain spacing and allow only the approved number of people onto grip/OCR tasks.
Prerequisites: Understand the stop signal and play-area boundaries; be able to perform the required basic movements pain-free.
Fallback: Use the same game idea without time pressure as a walking/marker task with simplified rules.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/game-ocrfra-obstacle-route-relay-v1.webp','e1332f8ba351f76b73f2e2e8a46925342ed96f56061d331617cfaf8ba1c3aef4',2172,724,'game-ocrfra-obstacle-route-relay','OCRFRA Hindernis-Routenstaffel',14,'cfd23a7c5e146659086a2a7f424c417946099b3398c69ca2d2d716dbdaa83d1e','adult_woman',4,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 4 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 13c3a106-3961-4f9d-8daa-eb9702b39edc

Category and type: ocr-skill; game

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: moderate; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Balancierbalken / Balance Beam (quantity 1), Ringe / Rings (quantity 1), Reifen / Tire (quantity 1), Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Balancieren / Balance, Tragen / Carry, Klettern / Climb, Laufen / Run

German exercise reference
Name: OCRFRA Hindernis-Routenstaffel
Summary: Teamspiel mit kurzen Laufwegen und freigegebenen OCRFRA-Technikstationen; Qualität, sichere Übergabe und Rollenwechsel zählen vor Geschwindigkeit.
Purpose: Verbindet Teamarbeit, Laufübergang und sichere OCR-Technik.
Setup: Vier klar getrennte Zonen vorbereiten: Start, Laufweg, Hindernis und Ausgang. Nur freigegebene Varianten einsetzen.
Starting position: Alle Teams hinter der Startlinie; Rollen und Stoppsignal prüfen.
Ordered execution: 1. Rollen, Laufweg, Hindernisfreigabe und Stoppsignal erklären.
2. Lauf- und Technikabschnitt kontrolliert durchführen und erst nach sicherem Ausstieg übergeben.
3. Station vollständig freigeben, Rolle wechseln und Material prüfen.
4. Runde ohne Ausscheidung auswerten und bei Bedarf die Regression wählen.
Finish and reset: Nach jedem Abschnitt vollständig aussteigen, Material ordnen und die nächste Person erst auf Trainerzeichen starten lassen.
Breathing cue: Ruhig weiteratmen; bei Technikverlust Tempo reduzieren.
Tempo cue: Saubere Übergabe, klare Wege und kontrollierte Hindernisbewegung vor Zeit.
Coaching cues: Erst schauen, dann starten; Sauber vor schnell; Station vollständig verlassen
Quality criteria: Maximal moderate Laufgeschwindigkeit; Hindernis nicht unter Ermüdungsdruck erzwingen.
Common mistakes and corrections: Das Spiel wird zum Sprint und die Station wird zu früh besetzt. → Tempo reduzieren, Wartezone einhalten und erst nach dem Ausstieg starten.; Eine schwierige Hindernisvariante wird trotz Ermüdung erzwungen. → Runde stoppen und auf die bodennahe oder niedrigere Fallback-Variante wechseln.
Safety notes: Eine Proberunde ohne Zeitdruck, danach 2–4 Runden mit 60–120 Sekunden Sammel-/Erklärpause.
Prerequisites: Stoppsignal, Stationsregeln und Grundbewegungen verstehen.
Fallback: Kurze Strecke und sichere Regression schmerzfrei beherrschen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: OCRFRA Obstacle Route Relay
Summary: Team game with short running routes and approved OCRFRA skill stations; quality, safe hand-offs and role rotation come before speed.
Purpose: Combines teamwork, running transitions and safe OCR technique.
Setup: Prepare four clearly separated zones: start, running lane, obstacle and exit. Use approved variations only.
Starting position: All teams start behind the line; check roles and stop signal.
Ordered execution: 1. Explain roles, running lane, obstacle clearance and stop signal.
2. Complete the running and skill section under control and hand over only after a safe exit.
3. Fully clear the station, rotate the role and check equipment.
4. Review the round without elimination and choose a regression if needed.
Finish and reset: After each section fully exit, reset equipment and start the next person only on coach signal.
Breathing cue: Keep breathing steadily; reduce pace if technique breaks down.
Tempo cue: Clean hand-offs, clear routes and controlled obstacle movement before time.
Coaching cues: Look first, then start; Quality before speed; Fully clear the station
Quality criteria: Keep running at moderate pace; never force an obstacle attempt under fatigue.
Common mistakes and corrections: The game turns into a sprint and the station is entered too early. → Reduce pace, use the waiting zone and start only after the exit.; A difficult obstacle variation is forced under fatigue. → Stop the round and switch to the ground-level or lower fallback.
Safety notes: One untimed practice round, then 2–4 rounds with 60–120 seconds to regroup and explain.
Prerequisites: Understand stop signal, station rules and basic movements.
Fallback: Perform short route and safe regression without pain.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/club-olympus-v1.webp','3abc483962a109cb311c112a573e5d7a7b138782c71812a1dd4a0819c4a9db46',2172,724,'club-olympus','Olympus – OCRFRA',16,'9b0638e765eb5a5878449a7fc6698133fc24bff1142e588412af81b8956d9a4f','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 19c04c5e-1edb-4dc8-ba18-a08d9be9e3ae

Category and type: ocr-skill; obstacle

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: high; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, primary: Schultern / Shoulders, secondary: Core / Core

Movement patterns: Klettern / Climb, Hängen / Hang, Ziehen / Pull

German exercise reference
Name: Olympus – OCRFRA
Summary: Übe kontrollierte Griff-, Zug- und Trittwechsel an einer freigegebenen Olympus-Variante.
Purpose: Schult Griff- und Übergangskontrolle.
Setup: Nur geprüfter Aufbau mit Fallschutz und freier Pendelzone.
Starting position: Seitlich warten und ersten Griff aus sicherem Stand setzen.
Ordered execution: 1. Prüfe die seitliche Route an der geneigten Olympus-Wand und fasse den ersten Wandgriff im Stand über der Matte.
2. Bewege dich seitlich dicht an der Wand entlang. Setze die Füße gegen die Wandfläche und greife immer nur mit einer Hand zum nächsten festen Wandgriff.
3. Setze beide Füße auf die Matte, löse die Wandgriffe und verlasse die Zone seitlich.
Finish and reset: Am Ausgang mit beiden Füßen stabilisieren.
Breathing cue: Vor jedem Umgriff ruhig ausatmen.
Tempo cue: Langsam und ein Element nach dem anderen.
Coaching cues: Griff schließen; Keinen Zusatzschwung
Quality criteria: Griff bleibt geschlossen und der Ausgang wird kontrolliert erreicht.
Common mistakes and corrections: Der Griff wird vor dem sicheren Kontakt gelöst. → Zur letzten sicheren Position zurückkehren und nur einen Kontakt wechseln.
Safety notes: Direkte Aufsicht, kein Zusatzschwung, kein ermüdeter Versuch.
Prerequisites: Aktiver Hang und Stoppsignal.
Fallback: Niedrige Ringtraverse.
Additional structured coaching: Obstacle configuration: Freigegebener Olympus, Fallschutz, markierte Ein-/Ausstiegs- und Pendelzone.; approach: Seitlich warten, Richtung und ersten Kontaktpunkt prüfen.; execution: Kontaktpunkt für Kontaktpunkt arbeiten; Griff schließen und den Körper ohne Zusatzschwung weiterführen.; exit: Am markierten Ausgang stabil aufsetzen und die Fallzone seitlich verlassen.

English exercise reference
Name: Olympus – OCRFRA
Summary: Practise controlled grip, pull and foothold transfers on an approved Olympus variation.
Purpose: Trains grip and transfer control.
Setup: Use only an inspected build with fall protection and clear swing zone.
Starting position: Wait to the side and take the first grip from a secure stance.
Ordered execution: 1. Inspect the sideways traverse along the sloped Olympus wall and take the first wall-mounted grip from the mat.
2. Traverse sideways close to the inclined wall, feet pressing into the wall face, moving one hand at a time between fixed climbing holds on its face.
3. Plant both feet on the mat, let go of the wall grips and exit sideways.
Finish and reset: Stabilise on both feet at the exit.
Breathing cue: Exhale calmly before every transfer.
Tempo cue: Move slowly, one element at a time.
Coaching cues: Close the grip; Do not add swing
Quality criteria: Grip stays closed and the exit is reached under control.
Common mistakes and corrections: The grip is released before the next contact is secure. → Return to the last secure position and move only one contact.
Safety notes: Direct supervision, no added swing and no fatigued attempt.
Prerequisites: Active hang and stop signal.
Fallback: Low ring traverse.
Additional structured coaching: Obstacle configuration: Approved Olympus, fall protection and marked entry, exit and swing zone.; approach: Wait to the side and check direction and the first contact point.; execution: Move one contact at a time, close the grip and progress without adding swing.; exit: Place the feet safely at the marked exit and leave the fall zone to the side.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/thoracic-open-book-v1.webp','35b04079b402cbb55539c527bbb8ea34d210aa5463a02fa234f636175f2ac64e',2172,724,'thoracic-open-book','Thoracic Open Book',8,'c295bb64577816fbfe44a4f4389a6eaa601548668e3bbc9bb867f188dfd36335','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ae49491e-11eb-437b-a1cd-cbaa2915b715

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Oberer Rücken / Upper Back, secondary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders

Movement patterns: Mobilisieren / Mobility, Rotieren / Rotate

German exercise reference
Name: Open Book Brustwirbelsäule
Summary: Rotiere in Seitenlage den oberen Arm und Brustkorb langsam auf, ohne Becken und Knie auseinanderzuziehen.
Purpose: Mobilisiert die Brustwirbelsäulenrotation bei stabiler Beckenposition und ruhiger Atmung.
Setup: Lege dich seitlich auf eine Matte; Knie bequem beugen und übereinander halten.
Starting position: Arme vor dem Brustkorb gestreckt, Handflächen aufeinander; Kopf neutral ablegen.
Ordered execution: 1. Lege dich seitlich mit gestapelten Knien und Armen nach vorn.
2. Öffne den oberen Arm und Brustkorb langsam nach hinten.
3. Führe Arm und Brustkorb kontrolliert zurück und wiederhole.
Finish and reset: Oberen Arm wieder nach vorn führen, Hände zusammenbringen und erst dann die Seite wechseln.
Breathing cue: Beim Öffnen langsam ausatmen, beim Schließen einatmen.
Tempo cue: Arm und Brustkorb gleichmäßig öffnen, kurz halten und kontrolliert zurückkehren.
Coaching cues: Knie bleiben zusammen; Mit der Ausatmung öffnen
Quality criteria: Becken bleibt gestapelt, Atmung bleibt ruhig und Brustkorb rotiert ohne ruckartige Bewegung.
Common mistakes and corrections: Das obere Knie hebt ab und das Becken rollt mit. → Bewegungsweg des Arms verkürzen und die Knie bewusst stapeln.
Safety notes: Knie bleiben zusammen; Rotation nicht durch Zug am Arm erzwingen und bei Schulter- oder Rückenschmerz verkürzen.
Prerequisites: Schmerzfreie Seitenlage.
Fallback: Seitlage mit kleinen Schulterkreisen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Thoracic Open Book
Summary: Rotate the upper arm and chest open from side-lying without separating the pelvis and knees.
Purpose: Mobilises thoracic rotation while the pelvis stays stable and breathing remains calm.
Setup: Lie on one side on a mat with knees comfortably bent and stacked.
Starting position: Reach both arms in front of the chest with palms together and head supported neutrally.
Ordered execution: 1. Lie on your side with knees stacked and arms reaching forward.
2. Open the top arm and chest slowly behind you.
3. Return arm and chest with control and repeat.
Finish and reset: Return the top arm forward, bring the hands together and only then change sides.
Breathing cue: Exhale slowly while opening and inhale while closing.
Tempo cue: Open the arm and chest evenly, pause briefly and return with control.
Coaching cues: Keep the knees together; Open with the exhale
Quality criteria: Pelvis stays stacked, breathing stays calm and the chest rotates without jerking.
Common mistakes and corrections: The top knee lifts and the pelvis rolls with the arm. → Shorten the arm range and deliberately keep the knees stacked.
Safety notes: Keep the knees together; do not force rotation by pulling the arm and shorten the range for shoulder or back pain.
Prerequisites: Pain-free side-lying.
Fallback: Small shoulder circles in side-lying.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/game-partner-pace-match-v1.webp','91c529464fdc06627fd5523795b7b8c5a7e3aae4999680c5eaccc60448eef9fc',2172,724,'game-partner-pace-match','Partner Pace Match',16,'2ad19ff751e5ce5dd109a34cde88119251c50922437dbbe7f425eaa3690c724c','adult_man',4,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 4 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2b67fce1-e55b-4b24-a3a1-37eb4eb66101

Category and type: running; game

Difficulty and safety context: beginner; risk low; minimum age 16; supervision normal.

Impact and coordination: moderate; moderate.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Waden / Calves

Movement patterns: Laufen / Run

German exercise reference
Name: Partner-Pace-Match
Summary: Ausdauerspiel für Erwachsene: Zweierteams finden und halten gemeinsam ein kontrolliertes Lauftempo mit Führungswechseln.
Purpose: Ausdauerspiel für Erwachsene: Zweierteams finden und halten gemeinsam ein kontrolliertes Lauftempo mit Führungswechseln.
Setup: Spielfläche, Start-/Wartezonen und Bewegungsrichtung klar markieren. Regeln und Stoppsignal vor dem Start demonstrieren.
Starting position: Alle starten hinter der Markierung mit freiem Blick auf den eigenen Bewegungsweg und warten auf das Signal.
Ordered execution: 1. Ziel, Spielfeld, Rollen und Stoppsignal kurz erklären; eine Proberunde ohne Zeitdruck durchführen.
2. Paare laufen ohne Körperkontakt nebeneinander oder leicht versetzt. Nach festem Zeitfenster wechselt die Führung; Ziel ist ein gleichmäßiges Sprechtempo statt ein Sprintduell.
3. Während der Runde Abstände halten, Rollen fair wechseln und nur freigegebene Wege bzw. Stationen benutzen.
4. Auf Stoppsignal vollständig anhalten, Ergebnis ohne Ausscheiden auswerten und für die nächste Runde sicher zurücksetzen.
Finish and reset: Auf Stoppsignal Bewegung kontrolliert beenden, Material zurücklegen und die Fläche für die nächste Runde ordnen.
Breathing cue: Gleichmäßig weiteratmen; Intensität so wählen, dass kurze Anweisungen verstanden werden.
Tempo cue: Saubere Wege und Regeln vor Geschwindigkeit; nach jedem Signal erst orientieren, dann beschleunigen.
Coaching cues: Erst schauen, dann bewegen; Fair wechseln und Abstand halten; Sauber vor schnell
Quality criteria: Regeln werden verstanden, Abstände bleiben erhalten und Aufgaben werden technisch kontrolliert statt hektisch ausgeführt.
Common mistakes and corrections: Das Spiel wird zum Sprint und Abstände gehen verloren. → Tempo reduzieren, Laufwege verbreitern und die Runde erst nach sicherer Neuordnung starten.; Einzelne Personen dominieren Rollen oder Entscheidungen. → Rollen nach jeder Runde verbindlich wechseln und Erfolg als Teamziel definieren.
Safety notes: Keine Körperkontakte erzwingen, Laufwege trennen und bei rutschigem Boden, Schmerz oder Kontrollverlust sofort stoppen.
Prerequisites: Stoppsignal und Spielfeldgrenzen verstehen; benötigte Grundbewegungen schmerzfrei ausführen können.
Fallback: Gleiche Spielidee ohne Zeitdruck als Geh-/Markierungsaufgabe mit vereinfachter Regel durchführen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Partner Pace Match
Summary: Adult endurance game: pairs find and maintain a controlled running pace with regular lead changes.
Purpose: Adult endurance game: pairs find and maintain a controlled running pace with regular lead changes.
Setup: Clearly mark the play area, start/wait zones and direction of travel. Demonstrate the rules and stop signal before starting.
Starting position: Everyone starts behind the marker with a clear view of their movement path and waits for the signal.
Ordered execution: 1. Explain the goal, area, roles and stop signal; run one untimed practice round.
2. Pairs run without physical contact side by side or slightly staggered. Leadership changes after fixed intervals; the goal is steady conversational pace, not a sprint duel.
3. During the round maintain spacing, rotate roles fairly and use approved routes/stations only.
4. Stop fully on the signal, review the result without elimination and reset safely for the next round.
Finish and reset: On the stop signal, finish under control, return equipment and reset the area for the next round.
Breathing cue: Keep breathing steadily; choose an intensity that still allows short instructions to be understood.
Tempo cue: Clean routes and rules before speed; orient first after each signal, then accelerate.
Coaching cues: Look first, then move; Rotate fairly and keep spacing; Quality before speed
Quality criteria: Rules are understood, spacing is maintained and tasks are performed with control rather than rushing.
Common mistakes and corrections: The game turns into a sprint and spacing is lost. → Reduce pace, widen routes and restart only after the area is safely reset.; Individual players dominate roles or decisions. → Rotate roles after every round and define success as a team outcome.
Safety notes: Do not force physical contact, keep routes separated and stop immediately for slippery footing, pain or loss of control.
Prerequisites: Understand the stop signal and play-area boundaries; be able to perform the required basic movements pain-free.
Fallback: Use the same game idea without time pressure as a walking/marker task with simplified rules.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/partner-mirror-movement-v1.webp','ee5adc7ecf361fa62f77a0d6df11af29ed9a36b9d261bbd6c022bce1a10f15a0',2172,724,'partner-mirror-movement','Partner Mirror Movement',6,'c60b4261c1df54002b15746bcd93a4d4c03616e9d34a1c3a480b71232cfe0ae1','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 4ea4cb6b-0c39-4f0c-a178-e60f1924d174

Category and type: warmup; game

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: low; moderate.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Agilität / Richtungswechsel / Agility, Balancieren / Balance

German exercise reference
Name: Partner-Spiegelbewegung
Summary: Zwei Personen spiegeln langsame Schritte und Richtungswechsel, um Aufmerksamkeit, Gleichgewicht und abgestimmte Bewegung zu üben.
Purpose: Schult Reaktion, Gleichgewicht und nonverbale Abstimmung bei niedriger Belastung.
Setup: Markiere zwei parallele, ebene Bewegungsfelder mit genügend Abstand; erkläre, dass nur eine Person führt und kein Körperkontakt nötig ist.
Starting position: Stellt euch einander gegenüber, mit weichen Knien und einem freien Schritt Abstand zur Feldgrenze.
Ordered execution: 1. Stellt euch mit genügend Abstand in die markierten Felder und bestimmt die führende Person.
2. Spiegelt langsame Schritte und angekündigte Richtungswechsel, ohne euch zu berühren.
3. Stoppt gemeinsam auf Signal und wechselt anschließend die Führung.
Finish and reset: Stoppt auf das vereinbarte Signal, tretet zurück und wechselt die führende Person.
Breathing cue: Atmet ruhig weiter und sprecht bei Bedarf das Tempo ab.
Tempo cue: Die führende Person bewegt sich langsam; die spiegelnde Person bleibt mindestens einen Schritt entfernt.
Coaching cues: Kleine Schritte, klarer Abstand; Führung ruhig wechseln
Quality criteria: Beide bleiben im markierten Feld, sehen den Bewegungsweg und können jederzeit kontrolliert anhalten.
Common mistakes and corrections: Die führende Person bewegt sich plötzlich schnell. → Tempo reduzieren und Richtungswechsel vorher ankündigen.; Beide kommen der Feldgrenze oder einander zu nahe. → Schrittweite verkleinern und die markierten Abstände wiederherstellen.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Keine schnellen Ausfallschritte oder überraschenden Sprints; Boden trocken halten und bei Gedränge stoppen.
Prerequisites: Eine Schrittbewegung sicher ausführen und auf ein Stoppsignal reagieren können.
Fallback: Einzelne Schrittfolgen auf Bodenmarkierungen nachmachen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Partner Mirror Movement
Summary: Two people mirror slow steps and direction changes to practise attention, balance and coordinated movement.
Purpose: Builds reaction, balance and non-verbal coordination at low effort.
Setup: Mark two parallel, level movement areas with enough separation; explain that one person leads and touching is not needed.
Starting position: Face each other with soft knees and at least one step of space from the edge of the area.
Ordered execution: 1. Stand with enough space in the marked areas and choose who leads first.
2. Mirror slow steps and announced direction changes without touching.
3. Stop together on the signal, then change the leader.
Finish and reset: Stop on the agreed signal, step back and change the leader.
Breathing cue: Keep breathing calmly and agree on the pace when needed.
Tempo cue: The leader moves slowly; the partner stays at least one step away.
Coaching cues: Small steps, clear space; Change leaders calmly
Quality criteria: Both stay inside their marked areas, watch the movement path and can stop under control at any time.
Common mistakes and corrections: The leader moves suddenly fast. → Slow down and announce direction changes first.; Both move too close to the edge or to each other. → Shorten the steps and restore the marked spacing.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Avoid quick lunges or surprise sprints; use a dry floor and stop if the area becomes crowded.
Prerequisites: Able to step safely and respond to a stop signal.
Fallback: Copy a short sequence of steps on floor markers.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/quad-stretch-v1.webp','9974a9e55f5f370fbdbf5df6eac66355cdf3151789e325c5c99f46249d6653ca',2172,724,'quad-stretch','Quadriceps Stretch',8,'5a4d93612e43673d26c380013d492e2eaa09a4deba4be4a29a3465ffa8c15383','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 56d506fc-4ee3-4c73-b588-c493eeaa009f

Category and type: cooldown; recovery

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Quadrizeps Stretch
Summary: Cooldown-, Mobility- oder Regenerationsübung.
Purpose: Senkt das Tempo und unterstützt ruhige Atmung und Beweglichkeit nach der Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stehe stabil mit leicht gebeugtem Standknie.
2. Beuge das andere Knie, fasse den Knöchel und führe die Ferse sanft zum Gesäß, beide Knie nah beieinander.
3. Löse den Griff und stelle den Fuß vor dem Seitenwechsel ab.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Quadriceps Stretch
Summary: Cooldown, mobility or recovery drill.
Purpose: Reduces effort and supports calm breathing and mobility after training.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand steady with a soft supporting knee.
2. Bend the other knee, hold the ankle and guide the heel gently towards the buttock with knees close together.
3. Release and plant the foot before switching sides.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/reaction-tag-v1.webp','c315dcc1865e56a99c018ffb2e20afae20df4b8e377fb079e09154947a7ab04e',2172,724,'reaction-tag','Reaction Tag',6,'a2a1fe39f0e50454abfa5d46e1b4f4640e1475c84bc8afad0ebe4e15f448ca78','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ce0e1c9f-f9cf-41aa-8570-ba7f1819c486

Category and type: warmup; drill

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: low; moderate.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Agilität / Richtungswechsel / Agility, Laufen / Run

German exercise reference
Name: Reaktions-Fangspiel
Summary: Das Reaktions-Fangspiel trainiert Wahrnehmung, Antritt und Richtungswechsel in einem klar begrenzten Feld.
Purpose: Verknüpft ein eindeutiges Signal mit kontrollierter Beschleunigung und Abbremsung; Fangdruck und Körperkontakt bleiben ausgeschlossen.
Setup: Markiere ein kleines rechteckiges Feld mit flachen Hütchen und erkläre Stopp, Aus und sichere Auslaufwege.
Starting position: Verteile die Gruppe mit genügend Abstand; starte im Gehen und höre auf das vereinbarte Farb- oder Rufsignal.
Ordered execution: 1. Bewege dich locker innerhalb der markierten Fläche.
2. Reagiere auf das Signal mit kurzen Schritten zur passenden Richtung.
3. Bremse vor der Begrenzung und bleibe beim Stoppsignal stehen.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Signal sehen, dann laufen; Vor der Linie stoppen
Quality criteria: Richtungswechsel erfolgen mit kurzen Schritten und kontrolliertem Bremsen; niemand läuft blind rückwärts.
Common mistakes and corrections: Alle starten gleichzeitig und laufen in dieselbe Lücke. → Einzelne Startgruppen bilden und Fluchtwege vor jeder Runde festlegen.; Spieler schauen beim Richtungswechsel nur auf andere. → Kopf heben, freie Fläche wählen und das Tempo reduzieren.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Kein Schubsen, Greifen oder Blockieren; bei Sturz sofort Spiel stoppen und Feld freimachen.
Prerequisites: Auf ein Signal zur nahen Markierung gehen und dort anhalten.
Fallback: Durch ein stehendes Reaktionsspiel mit Zeigen auf die passende Farbe ersetzen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Reaction Tag
Summary: Reaction tag practises awareness, first steps and direction changes inside a clearly bounded area.
Purpose: Links a clear cue to controlled acceleration and braking; chasing pressure and physical contact are excluded.
Setup: Mark a small rectangle with flat cones and explain stop, out-of-bounds and clear run-out routes.
Starting position: Space athletes well apart; begin walking and respond to the agreed colour or verbal cue.
Ordered execution: 1. Move easily inside the marked area.
2. Respond to the cue with short steps in the matching direction.
3. Brake before the boundary and freeze on the stop cue.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: See the cue, then move; Stop before the line
Quality criteria: Change direction with short steps and controlled braking; no blind backward running.
Common mistakes and corrections: Everyone starts together and crowds the same gap. → Stagger starts and identify clear routes before each round.; Players look only at others during direction changes. → Lift the head, choose open space and reduce speed.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: No pushing, grabbing or blocking; stop play after any fall and clear the area.
Prerequisites: Walk to a nearby marker on a cue and stop there.
Fallback: Replace with a standing reaction game pointing to the matching colour.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/game-reaction-gates-v1.webp','0e50ce89b38578460f0cd5fe7028481eb25e2fbb69806d517d87705417a88a78',2172,724,'game-reaction-gates','Reaction Gates',16,'2d80c0bf8ab57722738a0e243be318efe0b9e402e4fb46456b21e9815f4a358f','adult_man',4,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 4 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 5755c18d-e999-4199-a41f-06f8cc190743

Category and type: balance-agility; game

Difficulty and safety context: beginner; risk low; minimum age 16; supervision normal.

Impact and coordination: moderate; moderate.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Agilität / Richtungswechsel / Agility, Laufen / Run

German exercise reference
Name: Reaktionstore
Summary: Agilitätsspiel für Erwachsene: Farb- oder Richtungssignale bestimmen, durch welches markierte Tor gelaufen wird.
Purpose: Agilitätsspiel für Erwachsene: Farb- oder Richtungssignale bestimmen, durch welches markierte Tor gelaufen wird.
Setup: Spielfläche, Start-/Wartezonen und Bewegungsrichtung klar markieren. Regeln und Stoppsignal vor dem Start demonstrieren.
Starting position: Alle starten hinter der Markierung mit freiem Blick auf den eigenen Bewegungsweg und warten auf das Signal.
Ordered execution: 1. Ziel, Spielfeld, Rollen und Stoppsignal kurz erklären; eine Proberunde ohne Zeitdruck durchführen.
2. Mehrere breite Tore mit genügend Abstand markieren. Der Trainer gibt ein Signal; Teilnehmende bremsen kontrolliert ab, wählen das Tor und kehren über eine getrennte Rücklaufspur zurück.
3. Während der Runde Abstände halten, Rollen fair wechseln und nur freigegebene Wege bzw. Stationen benutzen.
4. Auf Stoppsignal vollständig anhalten, Ergebnis ohne Ausscheiden auswerten und für die nächste Runde sicher zurücksetzen.
Finish and reset: Auf Stoppsignal Bewegung kontrolliert beenden, Material zurücklegen und die Fläche für die nächste Runde ordnen.
Breathing cue: Gleichmäßig weiteratmen; Intensität so wählen, dass kurze Anweisungen verstanden werden.
Tempo cue: Saubere Wege und Regeln vor Geschwindigkeit; nach jedem Signal erst orientieren, dann beschleunigen.
Coaching cues: Erst schauen, dann bewegen; Fair wechseln und Abstand halten; Sauber vor schnell
Quality criteria: Regeln werden verstanden, Abstände bleiben erhalten und Aufgaben werden technisch kontrolliert statt hektisch ausgeführt.
Common mistakes and corrections: Das Spiel wird zum Sprint und Abstände gehen verloren. → Tempo reduzieren, Laufwege verbreitern und die Runde erst nach sicherer Neuordnung starten.; Einzelne Personen dominieren Rollen oder Entscheidungen. → Rollen nach jeder Runde verbindlich wechseln und Erfolg als Teamziel definieren.
Safety notes: Keine Körperkontakte erzwingen, Laufwege trennen und bei rutschigem Boden, Schmerz oder Kontrollverlust sofort stoppen.
Prerequisites: Stoppsignal und Spielfeldgrenzen verstehen; benötigte Grundbewegungen schmerzfrei ausführen können.
Fallback: Gleiche Spielidee ohne Zeitdruck als Geh-/Markierungsaufgabe mit vereinfachter Regel durchführen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Reaction Gates
Summary: Adult agility game: color or direction signals determine which marked gate to run through.
Purpose: Adult agility game: color or direction signals determine which marked gate to run through.
Setup: Clearly mark the play area, start/wait zones and direction of travel. Demonstrate the rules and stop signal before starting.
Starting position: Everyone starts behind the marker with a clear view of their movement path and waits for the signal.
Ordered execution: 1. Explain the goal, area, roles and stop signal; run one untimed practice round.
2. Mark several wide gates with sufficient spacing. The coach gives a signal; participants decelerate under control, choose the gate and return on a separate lane.
3. During the round maintain spacing, rotate roles fairly and use approved routes/stations only.
4. Stop fully on the signal, review the result without elimination and reset safely for the next round.
Finish and reset: On the stop signal, finish under control, return equipment and reset the area for the next round.
Breathing cue: Keep breathing steadily; choose an intensity that still allows short instructions to be understood.
Tempo cue: Clean routes and rules before speed; orient first after each signal, then accelerate.
Coaching cues: Look first, then move; Rotate fairly and keep spacing; Quality before speed
Quality criteria: Rules are understood, spacing is maintained and tasks are performed with control rather than rushing.
Common mistakes and corrections: The game turns into a sprint and spacing is lost. → Reduce pace, widen routes and restart only after the area is safely reset.; Individual players dominate roles or decisions. → Rotate roles after every round and define success as a team outcome.
Safety notes: Do not force physical contact, keep routes separated and stop immediately for slippery footing, pain or loss of control.
Prerequisites: Understand the stop signal and play-area boundaries; be able to perform the required basic movements pain-free.
Fallback: Use the same game idea without time pressure as a walking/marker task with simplified rules.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/club-tire-obstacle-transit-v1.webp','15d62423eb09c9f8c62cf792c150eaf39fbd45d352da094627b6e906bbdc4b46',2172,724,'club-tire-obstacle-transit','Reifen-Hindernisübergang – OCRFRA',12,'6ee6579a71aa0d5598f79fbc2d397077baaaf312200d190ea367abe828f4e489','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b8affe2b-3571-45ba-b582-54c9449bc725

Category and type: ocr-skill; obstacle

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: moderate; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Reifen / Tire (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Sprunggelenke / Füße / Ankles / Feet, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Klettern / Climb, Kniebeuge / Squat

German exercise reference
Name: Reifen-Hindernisübergang – OCRFRA
Summary: Übersteige oder durchquere eine freigegebene Reifenstation mit festen Tritt- und Ausstiegspunkten.
Purpose: Verbindet Fußarbeit, Orientierung und kontrolliertes Übersteigen.
Setup: Freigegebene Reifen, trockener Untergrund und markierter Ausgang.
Starting position: Vor dem ersten Reifen stabil stehen.
Ordered execution: 1. Reifenlage und nächste Trittfläche prüfen.
2. Einen Reifen nach dem anderen kontrolliert betreten oder übersteigen.
3. Letzten Reifen verlassen, stabilisieren und aussteigen.
Finish and reset: Letzten Reifen vollständig verlassen und aussteigen.
Breathing cue: Ruhig atmen und Blick auf den nächsten Tritt richten.
Tempo cue: Ein Reifen nach dem anderen.
Coaching cues: Nächsten Tritt sehen; Reifen vollständig verlassen
Quality criteria: Jeder Fuß landet sichtbar und kontrolliert in der vorgesehenen Zone.
Common mistakes and corrections: Der Fuß landet auf einer unsicheren Reifen- oder Zwischenfläche. → Tempo reduzieren und nur freigegebene Trittflächen verwenden.
Safety notes: Keine Gegenrichtung und keine Sprünge zwischen unsicheren Reifen.
Prerequisites: Sicheres Step-over.
Fallback: Bodenmarker.
Additional structured coaching: Obstacle configuration: Freigegebene Reifenstation, rutschfester Untergrund, eindeutige Trittfolge und freie Ausstiegszone.; approach: Vor dem Start Reifenlage und Abstand prüfen; keine Gegenrichtung in der Station.; execution: Einen Reifen nach dem anderen betreten oder übersteigen, Blick auf die nächste sichere Trittfläche.; exit: Letzten Reifen vollständig verlassen, stabilisieren und seitlich aussteigen.

English exercise reference
Name: Tire Obstacle Transit – OCRFRA
Summary: Step over or move through an approved tire station using fixed footholds and exit points.
Purpose: Combines footwork, orientation and controlled stepping over.
Setup: Approved tires, dry surface and marked exit.
Starting position: Stand stable before the first tire.
Ordered execution: 1. Check tire placement and the next foothold.
2. Enter or step over one tire at a time under control.
3. Clear the last tire, stabilise and exit.
Finish and reset: Fully clear the final tire and exit.
Breathing cue: Breathe steadily and look toward the next foothold.
Tempo cue: Use one tire at a time.
Coaching cues: See the next foothold; Fully clear each tire
Quality criteria: Each foot lands visibly and under control in the intended zone.
Common mistakes and corrections: The foot lands on an unstable tire or gap. → Reduce speed and use only approved footholds.
Safety notes: No opposing traffic and no jumps between uncertain tires.
Prerequisites: Safe step-over.
Fallback: Floor markers.
Additional structured coaching: Obstacle configuration: Approved tire station, non-slip surface, clear foot sequence and clear exit zone.; approach: Check tire placement and spacing before starting; no opposing traffic in the station.; execution: Enter or step over one tire at a time while looking toward the next safe foothold.; exit: Fully clear the last tire, stabilise and exit to the side.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/rig-run-interval-v1.webp','ec833411e60dcded60aac8b8e227a8a4b9b3984dab311d6053d2d04d423a386f',2172,724,'rig-run-interval','Rig & Run Interval',14,'087b4845cc7bbf578d3012065e3090a45f95bae217dd976a54d6755133b29368','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 0d5a622a-0bdf-42b7-91fc-6610294d8545

Category and type: ocr-skill; obstacle

Difficulty and safety context: advanced; risk high; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Hängen / Hang, Laufen / Run

German exercise reference
Name: Rig & Run Intervall
Summary: OCR-spezifische Technik- oder Hindernisübung.
Purpose: Übt eine Hindernisbewegung mit klarer Progression und sicherem Ausstieg.
Setup: Kurze Laufstrecke plus niedriges freigegebenes Rig; getrennte Zu- und Abgänge, Aufsicht an der Station.
Starting position: Erkläre Reihenfolge, Laufweg und Warteposition; starte nur bei freier Rig-Station.
Ordered execution: 1. Erkläre Reihenfolge, Laufweg und Warteposition; starte nur bei freier Rig-Station.
2. Laufe locker bis zur Markierung, wechsle gehend zum Rig und führe nur die freigegebene Hang- oder Traversevariante aus.
3. Steige kontrolliert ab, bestätige freie Station und gehe zurück; halte die Runde bei Technikverlust an.
Finish and reset: Steige kontrolliert ab, bestätige freie Station und gehe zurück; halte die Runde bei Technikverlust an.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Laufe locker bis zur Markierung, wechsle gehend zum Rig und führe nur die freigegebene Hang- oder Traversevariante aus. Steige kontrolliert ab, bestätige freie Station und gehe zurück; halte die Runde bei Technikverlust an.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Direkte Stationsaufsicht ist erforderlich. Anker, Griffpunkte und Fallschutz vor jedem Durchgang prüfen; nur eine Person auf der Station. Absteigen statt abspringen und bei Griffverlust, Schmerzen oder beschädigtem Gerät sofort stoppen.
Prerequisites: Kann kontrolliert laufen, sicher greifen und auf Aufforderung sofort absteigen.
Fallback: Lauf plus bodennahe Griffaufgabe oder lauf plus Seilzug im Sitzen.
Additional structured coaching: Obstacle configuration: Kurze Laufstrecke plus niedriges freigegebenes Rig; getrennte Zu- und Abgänge, Aufsicht an der Station.; approach: Erkläre Reihenfolge, Laufweg und Warteposition; starte nur bei freier Rig-Station.; execution: Laufe locker bis zur Markierung, wechsle gehend zum Rig und führe nur die freigegebene Hang- oder Traversevariante aus.; exit: Steige kontrolliert ab, bestätige freie Station und gehe zurück; halte die Runde bei Technikverlust an.

English exercise reference
Name: Rig & Run Interval
Summary: OCR-specific obstacle or technique drill.
Purpose: Practises an obstacle movement with a clear progression and safe exit.
Setup: Combine a short run with a low approved rig; separate entry/exit routes and supervise station.
Starting position: Explain sequence, route and waiting position; start only when the rig station is clear.
Ordered execution: 1. Explain sequence, route and waiting position; start only when the rig station is clear.
2. Run easily to the marker, walk to the rig and perform only the approved hang or traverse variation.
3. Dismount under control, confirm the station is clear and walk back; stop the round if technique is lost.
Finish and reset: Dismount under control, confirm the station is clear and walk back; stop the round if technique is lost.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Run easily to the marker, walk to the rig and perform only the approved hang or traverse variation. Dismount under control, confirm the station is clear and walk back; stop the round if technique is lost.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Direct station supervision is required. Check anchors, holds and fall protection before each turn; allow one person on the station. Dismount instead of jumping and stop for grip failure, pain or damaged equipment.
Prerequisites: Can run under control, grip safely and dismount immediately on request.
Fallback: Pair running with a ground-level grip task or seated rope pull.
Additional structured coaching: Obstacle configuration: Combine a short run with a low approved rig; separate entry/exit routes and supervise station.; approach: Explain sequence, route and waiting position; start only when the rig station is clear.; execution: Run easily to the marker, walk to the rig and perform only the approved hang or traverse variation.; exit: Dismount under control, confirm the station is clear and walk back; stop the round if technique is lost.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/rig-transition-v1.webp','758a186965a2af5a365ea3fd6527d14cfcf2952ebd1a20655beeb329fe6ed3ab',2149,732,'rig-transition','Rig Grip Transition',14,'b59dac6f21aeaf771d079263dbb7180af42963b6be175251fd9384fba27cdfeb','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a1d119cf-97a0-48c3-beae-7b114bfc61b0

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hängen / Hang

German exercise reference
Name: Rig Griffwechsel
Summary: Grip- und Rig-Übung mit Fokus auf kontrollierte OCR-Technik.
Purpose: Entwickelt Griffkraft und sicheres Bewegen am Rig in kleinen, kontrollierten Schritten.
Setup: Niedriges geprüftes Rig, Matte und markierte Warteposition; Trainer beaufsichtigt Griffwechsel einzeln.
Starting position: Beginne an einem niedrigen Griff mit Füßen nah am Boden und prüfe den nächsten Griff.
Ordered execution: 1. Beginne an einem niedrigen Griff mit Füßen nah am Boden und prüfe den nächsten Griff.
2. Belaste den Zielgriff zuerst mit einer Hand; wechsle erst nach sicherem Halt die zweite Hand.
3. Setze Füße ab, prüfe den Griff und verlasse die Matte nach Freigabe.
Finish and reset: Setze Füße ab, prüfe den Griff und verlasse die Matte nach Freigabe.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Belaste den Zielgriff zuerst mit einer Hand; wechsle erst nach sicherem Halt die zweite Hand. Setze Füße ab, prüfe den Griff und verlasse die Matte nach Freigabe.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Direkte Stationsaufsicht ist erforderlich. Anker, Griffpunkte und Fallschutz vor jedem Durchgang prüfen; nur eine Person auf der Station. Absteigen statt abspringen und bei Griffverlust, Schmerzen oder beschädigtem Gerät sofort stoppen.
Prerequisites: Beherrscht stabilen Hang und kann Füße zum Entlasten sicher aufsetzen.
Fallback: Griffwechsel an zwei bodennahen Griffen mit dauerhaftem Fußkontakt.
Additional structured coaching: Obstacle configuration: Niedriges geprüftes Rig, Matte und markierte Warteposition; Trainer beaufsichtigt Griffwechsel einzeln.; approach: Beginne an einem niedrigen Griff mit Füßen nah am Boden und prüfe den nächsten Griff.; execution: Belaste den Zielgriff zuerst mit einer Hand; wechsle erst nach sicherem Halt die zweite Hand.; exit: Setze Füße ab, prüfe den Griff und verlasse die Matte nach Freigabe.

English exercise reference
Name: Rig Grip Transition
Summary: Grip and rig drill focused on controlled OCR technique.
Purpose: Develops grip strength and controlled movement on the rig.
Setup: Use a low inspected rig, mat and marked waiting spot; coach supervises individual grip changes.
Starting position: Start from a low hold with feet near the floor and check the next hold.
Ordered execution: 1. Start from a low hold with feet near the floor and check the next hold.
2. Load the target hold with one hand first; move the second hand only after the first is secure.
3. Place feet down, check the hold and leave the mat when cleared.
Finish and reset: Place feet down, check the hold and leave the mat when cleared.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Load the target hold with one hand first; move the second hand only after the first is secure. Place feet down, check the hold and leave the mat when cleared.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Direct station supervision is required. Check anchors, holds and fall protection before each turn; allow one person on the station. Dismount instead of jumping and stop for grip failure, pain or damaged equipment.
Prerequisites: Has mastered a stable hang and can place feet down to unload safely.
Fallback: Practise transfers between two low holds with continuous foot contact.
Additional structured coaching: Obstacle configuration: Use a low inspected rig, mat and marked waiting spot; coach supervises individual grip changes.; approach: Start from a low hold with feet near the floor and check the next hold.; execution: Load the target hold with one hand first; move the second hand only after the first is secure.; exit: Place feet down, check the hold and leave the mat when cleared.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/ring-hang-v1.webp','04b8448ed0e8691e248578f7a7a3589c7faa65813c2aeed4c9f2f754c51f8363',2172,724,'ring-hang','Ring Hang',12,'e6ed39e752e2607fc9a0a14e9017ab109f269a1ae393cbf0e9d43cd0e3fed4d3','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 38b52345-c2e8-464c-a523-2a7318a581e7

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; moderate.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hängen / Hang

German exercise reference
Name: Ring Hang
Summary: Grip- und Rig-Übung mit Fokus auf kontrollierte OCR-Technik.
Purpose: Entwickelt Griffkraft und sicheres Bewegen am Rig in kleinen, kontrollierten Schritten.
Setup: Ringe gleich hoch, Anker geprüft und niedrig eingestellt; Matte und freie Abstiegfläche.
Starting position: Greife beide Ringe, prüfe gleiche Höhe und beginne mit Füßen am Boden.
Ordered execution: 1. Fasse die beiden gleich hohen Ringe mit langen Armen über Kopf, die Füße stehen auf der Matte.
2. Beuge die Knie leicht, bis die Füße knapp über der Matte schweben. Halte die Arme lang und hänge ruhig ohne Klimmzug.
3. Setze beide Füße auf, entlaste die Hände und lasse die Ringe nacheinander los.
Finish and reset: Setze die Füße auf und löse die Ringe nacheinander.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Verlagere kontrolliert Gewicht in die Hände; halte Ringe nah am Körper und vermeide Pendeln. Setze die Füße auf und löse die Ringe nacheinander.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Trainer prüft Gerät und Landefläche, lässt nacheinander starten und erinnert daran, vor Ermüdung kontrolliert abzusteigen.
Prerequisites: Kann Stütz oder Teilhang kontrolliert halten und sicher absteigen.
Fallback: Teilhang mit Fußkontakt oder Ringstütz mit elastischer Unterstützung.
Additional structured coaching: Obstacle configuration: Ringe gleich hoch, Anker geprüft und niedrig eingestellt; Matte und freie Abstiegfläche.; approach: Greife beide Ringe, prüfe gleiche Höhe und beginne mit Füßen am Boden.; execution: Verlagere kontrolliert Gewicht in die Hände; halte Ringe nah am Körper und vermeide Pendeln.; exit: Setze die Füße auf und löse die Ringe nacheinander.

English exercise reference
Name: Ring Hang
Summary: Grip and rig drill focused on controlled OCR technique.
Purpose: Develops grip strength and controlled movement on the rig.
Setup: Set rings level, inspect anchors and keep them low; use a mat and clear dismount area.
Starting position: Grip both rings, check equal height and begin with feet on the floor.
Ordered execution: 1. Stand on the mat with straight arms reaching overhead to two level rings.
2. Bend knees slightly to lift the feet barely off the mat. Hang still with arms fully extended overhead, without pulling up.
3. Plant both feet to unload the hands and release one ring at a time.
Finish and reset: Place feet down and release rings one at a time.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Shift weight into hands under control; keep rings close and avoid swinging. Place feet down and release rings one at a time.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Coach checks equipment and landing area, sends athletes one at a time and reminds them to dismount under control before fatigue.
Prerequisites: Can hold a support or partial hang and dismount safely.
Fallback: Use a foot-supported partial hang or ring support with elastic assistance.
Additional structured coaching: Obstacle configuration: Set rings level, inspect anchors and keep them low; use a mat and clear dismount area.; approach: Grip both rings, check equal height and begin with feet on the floor.; execution: Shift weight into hands under control; keep rings close and avoid swinging.; exit: Place feet down and release rings one at a time.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/ring-row-v1.webp','a760d4b07cb7a7093fd2c29e6c5a9d0dccee9bff0933c37a117d1e0f1707e4d1',2172,724,'ring-row','Ring Row',12,'a69adaf00f9a351fb4341ca573bc6eff6b4ba5f91877c2fefdd523be56083009','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: caf8a8a3-9ad8-457d-a170-fb30ce97becf

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; moderate.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hängen / Hang

German exercise reference
Name: Ring Row
Summary: Grip- und Rig-Übung mit Fokus auf kontrollierte OCR-Technik.
Purpose: Entwickelt Griffkraft und sicheres Bewegen am Rig in kleinen, kontrollierten Schritten.
Setup: Ringe sicher verankern und auf Brusthöhe einstellen; Boden frei und nicht rutschig.
Starting position: Greife die Ringe, gehe mit den Füßen vor und lehne dich nur leicht zurück.
Ordered execution: 1. Greife die Ringe, gehe mit den Füßen vor und lehne dich nur leicht zurück.
2. Ziehe Brust zwischen die Ringe, halte Körper gerade und führe die Arme kontrolliert zurück.
3. Stelle dich aufrecht, gehe zurück und löse die Ringe im Stand.
Finish and reset: Stelle dich aufrecht, gehe zurück und löse die Ringe im Stand.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Ziehe Brust zwischen die Ringe, halte Körper gerade und führe die Arme kontrolliert zurück. Stelle dich aufrecht, gehe zurück und löse die Ringe im Stand.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Trainer prüft Gerät und Landefläche, lässt nacheinander starten und erinnert daran, vor Ermüdung kontrolliert abzusteigen.
Prerequisites: Kann eine stabile Körperlinie in leichter Schräglage halten.
Fallback: Aufrechter Bandzug oder weniger Schräglage mit Füßen näher an den Ringen.
Additional structured coaching: Obstacle configuration: Ringe sicher verankern und auf Brusthöhe einstellen; Boden frei und nicht rutschig.; approach: Greife die Ringe, gehe mit den Füßen vor und lehne dich nur leicht zurück.; execution: Ziehe Brust zwischen die Ringe, halte Körper gerade und führe die Arme kontrolliert zurück.; exit: Stelle dich aufrecht, gehe zurück und löse die Ringe im Stand.

English exercise reference
Name: Ring Row
Summary: Grip and rig drill focused on controlled OCR technique.
Purpose: Develops grip strength and controlled movement on the rig.
Setup: Anchor rings securely at chest height; keep floor clear and non-slip.
Starting position: Grip rings, walk feet forward and lean back only slightly.
Ordered execution: 1. Grip rings, walk feet forward and lean back only slightly.
2. Pull chest between rings, keep body straight and lower arms under control.
3. Stand upright, step back and release rings while standing.
Finish and reset: Stand upright, step back and release rings while standing.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Pull chest between rings, keep body straight and lower arms under control. Stand upright, step back and release rings while standing.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Coach checks equipment and landing area, sends athletes one at a time and reminds them to dismount under control before fatigue.
Prerequisites: Can hold a stable body line at a shallow angle.
Fallback: Use an upright band row or reduce the lean by moving feet closer to rings.
Additional structured coaching: Obstacle configuration: Anchor rings securely at chest height; keep floor clear and non-slip.; approach: Grip rings, walk feet forward and lean back only slightly.; execution: Pull chest between rings, keep body straight and lower arms under control.; exit: Stand upright, step back and release rings while standing.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/ring-traverse-v1.webp','8802d6c30cc21f6d3c825d4e538a2b3fe1213693972e24054aa21e15432e154c',2172,724,'ring-traverse','Ring Traverse',14,'0b7a525b504815a05bb4a04186c0b30b1d2576dc9cb40e1fa0a766f7f09b5e3b','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b7500739-8fb7-4c5b-aa12-b2c1aa453996

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hängen / Hang

German exercise reference
Name: Ring Traverse
Summary: Grip- und Rig-Übung mit Fokus auf kontrollierte OCR-Technik.
Purpose: Entwickelt Griffkraft und sicheres Bewegen am Rig in kleinen, kontrollierten Schritten.
Setup: Ringe niedrig, dicht genug für erreichbare Übergänge, Anker und Fallschutz geprüft; nur eine Person auf dem Abschnitt.
Starting position: Warte bis der Abschnitt frei ist; greife den ersten Ring aus stabilem Stand.
Ordered execution: 1. Warte bis der Abschnitt frei ist; greife den ersten Ring aus stabilem Stand.
2. Bewege eine Hand zum nächsten Ring, stabilisiere den Griff und folge erst dann mit der anderen.
3. Erreiche den Endmarker, setze Füße auf und gehe seitlich aus dem Fallbereich.
Finish and reset: Erreiche den Endmarker, setze Füße auf und gehe seitlich aus dem Fallbereich.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewege eine Hand zum nächsten Ring, stabilisiere den Griff und folge erst dann mit der anderen. Erreiche den Endmarker, setze Füße auf und gehe seitlich aus dem Fallbereich.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Direkte Stationsaufsicht ist erforderlich. Anker, Griffpunkte und Fallschutz vor jedem Durchgang prüfen; nur eine Person auf der Station. Absteigen statt abspringen und bei Griffverlust, Schmerzen oder beschädigtem Gerät sofort stoppen.
Prerequisites: Kann kontrolliert hängen, einzeln umgreifen und jederzeit sicher absteigen.
Fallback: Bodennahes Umgreifen an festen Griffen oder unterstütztes Ringhangeln.
Additional structured coaching: Obstacle configuration: Ringe niedrig, dicht genug für erreichbare Übergänge, Anker und Fallschutz geprüft; nur eine Person auf dem Abschnitt.; approach: Warte bis der Abschnitt frei ist; greife den ersten Ring aus stabilem Stand.; execution: Bewege eine Hand zum nächsten Ring, stabilisiere den Griff und folge erst dann mit der anderen.; exit: Erreiche den Endmarker, setze Füße auf und gehe seitlich aus dem Fallbereich.

English exercise reference
Name: Ring Traverse
Summary: Grip and rig drill focused on controlled OCR technique.
Purpose: Develops grip strength and controlled movement on the rig.
Setup: Set rings low and close enough for reachable transfers; inspect anchors and fall protection; one person per section.
Starting position: Wait until the section is clear; take the first ring from a stable stance.
Ordered execution: 1. Wait until the section is clear; take the first ring from a stable stance.
2. Move one hand to the next ring, stabilise the grip and only then follow with the other.
3. Reach the end marker, place feet down and leave the fall zone to the side.
Finish and reset: Reach the end marker, place feet down and leave the fall zone to the side.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Move one hand to the next ring, stabilise the grip and only then follow with the other. Reach the end marker, place feet down and leave the fall zone to the side.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Direct station supervision is required. Check anchors, holds and fall protection before each turn; allow one person on the station. Dismount instead of jumping and stop for grip failure, pain or damaged equipment.
Prerequisites: Can hang under control, move one hand at a time and dismount safely at any point.
Fallback: Practise low hand transfers on fixed holds or assisted ring traversal.
Additional structured coaching: Obstacle configuration: Set rings low and close enough for reachable transfers; inspect anchors and fall protection; one person per section.; approach: Wait until the section is clear; take the first ring from a stable stance.; execution: Move one hand to the next ring, stabilise the grip and only then follow with the other.; exit: Reach the end marker, place feet down and leave the fall zone to the side.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/club-rotating-rig-elements-v1.webp','56773efb43b9e452ec6042f6284a146a3c13e0597de4ccd088557488812987ff',2172,724,'club-rotating-rig-elements','Rotierende Rig-Elemente – OCRFRA',16,'65df1ce1e8bcfb561d77e1edc093e83735446d5deb6753214077be14552e051b','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 279cf676-49c7-4b71-974e-28b39eb43148

Category and type: ocr-skill; obstacle

Difficulty and safety context: advanced; risk high; minimum age 16; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, primary: Schultern / Shoulders, secondary: Core / Core

Movement patterns: Rumpf stabilisieren / Brace, Hängen / Hang, Schwingen / Swing

German exercise reference
Name: Rotierende Rig-Elemente – OCRFRA
Summary: Übe den Übergang zwischen freigegebenen rotierenden Rig-Elementen mit ruhigem Griff und kontrolliertem Abstieg.
Purpose: Entwickelt Griffkontrolle und Orientierung an rotierenden Elementen.
Setup: Geprüfte Elemente, Fallschutz und gesperrte Pendelzone.
Starting position: Seitlich warten und erst auf Freigabe greifen.
Ordered execution: 1. Rotation und freie Pendelzone prüfen.
2. Ein Element greifen und die Bewegung kontrolliert mitgehen.
3. Am markierten Ausgang mit Bodenkontakt lösen.
Finish and reset: Rotation mitgehen, ohne zusätzlichen Schwung zu erzeugen.
Breathing cue: Vor dem Griff ausatmen und nicht pressen.
Tempo cue: Langsam und Element für Element.
Coaching cues: Rotation nicht verstärken; Stoppsignal beachten
Quality criteria: Der Griff bleibt geschlossen und die Pendelzone frei.
Common mistakes and corrections: Zusätzlicher Schwung wird aktiv erzeugt. → Absteigen, Zone prüfen und mit statischem Hang regressieren.
Safety notes: Direkte Aufsicht; bei Kontrollverlust sofort absteigen.
Prerequisites: Aktiver Hang und Stoppsignal.
Fallback: Ring-Hang.
Additional structured coaching: Obstacle configuration: Geprüfte rotierende Rig-Elemente, Fallschutz, direkte Aufsicht und gesperrte Pendelzone.; approach: Seitlich warten, Rotation beobachten und nur auf Trainerfreigabe greifen.; execution: Ein Element nach dem anderen greifen, Rotation kontrolliert mitgehen und den Körper nicht aktiv in Schwung bringen.; exit: Am vorgesehenen Ausstieg mit Bodenkontakt lösen; bei Kontrollverlust sofort abbrechen.

English exercise reference
Name: Rotating Rig Elements – OCRFRA
Summary: Practise transitions between approved rotating rig elements with a secure grip and controlled dismount.
Purpose: Develops grip control and orientation on rotating elements.
Setup: Inspected elements, fall protection and closed swing zone.
Starting position: Wait to the side and grip only on clearance.
Ordered execution: 1. Check rotation and the clear swing zone.
2. Grip one element and follow the movement under control.
3. Release at the marked exit with ground contact.
Finish and reset: Follow the rotation without generating extra swing.
Breathing cue: Exhale before gripping and do not brace by holding breath.
Tempo cue: Move slowly, one element at a time.
Coaching cues: Do not add swing; Respect the stop signal
Quality criteria: Grip stays closed and the swing zone remains clear.
Common mistakes and corrections: Additional swing is actively generated. → Dismount, recheck the zone and regress to a static hang.
Safety notes: Direct supervision; dismount immediately if control is lost.
Prerequisites: Active hang and stop signal.
Fallback: Ring hang.
Additional structured coaching: Obstacle configuration: Inspected rotating rig elements, fall protection, direct supervision and closed swing zone.; approach: Wait to the side, observe the rotation and grip only on coach clearance.; execution: Take one element at a time, follow the rotation under control and do not generate extra swing.; exit: Release at the designated exit with ground contact; stop immediately if control is lost.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/game-route-puzzle-v1.webp','06cdb59ee26448655c8c914c06898946036c8401ec180972ccc860f9ddab901b',2172,724,'game-route-puzzle','Route Puzzle',12,'805dc692c40a2c5fb5ae0e87c307d712c6167f92dde7ad8b076756edd984d372','adult_man',4,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 4 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1ad55aab-5e50-43bf-a1b4-456ecf8214b6

Category and type: ocr-skill; game

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: low; moderate.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Core / Core

Movement patterns: Gemischte Bewegungsaufgabe / Mixed Movement, Laufen / Run

German exercise reference
Name: Routen-Puzzle
Summary: Teamspiel: Kurze Lauf- und Technikaufgaben liefern Hinweise, aus denen eine sichere Parcoursreihenfolge zusammengesetzt wird.
Purpose: Teamspiel: Kurze Lauf- und Technikaufgaben liefern Hinweise, aus denen eine sichere Parcoursreihenfolge zusammengesetzt wird.
Setup: Spielfläche, Start-/Wartezonen und Bewegungsrichtung klar markieren. Regeln und Stoppsignal vor dem Start demonstrieren.
Starting position: Alle starten hinter der Markierung mit freiem Blick auf den eigenen Bewegungsweg und warten auf das Signal.
Ordered execution: 1. Ziel, Spielfeld, Rollen und Stoppsignal kurz erklären; eine Proberunde ohne Zeitdruck durchführen.
2. Teams sammeln nacheinander Hinweiskarten an klaren Punkten. Erst wenn die Reihenfolge feststeht, wird der niedrige freigegebene Parcours ohne Zeitdruck gemeinsam durchlaufen.
3. Während der Runde Abstände halten, Rollen fair wechseln und nur freigegebene Wege bzw. Stationen benutzen.
4. Auf Stoppsignal vollständig anhalten, Ergebnis ohne Ausscheiden auswerten und für die nächste Runde sicher zurücksetzen.
Finish and reset: Auf Stoppsignal Bewegung kontrolliert beenden, Material zurücklegen und die Fläche für die nächste Runde ordnen.
Breathing cue: Gleichmäßig weiteratmen; Intensität so wählen, dass kurze Anweisungen verstanden werden.
Tempo cue: Saubere Wege und Regeln vor Geschwindigkeit; nach jedem Signal erst orientieren, dann beschleunigen.
Coaching cues: Erst schauen, dann bewegen; Fair wechseln und Abstand halten; Sauber vor schnell
Quality criteria: Regeln werden verstanden, Abstände bleiben erhalten und Aufgaben werden technisch kontrolliert statt hektisch ausgeführt.
Common mistakes and corrections: Das Spiel wird zum Sprint und Abstände gehen verloren. → Tempo reduzieren, Laufwege verbreitern und die Runde erst nach sicherer Neuordnung starten.; Einzelne Personen dominieren Rollen oder Entscheidungen. → Rollen nach jeder Runde verbindlich wechseln und Erfolg als Teamziel definieren.
Safety notes: Nur freigegebene Stationen nutzen, Abstände konsequent einhalten und bei Griff-/OCR-Aufgaben immer nur die erlaubte Personenzahl starten lassen.
Prerequisites: Stoppsignal und Spielfeldgrenzen verstehen; benötigte Grundbewegungen schmerzfrei ausführen können.
Fallback: Gleiche Spielidee ohne Zeitdruck als Geh-/Markierungsaufgabe mit vereinfachter Regel durchführen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Route Puzzle
Summary: Team game: short running and skill tasks reveal clues used to assemble a safe obstacle-course order.
Purpose: Team game: short running and skill tasks reveal clues used to assemble a safe obstacle-course order.
Setup: Clearly mark the play area, start/wait zones and direction of travel. Demonstrate the rules and stop signal before starting.
Starting position: Everyone starts behind the marker with a clear view of their movement path and waits for the signal.
Ordered execution: 1. Explain the goal, area, roles and stop signal; run one untimed practice round.
2. Teams collect clue cards one at a time from clear points. Once the sequence is assembled, the low approved course is completed together without time pressure.
3. During the round maintain spacing, rotate roles fairly and use approved routes/stations only.
4. Stop fully on the signal, review the result without elimination and reset safely for the next round.
Finish and reset: On the stop signal, finish under control, return equipment and reset the area for the next round.
Breathing cue: Keep breathing steadily; choose an intensity that still allows short instructions to be understood.
Tempo cue: Clean routes and rules before speed; orient first after each signal, then accelerate.
Coaching cues: Look first, then move; Rotate fairly and keep spacing; Quality before speed
Quality criteria: Rules are understood, spacing is maintained and tasks are performed with control rather than rushing.
Common mistakes and corrections: The game turns into a sprint and spacing is lost. → Reduce pace, widen routes and restart only after the area is safely reset.; Individual players dominate roles or decisions. → Rotate roles after every round and define success as a team outcome.
Safety notes: Use approved stations only, maintain spacing and allow only the approved number of people onto grip/OCR tasks.
Prerequisites: Understand the stop signal and play-area boundaries; be able to perform the required basic movements pain-free.
Fallback: Use the same game idea without time pressure as a walking/marker task with simplified rules.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/run-walk-interval-v1.webp','d1b95dcf7a6f27c898c3a38436b09083f2753b87e02e4980cc015277d3895896',2172,724,'run-walk-interval','Run-Walk Intervals',6,'1930261e21f2f20a3927b2e4311a0513ed0c5f4919afc2a6c5ebceca22640e8e','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 32d59cb9-6f84-4027-b5d4-57133d8017ff

Category and type: running; endurance

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Run-Walk-Intervalle
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Run-Walk-Intervalle: Wechsle an festen Zeit- oder Streckenpunkten; beschleunige nicht, um Gehpausen zu überspringen.
Setup: Lege eine passende, freie Route fest; prüfe Untergrund, Sicht und sichere Wendepunkte.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Wechsle an festen Zeit- oder Streckenpunkten; beschleunige nicht, um Gehpausen zu überspringen. RPE 2–5/10: laufe locker, gehe so lange, bis die Atmung wieder ruhig ist.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 2–5/10: laufe locker, gehe so lange, bis die Atmung wieder ruhig ist. Wechsle an festen Zeit- oder Streckenpunkten; beschleunige nicht, um Gehpausen zu überspringen.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Wechsle an festen Zeit- oder Streckenpunkten; beschleunige nicht, um Gehpausen zu überspringen. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Wechsle an festen Zeit- oder Streckenpunkten; beschleunige nicht, um Gehpausen zu überspringen. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: endurance; Intensität: RPE 2–5/10: laufe locker, gehe so lange, bis die Atmung wieder ruhig ist.; Technikfokus: Wechsle an festen Zeit- oder Streckenpunkten; beschleunige nicht, um Gehpausen zu überspringen.

English exercise reference
Name: Run-Walk Intervals
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Run-Walk Intervals: Switch at set time or distance points; do not speed up to skip walk breaks.
Setup: Choose an appropriate clear route; check footing, visibility and safe turn points.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Switch at set time or distance points; do not speed up to skip walk breaks. RPE 2–5/10: jog easily and walk until breathing settles.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 2–5/10: jog easily and walk until breathing settles. Switch at set time or distance points; do not speed up to skip walk breaks.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Switch at set time or distance points; do not speed up to skip walk breaks. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Switch at set time or distance points; do not speed up to skip walk breaks. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: endurance; intensity: RPE 2–5/10: jog easily and walk until breathing settles.; technique focus: Switch at set time or distance points; do not speed up to skip walk breaks.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/sandbag-squat-v1.webp','620951f60727d0526dcde7ff42289cb7bc51dcad0346845c315131aa542427d1',2172,724,'sandbag-squat','Sandbag Squat',14,'6a500d118480dd51ce6e8bc89ce15120cb5b5d5b0e63e486ae10be18d896e1e7','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 97806862-af70-4b3a-a73b-f58b74e4b300

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Kniebeuge / Squat

German exercise reference
Name: Sandbag Kniebeuge
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stehe schulterbreit und halte den leichten Sandsack dicht an der Brust.
2. Beuge Hüfte und Knie und bleibe mit beiden Füßen voll am Boden.
3. Drücke dich kontrolliert in den Stand, der Sack bleibt körpernah.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Sandbag Squat
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand shoulder-width apart hugging the light sandbag to the chest.
2. Bend hips and knees keeping both feet flat.
3. Press back to standing under control keeping the bag close.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/sandbag-target-throw-v1.webp','ac6cfe3b4ba3aadba179214debd8fb3836267dcf39d1408fcdd0922caab22ae1',2202,714,'sandbag-target-throw','Sandbag Target Throw',14,'2635b2e3206d739c38d3dcfd0d8433f2cb9042ec09a51d6e4570dc739fa59129','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2a74e00a-123e-44f3-a5ae-83513d74e693

Category and type: throw; skill

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Latissimus / Lats

Movement patterns: Werfen / Throw

German exercise reference
Name: Sandbag Zielwurf
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Prüfe Gerät und freie Sicherheitszone; richte eine klare Warte- und Bewegungsrichtung ein.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Halte den leichten geschlossenen Sandsack mit beiden Händen tief vor dem Körper und prüfe die freie Zielzone.
2. Strecke Knie und Hüfte und wirf den Sack auf das Signal beidhändig von unten ins markierte Feld.
3. Bleibe hinter der Linie und hole den Sack erst nach Freigabe.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Sandbag Target Throw
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Check equipment and the clear safety zone; set a waiting area and one-way movement.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Hold a light sealed sandbag low in both hands and check the clear target area.
2. On the signal extend hips and knees and throw the bag underhand with both hands into the marked area.
3. Stay behind the line and wait for the all-clear before collecting it.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/scapular-pullup-v1.webp','c6646ecb820a5db4e2a7d74497492497604c1e5052beafd6914c5dadf7b146d7',2172,724,'scapular-pullup','Scapular Pull-up',12,'530918b2bb01aaed559cf3379d33cab76e63745f7553a86848d32afc226b53a1','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 7125e115-8f0e-4702-a3a3-1450b0d54a05

Category and type: mobility; mobility

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: body weight / body weight (quantity 1), Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, primary: Hüfte / Hips, primary: Oberer Rücken / Upper Back

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Scapula Pull-up
Summary: Mobilitätsübung zur Bewegungsvorbereitung.
Purpose: Bereitet Gelenke kontrolliert auf die Bewegungen der Einheit vor.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Greife die geprüfte erreichbare Stange ohne Sprung, die Füße bleiben bodennah.
2. Ziehe die Schultern bei langen Armen leicht von den Ohren weg, sodass sich der Körper nur wenig hebt.
3. Senke den Körper kontrolliert und setze die Füße vor dem Loslassen auf.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Scapular Pull-up
Summary: Mobility drill for movement preparation.
Purpose: Prepares joints in a controlled way for the session movements.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Grip a checked reachable bar without jumping and keep the feet near the ground.
2. With straight arms draw the shoulders away from the ears to lift the body slightly.
3. Lower under control and plant the feet before releasing.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/scapular-pushup-v1.webp','b33c797e40621be0f0c6f3ec87a12acf1ae65480bc04cb5c1b7ae2dea0a7fc02',2172,724,'scapular-pushup','Scapular Push-up',10,'7645c73b38c8199ea1cbd29753aab31ee8b1c383b4ae57244b2d75169f01f8d9','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 029128cb-c046-499e-9e0e-2525e39efc54

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 10; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: body weight / body weight (quantity 1)

Primary and secondary body regions: primary: Brust / Chest, primary: Hüfte / Hips, primary: Schultern / Shoulders, primary: Trizeps / Triceps

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Scapula Push-up
Summary: Mobilitätsübung zur Bewegungsvorbereitung.
Purpose: Bereitet Gelenke kontrolliert auf die Bewegungen der Einheit vor.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Gehe in den hohen Stütz mit den Händen unter den Schultern.
2. Lass die Schulterblätter bei gestreckten Armen sanft zusammenrücken, der Brustkorb sinkt leicht.
3. Drücke den Boden weg, bis sich die Schulterblätter wieder voneinander entfernen.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Scapular Push-up
Summary: Mobility drill for movement preparation.
Purpose: Prepares joints in a controlled way for the session movements.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Start in a high plank with hands under shoulders.
2. Keep the elbows straight as the shoulder blades move gently together and the chest dips slightly.
3. Push the floor away to spread the shoulder blades again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/scapular-swing-v1.webp','4fcfe07a76711b567b4dc2478b160d1e14e9ffc3b44d69bb2abcd1aa55ea6a4c',2167,726,'scapular-swing','Scapular Swing',12,'8dc7d6e717220a18935b28c75617468e402c3a881a14f7c3653c1241674d0f9b','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 24b29a9a-72c3-415d-880d-0b92aeae4bf2

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; moderate.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hängen / Hang

German exercise reference
Name: Scapular Swing
Summary: Grip- und Rig-Übung mit Fokus auf kontrollierte OCR-Technik.
Purpose: Entwickelt Griffkraft und sicheres Bewegen am Rig in kleinen, kontrollierten Schritten.
Setup: Niedrige Stange, rutschfeste Landefläche und genügend Freiraum für kleine Bewegungen.
Starting position: Greife stabil, beginne im aktiven Hang und halte die Bewegung zunächst sehr klein.
Ordered execution: 1. Greife stabil, beginne im aktiven Hang und halte die Bewegung zunächst sehr klein.
2. Bewege den Brustkorb wenige Zentimeter vor und zurück aus den Schultern; kein kräftiges Kipping.
3. Stoppe die Bewegung, setze Füße auf und löse den Griff kontrolliert.
Finish and reset: Stoppe die Bewegung, setze Füße auf und löse den Griff kontrolliert.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewege den Brustkorb wenige Zentimeter vor und zurück aus den Schultern; kein kräftiges Kipping. Stoppe die Bewegung, setze Füße auf und löse den Griff kontrolliert.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Trainer prüft Gerät und Landefläche, lässt nacheinander starten und erinnert daran, vor Ermüdung kontrolliert abzusteigen.
Prerequisites: Kann aktiven Hang halten und Spannung vor Kontrollverlust lösen.
Fallback: Aktive Schulterblattbewegung mit Füßen gestützt im Stand.
Additional structured coaching: Obstacle configuration: Niedrige Stange, rutschfeste Landefläche und genügend Freiraum für kleine Bewegungen.; approach: Greife stabil, beginne im aktiven Hang und halte die Bewegung zunächst sehr klein.; execution: Bewege den Brustkorb wenige Zentimeter vor und zurück aus den Schultern; kein kräftiges Kipping.; exit: Stoppe die Bewegung, setze Füße auf und löse den Griff kontrolliert.

English exercise reference
Name: Scapular Swing
Summary: Grip and rig drill focused on controlled OCR technique.
Purpose: Develops grip strength and controlled movement on the rig.
Setup: Use a low bar, non-slip landing and enough clearance for small movements.
Starting position: Take a secure grip, begin in an active hang and keep movement very small initially.
Ordered execution: 1. Take a secure grip, begin in an active hang and keep movement very small initially.
2. Move chest a few centimetres forward and back through shoulders; avoid forceful kipping.
3. Stop movement, place feet down and release grip under control.
Finish and reset: Stop movement, place feet down and release grip under control.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Move chest a few centimetres forward and back through shoulders; avoid forceful kipping. Stop movement, place feet down and release grip under control.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Coach checks equipment and landing area, sends athletes one at a time and reminds them to dismount under control before fatigue.
Prerequisites: Can hold an active hang and release before losing control.
Fallback: Practise active scapular movement standing with feet supported.
Additional structured coaching: Obstacle configuration: Use a low bar, non-slip landing and enough clearance for small movements.; approach: Take a secure grip, begin in an active hang and keep movement very small initially.; execution: Move chest a few centimetres forward and back through shoulders; avoid forceful kipping.; exit: Stop movement, place feet down and release grip under control.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/incline-wall-run-v1.webp','023d738c6f0aa5dbc275843f076d08055fa8e32198c353f47a103bcdd4238b79',2172,724,'incline-wall-run','Incline Wall Run',14,'7af7b09ce0378a5c41b3256bbe14c056b467a4ab828f06cccbebacfb69cc6679','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 93a1473d-1e05-421d-a99c-e45fe794a066

Category and type: ocr-skill; obstacle

Difficulty and safety context: advanced; risk high; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Wand / Wall / Wall (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Klettern / Climb, Laufen / Run

German exercise reference
Name: Schrägwand anlaufen
Summary: OCR-spezifische Technik- oder Hindernisübung.
Purpose: Übt eine Hindernisbewegung mit klarer Progression und sicherem Ausstieg.
Setup: Gering geneigte, rutschfeste und freigegebene Trainingsfläche; freie Anlauf-, Auslauf- und Seitenzone.
Starting position: Starte aus kurzem Geh- oder Jogginganlauf; Trainer steht seitlich außerhalb der Laufspur.
Ordered execution: 1. Starte aus kurzem Geh- oder Jogginganlauf; Trainer steht seitlich außerhalb der Laufspur.
2. Setze einen Fuß nach dem anderen auf die Schräge, halte den Körper nah an der Fläche und steige nur bis zur markierten niedrigen Höhe.
3. Steige kontrolliert zurück oder über den ausgewiesenen seitlichen Ausgang ab; nicht abspringen.
Finish and reset: Steige kontrolliert zurück oder über den ausgewiesenen seitlichen Ausgang ab; nicht abspringen.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Setze einen Fuß nach dem anderen auf die Schräge, halte den Körper nah an der Fläche und steige nur bis zur markierten niedrigen Höhe. Steige kontrolliert zurück oder über den ausgewiesenen seitlichen Ausgang ab; nicht abspringen.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Direkte Stationsaufsicht ist erforderlich. Anker, Griffpunkte und Fallschutz vor jedem Durchgang prüfen; nur eine Person auf der Station. Absteigen statt abspringen und bei Griffverlust, Schmerzen oder beschädigtem Gerät sofort stoppen.
Prerequisites: Kann auf ebenem Boden abbremsen und sicher gehen; beginnt ohne Sprung- oder Kletterversuch.
Fallback: Step-ups an einer niedrigen schrägen Fläche ohne Anlauf.
Additional structured coaching: Obstacle configuration: Gering geneigte, rutschfeste und freigegebene Trainingsfläche; freie Anlauf-, Auslauf- und Seitenzone.; approach: Starte aus kurzem Geh- oder Jogginganlauf; Trainer steht seitlich außerhalb der Laufspur.; execution: Setze einen Fuß nach dem anderen auf die Schräge, halte den Körper nah an der Fläche und steige nur bis zur markierten niedrigen Höhe.; exit: Steige kontrolliert zurück oder über den ausgewiesenen seitlichen Ausgang ab; nicht abspringen.

English exercise reference
Name: Incline Wall Run
Summary: OCR-specific obstacle or technique drill.
Purpose: Practises an obstacle movement with a clear progression and safe exit.
Setup: Use an approved gently inclined non-slip surface with clear approach, run-out and side zones.
Starting position: Start from a short walk or jog; coach stands to the side outside the lane.
Ordered execution: 1. Start from a short walk or jog; coach stands to the side outside the lane.
2. Place one foot at a time on the incline, stay close to the surface and climb only to the marked low height.
3. Descend under control or use the marked side exit; do not jump down.
Finish and reset: Descend under control or use the marked side exit; do not jump down.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Place one foot at a time on the incline, stay close to the surface and climb only to the marked low height. Descend under control or use the marked side exit; do not jump down.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Direct station supervision is required. Check anchors, holds and fall protection before each turn; allow one person on the station. Dismount instead of jumping and stop for grip failure, pain or damaged equipment.
Prerequisites: Can decelerate on level ground and walk safely; no jumping or climbing attempt at first.
Fallback: Use step-ups on a low incline without a run-up.
Additional structured coaching: Obstacle configuration: Use an approved gently inclined non-slip surface with clear approach, run-out and side zones.; approach: Start from a short walk or jog; coach stands to the side outside the lane.; execution: Place one foot at a time on the incline, stay close to the surface and climb only to the marked low height.; exit: Descend under control or use the marked side exit; do not jump down.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/shoulder-crossbody-stretch-v1.webp','1a44155b6562e37dcfeaadc33b1bc7d68f06bbf40bce25171cc8ce6e178fa1d0',2172,724,'shoulder-crossbody-stretch','Cross-Body Shoulder Stretch',8,'8ec03c59c4deb89f61f39bf13cf34678df5130b4fa7bca6c14ba3f8546f2adfa','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a780a8f5-edbf-43ad-8d7f-851172a78da6

Category and type: cooldown; recovery

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Schulter Cross-Body Stretch
Summary: Cooldown-, Mobility- oder Regenerationsübung.
Purpose: Senkt das Tempo und unterstützt ruhige Atmung und Beweglichkeit nach der Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stehe aufrecht und führe einen Arm quer vor die Brust.
2. Stütze den Oberarm mit der anderen Hand und führe ihn bei lockerer Schulter sanft näher zur Brust.
3. Löse den Griff und wechsle die Seite.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Cross-Body Shoulder Stretch
Summary: Cooldown, mobility or recovery drill.
Purpose: Reduces effort and supports calm breathing and mobility after training.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand upright and bring one arm across the chest.
2. Support the upper arm with the other hand and draw it gently closer with the shoulder relaxed.
3. Release and switch sides.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/rope-grip-hold-v1.webp','0f87aa684424b979d595f4ca35026f73ac8a362e1563589fa5f66914a868f50c',2148,732,'rope-grip-hold','Rope Grip Hold',12,'52c5253c006bf4cded47e36be900d3d2653db58f0920fc6c2cbf3f1bf118db3b','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 809d35e9-02f5-442a-ac25-2556a0e08b77

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; moderate.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Seil / Rope (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hängen / Hang

German exercise reference
Name: Seilgriff halten
Summary: Grip- und Rig-Übung mit Fokus auf kontrollierte OCR-Technik.
Purpose: Entwickelt Griffkraft und sicheres Bewegen am Rig in kleinen, kontrollierten Schritten.
Setup: Dickes unbeschädigtes Seil an niedrigem geprüften Anker; Matte, freier Stand und kein Kletterversuch.
Starting position: Stelle dich nah an das Seil, greife auf Brusthöhe und lasse die Füße fest am Boden.
Ordered execution: 1. Stelle dich nah an das Seil, greife auf Brusthöhe und lasse die Füße fest am Boden.
2. Ziehe das Seil leicht zu dir und halte nur so stark, dass Handgelenke und Schultern ruhig bleiben.
3. Löse die Spannung, öffne die Hände und gehe vom Seil zurück.
Finish and reset: Löse die Spannung, öffne die Hände und gehe vom Seil zurück.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Ziehe das Seil leicht zu dir und halte nur so stark, dass Handgelenke und Schultern ruhig bleiben. Löse die Spannung, öffne die Hände und gehe vom Seil zurück.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Trainer prüft Gerät und Landefläche, lässt nacheinander starten und erinnert daran, vor Ermüdung kontrolliert abzusteigen.
Prerequisites: Kann Griffkraft dosieren und vor Ermüdung selbstständig absetzen.
Fallback: Kurze Haltezeit am Seil im Sitzen oder Handtuchgriff im Stand.
Additional structured coaching: Obstacle configuration: Dickes unbeschädigtes Seil an niedrigem geprüften Anker; Matte, freier Stand und kein Kletterversuch.; approach: Stelle dich nah an das Seil, greife auf Brusthöhe und lasse die Füße fest am Boden.; execution: Ziehe das Seil leicht zu dir und halte nur so stark, dass Handgelenke und Schultern ruhig bleiben.; exit: Löse die Spannung, öffne die Hände und gehe vom Seil zurück.

English exercise reference
Name: Rope Grip Hold
Summary: Grip and rig drill focused on controlled OCR technique.
Purpose: Develops grip strength and controlled movement on the rig.
Setup: Use a thick undamaged rope on a low inspected anchor; mat and clear stance; no climbing attempt.
Starting position: Stand close to the rope, grip at chest height and keep feet planted.
Ordered execution: 1. Stand close to the rope, grip at chest height and keep feet planted.
2. Pull rope lightly toward you and hold only as firmly as needed to keep wrists and shoulders steady.
3. Release tension, open hands and step away from the rope.
Finish and reset: Release tension, open hands and step away from the rope.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Pull rope lightly toward you and hold only as firmly as needed to keep wrists and shoulders steady. Release tension, open hands and step away from the rope.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Coach checks equipment and landing area, sends athletes one at a time and reminds them to dismount under control before fatigue.
Prerequisites: Can dose grip effort and release before fatigue.
Fallback: Use a short seated rope hold or standing towel grip.
Additional structured coaching: Obstacle configuration: Use a thick undamaged rope on a low inspected anchor; mat and clear stance; no climbing attempt.; approach: Stand close to the rope, grip at chest height and keep feet planted.; execution: Pull rope lightly toward you and hold only as firmly as needed to keep wrists and shoulders steady.; exit: Release tension, open hands and step away from the rope.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/lateral-bar-traverse-v1.webp','51f896e89ed44c1feb4bee2adca46d48636d419838d00e068c9935fc8f895aa0',2172,724,'lateral-bar-traverse','Lateral Bar Traverse',14,'4c519ba0a3bad29ac5177d991fad6379a489e460b243d1ce51f1ddf5d631ea58','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: cf90151e-7262-4bf4-a42f-d72ee4888521

Category and type: grip-rig; strength

Difficulty and safety context: advanced; risk high; minimum age 14; supervision direct.

Impact and coordination: low; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hängen / Hang

German exercise reference
Name: Seitliches Hangeln
Summary: Grip- und Rig-Übung mit Fokus auf kontrollierte OCR-Technik.
Purpose: Entwickelt Griffkraft und sicheres Bewegen am Rig in kleinen, kontrollierten Schritten.
Setup: Niedrige feste Querstrecke mit Matten und markierten Seiten; Station nacheinander nutzen.
Starting position: Greife die Stange seitlich und stelle Füße so, dass du jederzeit entlasten kannst.
Ordered execution: 1. Greife die Stange seitlich und stelle Füße so, dass du jederzeit entlasten kannst.
2. Löse immer nur eine Hand, setze sie seitlich um und stabilisiere vor dem nächsten Wechsel.
3. Erreiche den Endmarker, setze Füße auf und steige zur markierten Seite ab.
Finish and reset: Erreiche den Endmarker, setze Füße auf und steige zur markierten Seite ab.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Löse immer nur eine Hand, setze sie seitlich um und stabilisiere vor dem nächsten Wechsel. Erreiche den Endmarker, setze Füße auf und steige zur markierten Seite ab.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Direkte Stationsaufsicht ist erforderlich. Anker, Griffpunkte und Fallschutz vor jedem Durchgang prüfen; nur eine Person auf der Station. Absteigen statt abspringen und bei Griffverlust, Schmerzen oder beschädigtem Gerät sofort stoppen.
Prerequisites: Beherrscht den sicheren Teilhang und seitliches Umgreifen mit Fußhilfe.
Fallback: Seitliches Umgreifen im Teilhang mit dauerhaftem Fußkontakt.
Additional structured coaching: Obstacle configuration: Niedrige feste Querstrecke mit Matten und markierten Seiten; Station nacheinander nutzen.; approach: Greife die Stange seitlich und stelle Füße so, dass du jederzeit entlasten kannst.; execution: Löse immer nur eine Hand, setze sie seitlich um und stabilisiere vor dem nächsten Wechsel.; exit: Erreiche den Endmarker, setze Füße auf und steige zur markierten Seite ab.

English exercise reference
Name: Lateral Bar Traverse
Summary: Grip and rig drill focused on controlled OCR technique.
Purpose: Develops grip strength and controlled movement on the rig.
Setup: Use a low fixed traverse with mats and marked sides; take turns one at a time.
Starting position: Grip the bar side-on and position feet so you can unload at any time.
Ordered execution: 1. Grip the bar side-on and position feet so you can unload at any time.
2. Release one hand at a time, move it sideways and stabilise before the next transfer.
3. Reach the end marker, place feet down and dismount on the marked side.
Finish and reset: Reach the end marker, place feet down and dismount on the marked side.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Release one hand at a time, move it sideways and stabilise before the next transfer. Reach the end marker, place feet down and dismount on the marked side.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Direct station supervision is required. Check anchors, holds and fall protection before each turn; allow one person on the station. Dismount instead of jumping and stop for grip failure, pain or damaged equipment.
Prerequisites: Has mastered a safe partial hang and lateral hand transfer with foot support.
Fallback: Practise lateral transfers in a partial hang with continuous foot contact.
Additional structured coaching: Obstacle configuration: Use a low fixed traverse with mats and marked sides; take turns one at a time.; approach: Grip the bar side-on and position feet so you can unload at any time.; execution: Release one hand at a time, move it sideways and stabilise before the next transfer.; exit: Reach the end marker, place feet down and dismount on the marked side.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/hanging-oblique-knee-raise-v1.webp','f06dba3baffc7f6a71ef4d74f49de56b55f10705435140f42c7a3c1e31d791e0',2149,732,'hanging-oblique-knee-raise','Hanging Oblique Knee Raise',14,'260b3a0fb461865d129c570efb0a9fdbb0a7eeb3f9bc29c004d159cd0281eab3','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 34bfa097-3846-4963-8fa2-5cd1e276c8ff

Category and type: core; strength

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: low; complex.

Space and environment: medium; indoor suitable true; outdoor suitable true.

Equipment: Klimmzugstange / Pull-up Bar (quantity 1)

Primary and secondary body regions: primary: Core / Core, primary: Seitlicher Core / Obliques, secondary: Unterarme / Grip / Forearms / Grip

Movement patterns: Rumpf stabilisieren / Brace, Hängen / Hang, Rotieren / Rotate

German exercise reference
Name: Seitliches Knieheben im Hang
Summary: Ziehe die Knie leicht seitlich zur Körpermitte und verhindere ein Ausweichen des Oberkörpers.
Purpose: Trainiert seitliche Rumpfspannung und kontrollierte Rotation im Hang.
Setup: Nutze eine geprüfte Stange mit seitlich freiem Raum und klarer Rücklaufzone.
Starting position: Aktiver Hang, Knie zunächst unter dem Becken und Rumpf lang.
Ordered execution: 1. Aktiven Hang mit Knieposition unter dem Becken einnehmen.
2. Knie leicht zu einer Seite heben und den Rumpf kontrollieren.
3. Zur Mitte zurückkehren und die Seite wechseln.
Finish and reset: Knie zur Mitte zurückführen, Körper beruhigen und dann die Seite wechseln.
Breathing cue: Beim seitlichen Anheben ausatmen und beim Zurückführen einatmen.
Tempo cue: Kleine seitliche Bewegung ohne Verdrehen aus dem Schultergelenk.
Coaching cues: Aus der Mitte rotieren; Körper beruhigen
Quality criteria: Die Rotation kommt aus dem Rumpf, der Griff bleibt aktiv und die Rückkehr ist vollständig kontrolliert.
Common mistakes and corrections: Der ganze Körper pendelt seitlich. → Kniehub kleiner wählen und vor jedem Seitenwechsel zur Mitte zurückkehren.
Safety notes: Bei Schulter-, Rücken- oder Hüftschmerz abbrechen; keine Pendelbewegungen zulassen.
Prerequisites: Schmerzfreier aktiver Hang und kontrolliertes Knieheben.
Fallback: Supported Side Plank Knee oder Hanging Knee Raise.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Hanging Oblique Knee Raise
Summary: Draw the knees slightly to one side toward the trunk while keeping the upper body controlled.
Purpose: Trains lateral trunk tension and controlled rotation during a hang.
Setup: Use an inspected bar with clear lateral space and a defined return lane.
Starting position: Active hang with knees below the pelvis and a long trunk.
Ordered execution: 1. Take an active hang with knees below the pelvis.
2. Lift the knees slightly to one side while controlling the trunk.
3. Return to centre and change sides.
Finish and reset: Return the knees to centre, settle the body and then change sides.
Breathing cue: Exhale while lifting to the side and inhale while returning.
Tempo cue: Use a small lateral action without twisting from the shoulder.
Coaching cues: Rotate from the trunk; Settle the body
Quality criteria: Rotation comes from the trunk, the grip stays active and the return is fully controlled.
Common mistakes and corrections: The whole body swings sideways. → Use a smaller knee lift and return to centre before changing sides.
Safety notes: Stop for shoulder, back or hip pain; do not allow pendulum swings.
Prerequisites: Pain-free active hang and controlled knee lift.
Fallback: Supported Side Plank Knee or Hanging Knee Raise.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/lateral-shuffle-run-v1.webp','877678f776320ac74ad1fc5596381cc580b9c1e57206c67bf65b81a142f4267b',2172,724,'lateral-shuffle-run','Lateral Shuffle Run',8,'16ef22ce1f1cd18035a45eb162702fbbbeb2b5d4e532be17be0fa8915426f39b','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: b30d5971-d844-447e-aa0c-942809ba1cdf

Category and type: running; endurance

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Seitliches Lauf-Shuffle
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Seitliches Lauf-Shuffle: Bleib seitlich ausgerichtet, halte die Knie weich und stoße gleichmäßig vom äußeren Fuß ab.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Bleib seitlich ausgerichtet, halte die Knie weich und stoße gleichmäßig vom äußeren Fuß ab. RPE 2–4/10: kurze kontrollierte Bahnen; Füße kreuzen sich nicht.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 2–4/10: kurze kontrollierte Bahnen; Füße kreuzen sich nicht. Bleib seitlich ausgerichtet, halte die Knie weich und stoße gleichmäßig vom äußeren Fuß ab.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Bleib seitlich ausgerichtet, halte die Knie weich und stoße gleichmäßig vom äußeren Fuß ab. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Bleib seitlich ausgerichtet, halte die Knie weich und stoße gleichmäßig vom äußeren Fuß ab. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: technique; Intensität: RPE 2–4/10: kurze kontrollierte Bahnen; Füße kreuzen sich nicht.; Technikfokus: Bleib seitlich ausgerichtet, halte die Knie weich und stoße gleichmäßig vom äußeren Fuß ab.

English exercise reference
Name: Lateral Shuffle Run
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Lateral Shuffle Run: Stay side-on, keep knees soft and push evenly from the outside foot.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Stay side-on, keep knees soft and push evenly from the outside foot. RPE 2–4/10: use short controlled lanes; do not cross your feet.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 2–4/10: use short controlled lanes; do not cross your feet. Stay side-on, keep knees soft and push evenly from the outside foot.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Stay side-on, keep knees soft and push evenly from the outside foot. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Stay side-on, keep knees soft and push evenly from the outside foot. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: technique; intensity: RPE 2–4/10: use short controlled lanes; do not cross your feet.; technique focus: Stay side-on, keep knees soft and push evenly from the outside foot.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/lateral-shuffle-stick-v1.webp','a688cef6503e6fa44059a9544e1e741e26e715d298c4680fb26aa62d121fa0ae',2197,716,'lateral-shuffle-stick','Lateral Shuffle and Stick',8,'4d80a67f9333b9e82f8201fb1e405bea54015f7fd8279eb58d6b1fe18bbbffb6','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 772f5e95-75c4-4097-86c6-050f08344767

Category and type: balance-agility; skill

Difficulty and safety context: beginner; risk low; minimum age 8; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Sprunggelenke / Füße / Ankles / Feet, primary: Oberschenkel vorn / Quadriceps, secondary: Gesäß / Glutes

Movement patterns: Agilität / Richtungswechsel / Agility, Balancieren / Balance

German exercise reference
Name: Seitliches Shuffle mit Stopp
Summary: Bewege dich mit kurzen Seitwärtsschritten und stabilisiere nach dem Stoppsignal zwei Sekunden in einer athletischen Position.
Purpose: Schult seitliche Beschleunigung, kontrolliertes Abbremsen und stabile Fuß-/Kniepositionen für Richtungswechsel.
Setup: Markiere eine freie, ebene Spur von drei bis fünf Metern mit klarer Stopplinie.
Starting position: Athletischer Stand, Knie weich, Füße parallel und Blick in Bewegungsrichtung.
Ordered execution: 1. Starte athletisch hinter der Seitenlinie und prüfe die freie Spur.
2. Shuffle mit kurzen Schritten seitwärts, ohne die Füße zu kreuzen.
3. Bremse vor der Linie ab und halte zwei Sekunden stabil.
Finish and reset: Nach dem Stopp zwei Sekunden stabil bleiben, dann langsam zur Mitte zurückgehen.
Breathing cue: Während der Schritte gleichmäßig atmen; beim Abbremsen ausatmen.
Tempo cue: Kurze kontrollierte Schritte, kein Kreuzen der Füße; vor der Linie frühzeitig abbremsen.
Coaching cues: Füße nicht kreuzen; Stopp vor Tempo
Quality criteria: Nach dem Stoppsignal bleiben Knie über den Füßen, Oberkörper kontrolliert und beide Füße sicher belastet.
Common mistakes and corrections: Die Füße kreuzen oder der Stopp endet auf einem instabilen Bein. → Tempo reduzieren, Schritte verkürzen und den Stopp früher vorbereiten.
Safety notes: Nur auf trockenem, freiem Boden; Abstand zwischen Personen halten und keine maximalen Sprints verlangen.
Prerequisites: Sicheres Seitwärtsgehen und Stoppen ohne Gleichgewichtsverlust.
Fallback: Seitwärtsschritte zwischen zwei Markierungen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Lateral Shuffle and Stick
Summary: Move with short lateral steps and stabilise for two seconds in an athletic position after the stop cue.
Purpose: Trains lateral acceleration, controlled deceleration and stable foot and knee positions for direction changes.
Setup: Mark a clear level lane of three to five metres with an obvious stop line.
Starting position: Use an athletic stance with soft knees, parallel feet and eyes toward the movement direction.
Ordered execution: 1. Start in an athletic position behind the side line and check the clear lane.
2. Shuffle laterally with short steps without crossing the feet.
3. Decelerate before the line and hold a stable stop for two seconds.
Finish and reset: Hold the stop for two seconds, then walk calmly back toward the centre.
Breathing cue: Breathe evenly during the steps and exhale while decelerating.
Tempo cue: Use short controlled steps without crossing the feet; start slowing before the line.
Coaching cues: Do not cross the feet; Own the stop before speed
Quality criteria: After the stop cue the knees track over the feet, the trunk stays controlled and both feet are securely loaded.
Common mistakes and corrections: The feet cross or the stop finishes on an unstable leg. → Reduce speed, shorten the steps and prepare the stop earlier.
Safety notes: Use only a dry clear surface, keep spacing between athletes and do not demand maximal sprints.
Prerequisites: Able to side-step and stop safely without losing balance.
Fallback: Side steps between two markers.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/supported-side-plank-knee-v1.webp','7c1f389b4f8f9cc36fdb612c1dd6751976f3f00aa6523022ffeb4db2a703f8b8',2172,724,'supported-side-plank-knee','Supported Knee Side Plank',10,'8feb640f274f4957bac449e1623988a7b5b0e98b98b4ea4f41a1405a530a45ba','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 03f5e6c8-d789-48ef-ba5a-734f12055852

Category and type: core; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision normal.

Impact and coordination: low; moderate.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Core / Core, primary: Seitlicher Core / Obliques, secondary: Schultern / Shoulders

Movement patterns: Balancieren / Balance, Rumpf stabilisieren / Brace

German exercise reference
Name: Seitstütz auf dem Knie
Summary: Halte eine verkürzte Seitstützposition auf Unterarm und Knie mit gerader Linie von Schulter bis Knie.
Purpose: Trainiert seitliche Rumpfstabilität und Schulterkontrolle mit verkürztem Hebel.
Setup: Lege eine Matte auf ebenen Boden und halte seitlich genügend Platz frei.
Starting position: Seitlage auf Unterarm; unteres Knie gebeugt, Schulter über Ellbogen, oberes Bein lang oder ebenfalls gebeugt.
Ordered execution: 1. Setze den Unterarm unter die Schulter und beuge das untere Knie.
2. Hebe das Becken bis Schulter, Hüfte und Knie eine Linie bilden.
3. Halte kurz und senke das Becken kontrolliert ab.
Finish and reset: Becken langsam absetzen, Schulter lockern und erst dann die Seite wechseln.
Breathing cue: Ruhig weiteratmen; während der Haltephase nicht pressen.
Tempo cue: Becken kontrolliert anheben, Position halten und langsam absetzen.
Coaching cues: Ellbogen unter Schulter; Becken bleibt hoch
Quality criteria: Schulter, Becken und unteres Knie bilden eine stabile Linie ohne Wegsacken oder Verdrehen.
Common mistakes and corrections: Die Schulter sackt zum Ohr oder Becken kippt nach hinten. → Ellbogen neu ausrichten, Becken etwas tiefer und Position erneut aufbauen.
Safety notes: Ellbogen bleibt unter der Schulter; bei Schulter-, Hüft- oder Rückenschmerz abbrechen.
Prerequisites: Schmerzfreies Abstützen auf einem Unterarm.
Fallback: Seitlage mit leichtem Beckendruck in die Matte.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Supported Knee Side Plank
Summary: Hold a shortened side-plank position on forearm and knee with a straight line from shoulder to knee.
Purpose: Trains lateral trunk stability and shoulder control with a shortened lever.
Setup: Place a mat on level ground and keep enough clear space to the side.
Starting position: Lie on one side on the forearm; lower knee bent, shoulder over elbow, upper leg long or bent.
Ordered execution: 1. Place the forearm under the shoulder and bend the lower knee.
2. Lift the pelvis until shoulder, hip and knee form a line.
3. Hold briefly and lower the pelvis with control.
Finish and reset: Lower the pelvis slowly, relax the shoulder and only then change sides.
Breathing cue: Keep breathing normally and do not brace with a held breath.
Tempo cue: Lift the pelvis under control, hold, then lower slowly.
Coaching cues: Elbow under shoulder; Keep the pelvis lifted
Quality criteria: Shoulder, pelvis and lower knee form a stable line without sagging or rotation.
Common mistakes and corrections: The shoulder shrugs or the pelvis rolls backward. → Reset the elbow, lower the pelvis slightly and rebuild the position.
Safety notes: Keep the elbow under the shoulder; stop for shoulder, hip or back pain.
Prerequisites: Pain-free support on one forearm.
Fallback: Side-lying with gentle pelvic pressure into the mat.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/shuttle-run-v1.webp','b6120228e9c89f9cdc79b44d429a39bf111b18658e3b01a77b2153e18a901be8',2172,724,'shuttle-run','Shuttle Run',10,'938c5ec4dd182e42685d45c1f983515b113711bf3aa1fc211541ffd92896636c','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 603f4a32-a727-462a-bf2a-87dee130eff2

Category and type: running; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 10; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Shuttle Run / Pendellauf
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Shuttle Run / Pendellauf: Setze vor der Linie mehrere kurze Bremsschritte; drehe erst stabil und laufe dann zurück.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Setze vor der Linie mehrere kurze Bremsschritte; drehe erst stabil und laufe dann zurück. RPE 5–7/10: kontrollierte Pendelläufe mit vollständigem Abbremsen an jeder Linie.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 5–7/10: kontrollierte Pendelläufe mit vollständigem Abbremsen an jeder Linie. Setze vor der Linie mehrere kurze Bremsschritte; drehe erst stabil und laufe dann zurück.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Setze vor der Linie mehrere kurze Bremsschritte; drehe erst stabil und laufe dann zurück. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Setze vor der Linie mehrere kurze Bremsschritte; drehe erst stabil und laufe dann zurück. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: interval; Intensität: RPE 5–7/10: kontrollierte Pendelläufe mit vollständigem Abbremsen an jeder Linie.; Technikfokus: Setze vor der Linie mehrere kurze Bremsschritte; drehe erst stabil und laufe dann zurück.

English exercise reference
Name: Shuttle Run
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Shuttle Run: Take several short braking steps before the line; turn only when stable, then run back.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Take several short braking steps before the line; turn only when stable, then run back. RPE 5–7/10: controlled shuttles with a full deceleration at each line.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 5–7/10: controlled shuttles with a full deceleration at each line. Take several short braking steps before the line; turn only when stable, then run back.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Take several short braking steps before the line; turn only when stable, then run back. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Take several short braking steps before the line; turn only when stable, then run back. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: interval; intensity: RPE 5–7/10: controlled shuttles with a full deceleration at each line.; technique focus: Take several short braking steps before the line; turn only when stable, then run back.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/rope-pull-seated-v1.webp','29fb914f51947e4358eec28d13602c6cff611c8d75c87085446f5737514170b9',2172,724,'rope-pull-seated','Seated Rope Pull',12,'8c4c70397a7ccc6a7c514f450fca5e27524b31037bef28f87ddcdae24a53a2aa','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 21d2cc5a-dd21-4b31-9f5a-54351d3d61bf

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; moderate.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Seil / Rope (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hängen / Hang

German exercise reference
Name: Sitzender Seilzug
Summary: Grip- und Rig-Übung mit Fokus auf kontrollierte OCR-Technik.
Purpose: Entwickelt Griffkraft und sicheres Bewegen am Rig in kleinen, kontrollierten Schritten.
Setup: Seil und Anker prüfen; sitzende Position auf rutschfester Matte, freie Seilbahn ohne Schlaufen am Hals/Fuß.
Starting position: Setze dich mit leicht gebeugten Knien hin, greife das Seil und spanne es ohne Ruck.
Ordered execution: 1. Setze dich mit leicht gebeugten Knien hin, greife das Seil und spanne es ohne Ruck.
2. Ziehe Hand über Hand zum Körper, halte Brust aufrecht und gib das Seil kontrolliert zurück.
3. Lege das Seil spannungsfrei ab und stehe erst danach auf.
Finish and reset: Lege das Seil spannungsfrei ab und stehe erst danach auf.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Ziehe Hand über Hand zum Körper, halte Brust aufrecht und gib das Seil kontrolliert zurück. Lege das Seil spannungsfrei ab und stehe erst danach auf.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Trainer prüft Gerät und Landefläche, lässt nacheinander starten und erinnert daran, vor Ermüdung kontrolliert abzusteigen.
Prerequisites: Kann aufrecht sitzen und Last kontrolliert nachlassen.
Fallback: Leichter Bandzug im Sitzen oder Zug mit kürzerer Seilstrecke.
Additional structured coaching: Obstacle configuration: Seil und Anker prüfen; sitzende Position auf rutschfester Matte, freie Seilbahn ohne Schlaufen am Hals/Fuß.; approach: Setze dich mit leicht gebeugten Knien hin, greife das Seil und spanne es ohne Ruck.; execution: Ziehe Hand über Hand zum Körper, halte Brust aufrecht und gib das Seil kontrolliert zurück.; exit: Lege das Seil spannungsfrei ab und stehe erst danach auf.

English exercise reference
Name: Seated Rope Pull
Summary: Grip and rig drill focused on controlled OCR technique.
Purpose: Develops grip strength and controlled movement on the rig.
Setup: Inspect rope and anchor; sit on non-slip mat with a clear rope path and no loops near neck or feet.
Starting position: Sit with knees slightly bent, grip rope and take up slack without jerking.
Ordered execution: 1. Sit with knees slightly bent, grip rope and take up slack without jerking.
2. Pull hand over hand toward the body, stay upright and feed rope back under control.
3. Lay rope down slack before standing.
Finish and reset: Lay rope down slack before standing.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Pull hand over hand toward the body, stay upright and feed rope back under control. Lay rope down slack before standing.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Coach checks equipment and landing area, sends athletes one at a time and reminds them to dismount under control before fatigue.
Prerequisites: Can sit upright and release load under control.
Fallback: Use a light seated band row or a shorter rope pull.
Additional structured coaching: Obstacle configuration: Inspect rope and anchor; sit on non-slip mat with a clear rope path and no loops near neck or feet.; approach: Sit with knees slightly bent, grip rope and take up slack without jerking.; execution: Pull hand over hand toward the body, stay upright and feed rope back under control.; exit: Lay rope down slack before standing.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/club-slackline-v1.webp','c0e1bb917ce0d191ff66210336f8fb158d111940b87e31f1cb34fae7c54a53ef',2172,724,'club-slackline','Slackline – OCRFRA',10,'e025fbab99a29289a3d5df836fad6d79eade471e34dfbcb052c7dc629010165f','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 421f1f30-e349-4855-bc0d-fb3f2ec8c01c

Category and type: ocr-skill; obstacle

Difficulty and safety context: intermediate; risk medium; minimum age 10; supervision increased.

Impact and coordination: low; complex.

Space and environment: balance-area; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Sprunggelenke / Füße / Ankles / Feet, secondary: Core / Core, secondary: Oberschenkel vorn / Quadriceps

Movement patterns: Balancieren / Balance, Gehen / Walk

German exercise reference
Name: Slackline – OCRFRA
Summary: Trainiere Gleichgewicht und ruhige Gewichtsverlagerung auf einer freigegebenen Slackline.
Purpose: Schult ruhige Gewichtsverlagerung.
Setup: Befestigung, Spannung, Fallschutz und Seitenzone prüfen.
Starting position: Mit Trainerhilfe aufsteigen.
Ordered execution: 1. Befestigung und Spannung prüfen lassen.
2. Mit Hilfe aufsteigen und klein verlagern.
3. Seitlich absteigen und Bahn freigeben.
Finish and reset: Seitlich absteigen und Bahn freigeben.
Breathing cue: Ruhig ausatmen, nicht pressen.
Tempo cue: Kleine Gewichtsverlagerungen.
Coaching cues: Kleine Gewichtsverlagerung; Seitlich absteigen
Quality criteria: Stabiler Stand und kontrolliertes Absteigen.
Common mistakes and corrections: Die Person springt ungeplant von der Line. → Stoppsignal, seitlichen Abstieg und bodennahe Regression üben.
Safety notes: Höhe und Befestigung vor jedem Durchgang prüfen.
Prerequisites: Sicheres Stehen und Stoppsignal.
Fallback: Bodenlinie.
Additional structured coaching: Obstacle configuration: Freigegebene Slackline, geprüfte Befestigung, Fallschutz und freie Seitenzone.; approach: Seitlich warten, Spannung und Befestigung durch den Trainer prüfen lassen.; execution: Mit Hilfestellung aufsteigen, Blick auf einen festen Punkt richten und Gewichtsverlagerungen klein halten.; exit: Vor dem Absteigen stoppen, seitlich auf den Boden treten und Bahn freigeben.

English exercise reference
Name: Slackline – OCRFRA
Summary: Train balance and calm weight transfer on an approved slackline.
Purpose: Trains calm weight transfer.
Setup: Check anchors, tension, fall protection and side zone.
Starting position: Mount with coach support.
Ordered execution: 1. Have the anchors and tension checked.
2. Mount with support and use small shifts.
3. Dismount to the side and clear the lane.
Finish and reset: Dismount to the side and clear the lane.
Breathing cue: Exhale calmly without bracing.
Tempo cue: Use small weight shifts.
Coaching cues: Small weight shifts; Dismount to the side
Quality criteria: Stable standing and controlled dismount.
Common mistakes and corrections: The athlete jumps off the line unexpectedly. → Practise the stop signal, side dismount and a ground-level regression.
Safety notes: Check height and anchors before every turn.
Prerequisites: Stable stance and stop signal.
Fallback: Floor line.
Additional structured coaching: Obstacle configuration: Approved slackline, checked anchors, fall protection and clear side zone.; approach: Wait to the side and have the coach check tension and anchors.; execution: Mount with support, focus on a fixed point and keep weight shifts small.; exit: Stop before dismounting, step to the side and clear the lane.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/spear-target-drill-v1.webp','95ceb0c9b2d98ed7f81b51b367d09f7bbc23b90aa4986c1453a344545bce174b',2172,724,'spear-target-drill','Spear Target Drill',14,'70e333452162c9793bcbb59426a214ce01fe18ffc855d27d5a54c4dfb13acdee','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 71fdb679-a3bc-4e51-9e6f-1809bb53e813

Category and type: throw; skill

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: low; complex.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Speertrainer / Spear Trainer (quantity 1)

Primary and secondary body regions: primary: Schultern / Shoulders, secondary: Latissimus / Lats

Movement patterns: Werfen / Throw

German exercise reference
Name: Speer-Zielwurf Drill
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Prüfe Gerät und freie Sicherheitszone; richte eine klare Warte- und Bewegungsrichtung ein.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Warte mit dem weichen Übungsspeer hinter der Abwurflinie auf die Freigabe der leeren Wurfbahn.
2. Wirf den Übungsspeer auf das Signal zum vorgesehenen Ziel in der abgesperrten Bahn.
3. Bleibe hinter der Linie und warte auf das gemeinsame Rückholsignal.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Spear Target Drill
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Check equipment and the clear safety zone; set a waiting area and one-way movement.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Wait behind the throwing line with the soft practice spear until the empty lane is cleared.
2. On the signal throw the practice spear at the designated target in the closed lane.
3. Stay behind the line and wait for the group retrieval signal.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/ankle-rocker-mobility-v1.webp','86a858a6456b33217870321ed8a5fb1df565e62d4b293681f42e83d3e3624617',2172,724,'ankle-rocker-mobility','Ankle Rocker Mobility',6,'db5610c762690b75c7d6604da20090d0bcae163533db15ca49cfd497b8440476','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9a24819f-4405-4f36-9b7e-019a5ffb5a49

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Sprunggelenke / Füße / Ankles / Feet, secondary: Waden / Calves, secondary: Schienbein / Tibialis / Tibialis Anterior

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Sprunggelenk-Rocker
Summary: Schiebe das Knie im Stand kontrolliert über den Fuß nach vorn, während die Ferse vollständig am Boden bleibt.
Purpose: Verbessert kontrollierte Dorsalflexion für Kniebeuge, Landung, Lauf und Hindernisübergänge.
Setup: Stelle dich vor eine Wand oder Markierung auf rutschfesten Boden.
Starting position: Ein Fuß steht flach, Zehen zeigen nach vorn; das Knie ist weich und Ferse bleibt vollständig am Boden.
Ordered execution: 1. Stelle den Fuß flach und richte Knie und Zehen nach vorn.
2. Führe das Knie kontrolliert nach vorn, ohne die Ferse anzuheben.
3. Kehre zurück und wiederhole denselben schmerzfreien Bewegungsweg.
Finish and reset: Knie zurückführen, Fußdruck neu verteilen und die Seite nach der Serie wechseln.
Breathing cue: Ruhig ausatmen beim Vorführen des Knies und beim Zurückkehren einatmen.
Tempo cue: Langsam vor und zurück bewegen, ohne am Endpunkt zu federn.
Coaching cues: Ferse bleibt schwer; Knie folgt den Zehen
Quality criteria: Knie folgt über dem zweiten bis dritten Zeh und die Ferse bleibt während der gesamten Bewegung belastet.
Common mistakes and corrections: Die Ferse hebt ab oder das Knie fällt nach innen. → Fuß näher setzen und Knie über dem zweiten bis dritten Zeh führen.
Safety notes: Ferse darf nicht abheben; bei Schmerzen im Sprunggelenk Bewegungsweg verkürzen.
Prerequisites: Schmerzfreier Stand und belastbare Ferse.
Fallback: Gewichtsverlagerung im Stand ohne große Kniebewegung.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Ankle Rocker Mobility
Summary: Drive the knee forward over the foot under control while keeping the heel fully grounded.
Purpose: Improves controlled dorsiflexion for squatting, landing, running and obstacle transitions.
Setup: Stand facing a wall or marker on non-slip flooring.
Starting position: Keep one foot flat with toes forward, knee soft and heel fully grounded.
Ordered execution: 1. Place the foot flat with knee and toes facing forward.
2. Drive the knee forward under control without lifting the heel.
3. Return and repeat the same pain-free range.
Finish and reset: Bring the knee back, reset foot pressure and change sides after the set.
Breathing cue: Exhale as the knee moves forward and inhale while returning.
Tempo cue: Move slowly forward and back without bouncing at end range.
Coaching cues: Keep the heel heavy; Track the knee over the toes
Quality criteria: The knee tracks over the second to third toe and the heel remains loaded throughout.
Common mistakes and corrections: The heel lifts or the knee collapses inward. → Move the foot closer and track the knee over the second to third toe.
Safety notes: The heel must stay down; shorten the range for ankle pain.
Prerequisites: Pain-free standing and comfortable heel loading.
Fallback: Standing weight shift without a large knee excursion.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/ankle-rocks-v1.webp','f40c4772c4cae2ea6d1ffdd158cbcac56e8b7984d1e69a237e4d5d66be9a7f26',2172,724,'ankle-rocks','Ankle Rocks',6,'12ef363eda99e49cfb04332c5d41ca0abd4e7e017978126d940c9eb3580ff802','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c260592a-2219-482d-81b5-17fd6df662de

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Hüfte / Hips

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Sprunggelenk-Wippen
Summary: Mobilitätsübung zur Bewegungsvorbereitung.
Purpose: Bereitet Gelenke kontrolliert auf die Bewegungen der Einheit vor.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stehe stabil, beide Füße parallel.
2. Wippe langsam auf die Fußballen und nach dem Absenken vorsichtig zurück auf die Fersen.
3. Kehre zum Stand auf dem ganzen Fuß zurück.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Ankle Rocks
Summary: Mobility drill for movement preparation.
Purpose: Prepares joints in a controlled way for the session movements.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand steadily with feet parallel.
2. Rock slowly onto the balls of the feet, lower and gently shift back onto the heels.
3. Return to standing with both feet flat.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/bounding-v1.webp','49d4a98f0e9b2edcfc78d0c1717ce6db8c7959c7ad34d31090ac626dae50d848',2172,724,'bounding','Bounding',14,'84bf04aaa18db80443a884db7b753f3a1051dd76a018c07e34cfa4dc84c3b3fc','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c0e62279-e6ca-4d89-8885-105d5c83923e

Category and type: running; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: high; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Sprunglauf
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Sprunglauf: Nutze einen elastischen, nicht maximalen Abdruck und lande stabil unter dem Körper.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Nutze einen elastischen, nicht maximalen Abdruck und lande stabil unter dem Körper. RPE 4–6/10: wenige federnde Schritte mit voller Erholung; abbrechen, wenn Landungen laut werden.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 4–6/10: wenige federnde Schritte mit voller Erholung; abbrechen, wenn Landungen laut werden. Nutze einen elastischen, nicht maximalen Abdruck und lande stabil unter dem Körper.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Nutze einen elastischen, nicht maximalen Abdruck und lande stabil unter dem Körper. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Nutze einen elastischen, nicht maximalen Abdruck und lande stabil unter dem Körper. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: technique; Intensität: RPE 4–6/10: wenige federnde Schritte mit voller Erholung; abbrechen, wenn Landungen laut werden.; Technikfokus: Nutze einen elastischen, nicht maximalen Abdruck und lande stabil unter dem Körper.

English exercise reference
Name: Bounding
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Bounding: Use a springy but submaximal push-off and land steadily under the body.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Use a springy but submaximal push-off and land steadily under the body. RPE 4–6/10: use a few springing steps with full recovery; stop if landings become loud.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 4–6/10: use a few springing steps with full recovery; stop if landings become loud. Use a springy but submaximal push-off and land steadily under the body.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Use a springy but submaximal push-off and land steadily under the body. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Use a springy but submaximal push-off and land steadily under the body. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: technique; intensity: RPE 4–6/10: use a few springing steps with full recovery; stop if landings become loud.; technique focus: Use a springy but submaximal push-off and land steadily under the body.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/relay-run-v1.webp','5240911a4c57718396315f4b11bbace0c24c4eb1b5ac6dbb66113513c546e871',2172,724,'relay-run','Relay Run',8,'a7a129c538fa986e8f1596e6b013b4ed2a3cd3f460cd87dd2a36a0ecd36b3655','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a2859cfd-924d-4f71-9de7-f13f854c8d22

Category and type: running; endurance

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Staffellauf
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Staffellauf: Markiere eine Übergabezone; übergib ruhig in die Hand und vermeide Gegenverkehr.
Setup: Lege eine passende, freie Route fest; prüfe Untergrund, Sicht und sichere Wendepunkte.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Markiere eine Übergabezone; übergib ruhig in die Hand und vermeide Gegenverkehr. RPE 3–6/10: Staffeln als kontrollierte Teamaufgabe; jede Person startet erst bei freier Bahn.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 3–6/10: Staffeln als kontrollierte Teamaufgabe; jede Person startet erst bei freier Bahn. Markiere eine Übergabezone; übergib ruhig in die Hand und vermeide Gegenverkehr.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Markiere eine Übergabezone; übergib ruhig in die Hand und vermeide Gegenverkehr. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Markiere eine Übergabezone; übergib ruhig in die Hand und vermeide Gegenverkehr. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: team; Intensität: RPE 3–6/10: Staffeln als kontrollierte Teamaufgabe; jede Person startet erst bei freier Bahn.; Technikfokus: Markiere eine Übergabezone; übergib ruhig in die Hand und vermeide Gegenverkehr.

English exercise reference
Name: Relay Run
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Relay Run: Mark a handover zone; pass calmly into the hand and prevent opposing traffic.
Setup: Choose an appropriate clear route; check footing, visibility and safe turn points.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Mark a handover zone; pass calmly into the hand and prevent opposing traffic. RPE 3–6/10: treat the relay as controlled teamwork; each runner starts only when the lane is clear.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 3–6/10: treat the relay as controlled teamwork; each runner starts only when the lane is clear. Mark a handover zone; pass calmly into the hand and prevent opposing traffic.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Mark a handover zone; pass calmly into the hand and prevent opposing traffic. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Mark a handover zone; pass calmly into the hand and prevent opposing traffic. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: team; intensity: RPE 3–6/10: treat the relay as controlled teamwork; each runner starts only when the lane is clear.; technique focus: Mark a handover zone; pass calmly into the hand and prevent opposing traffic.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/strides-v1.webp','22dad5f1ddf5eec7901b3cd7c1c479615e945624da07bb90b88d1cd0a27636d3',2172,724,'strides','Strides',10,'ba3ca7ea6a2e525ce063ec7ed0ef9226891102f7e9bb7ee293a6606fada39ac0','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: dfff4970-272e-4c8c-bc44-c849e5fabec0

Category and type: running; endurance

Difficulty and safety context: beginner; risk low; minimum age 10; supervision normal.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Hütchen / Cones (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Steigerungsläufe
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Steigerungsläufe: Steigere über die Strecke allmählich und rolle locker aus; kein maximaler Sprint.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Steigere über die Strecke allmählich und rolle locker aus; kein maximaler Sprint. RPE 4–6/10: 10–20 Sekunden flüssig steigern, schnell aber entspannt; lange gehen zwischen Läufen.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 4–6/10: 10–20 Sekunden flüssig steigern, schnell aber entspannt; lange gehen zwischen Läufen. Steigere über die Strecke allmählich und rolle locker aus; kein maximaler Sprint.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Steigere über die Strecke allmählich und rolle locker aus; kein maximaler Sprint. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Steigere über die Strecke allmählich und rolle locker aus; kein maximaler Sprint. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: technique; Intensität: RPE 4–6/10: 10–20 Sekunden flüssig steigern, schnell aber entspannt; lange gehen zwischen Läufen.; Technikfokus: Steigere über die Strecke allmählich und rolle locker aus; kein maximaler Sprint.

English exercise reference
Name: Strides
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Strides: Build gradually across the distance and ease off smoothly; do not sprint maximally.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Build gradually across the distance and ease off smoothly; do not sprint maximally. RPE 4–6/10: build smoothly for 10–20 seconds, fast but relaxed; walk fully between runs.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 4–6/10: build smoothly for 10–20 seconds, fast but relaxed; walk fully between runs. Build gradually across the distance and ease off smoothly; do not sprint maximally.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Build gradually across the distance and ease off smoothly; do not sprint maximally. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Build gradually across the distance and ease off smoothly; do not sprint maximally. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: technique; intensity: RPE 4–6/10: build smoothly for 10–20 seconds, fast but relaxed; walk fully between runs.; technique focus: Build gradually across the distance and ease off smoothly; do not sprint maximally.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/team-object-carry-v1.webp','4397671e478e17d0331004ef24dc8fba919c21ff1eac3616868423104a46784e',2172,724,'team-object-carry','Team Object Carry',12,'ac052b7dcc4b0ddece85354de932dff493e2e08767b3e38d17efca5bd560ee67','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 896f3864-37b4-467b-8fae-adc0e81596f7

Category and type: carry-lift; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: low; simple.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Sandbag / Sandbag (quantity 1)

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Tragen / Carry

German exercise reference
Name: Team-Gegenstand tragen
Summary: Carry-/Lift-Übung für funktionelle Kraft und OCR-Belastbarkeit.
Purpose: Team-Gegenstand tragen: Wähle einen gemeinsamen Gegenstand, den alle Beteiligten stabil halten können; keine Person darf das Gewicht allein auffangen.
Setup: Markiere eine kurze freie Route; Team bestimmt vorab Start, Halt, Wendung und Absetzen. Stelle dich dicht an die Last, spanne den Rumpf an und hebe aus Hüfte und Knien.
Starting position: Stelle dich dicht an die Last, spanne den Rumpf an und hebe aus Hüfte und Knien.
Ordered execution: 1. Markiere eine kurze freie Route; Team bestimmt vorab Start, Halt, Wendung und Absetzen. Stelle dich dicht an die Last, spanne den Rumpf an und hebe aus Hüfte und Knien.
2. Stellt euch gleichmäßig um den Gegenstand, greift sichere Stellen und hebt gemeinsam auf ein klares Signal. Eine Person gibt Tempo und Wendung an; alle gehen in kleinen Schritten und melden Griffprobleme sofort.
3. Auf gemeinsames Signal gemeinsam absetzen; niemand lässt ein Ende plötzlich los.
Finish and reset: Auf gemeinsames Signal gemeinsam absetzen; niemand lässt ein Ende plötzlich los.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Wähle einen gemeinsamen Gegenstand, den alle Beteiligten stabil halten können; keine Person darf das Gewicht allein auffangen. RPE 2–5/10.
Coaching cues: Last nah am Körper; Kurze ruhige Schritte; Kontrolliert absetzen
Quality criteria: Stellt euch gleichmäßig um den Gegenstand, greift sichere Stellen und hebt gemeinsam auf ein klares Signal. Eine Person gibt Tempo und Wendung an; alle gehen in kleinen Schritten und melden Griffprobleme sofort.
Common mistakes and corrections: Last wird mit rundem Rücken aufgenommen, geschwungen oder unkontrolliert abgesetzt. → Last näher heranholen, Hüfte und Knie beugen, leichter wählen und Aufnahme sowie Absetzen erneut vormachen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Untergrund und Griff vor dem Start prüfen; Last kontrolliert aufnehmen und absetzen. Bei Schmerzen, Stolpern oder unsicherem Griff stoppen.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Leichterer oder kleinerer Gegenstand; synchrones Gehen ohne Last üben.
Additional structured coaching: Load: Wähle einen gemeinsamen Gegenstand, den alle Beteiligten stabil halten können; keine Person darf das Gewicht allein auffangen.; route: Markiere eine kurze freie Route; Team bestimmt vorab Start, Halt, Wendung und Absetzen.; lifting setup: Stelle dich dicht an die Last, spanne den Rumpf an und hebe aus Hüfte und Knien.; movement: Stellt euch gleichmäßig um den Gegenstand, greift sichere Stellen und hebt gemeinsam auf ein klares Signal.; turn: Eine Person gibt Tempo und Wendung an; alle gehen in kleinen Schritten und melden Griffprobleme sofort.; reset: Auf gemeinsames Signal gemeinsam absetzen; niemand lässt ein Ende plötzlich los.

English exercise reference
Name: Team Object Carry
Summary: Carry or lift drill for functional strength and OCR readiness.
Purpose: Team Object Carry: Choose a shared object everyone can hold steadily; no one should have to catch the load alone.
Setup: Mark a short clear route; team agrees start, stop, turn and set-down commands first. Stand close to the load, brace your trunk and lift through hips and knees.
Starting position: Stand close to the load, brace your trunk and lift through hips and knees.
Ordered execution: 1. Mark a short clear route; team agrees start, stop, turn and set-down commands first. Stand close to the load, brace your trunk and lift through hips and knees.
2. Space evenly around object, use secure holds and lift together on a clear signal. One person calls pace and turns; everyone takes small steps and reports grip problems immediately.
3. Set down together on a shared cue; nobody releases one end suddenly.
Finish and reset: Set down together on a shared cue; nobody releases one end suddenly.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Choose a shared object everyone can hold steadily; no one should have to catch the load alone. RPE 2–5/10.
Coaching cues: Keep load close; Short steady steps; Set down with control
Quality criteria: Space evenly around object, use secure holds and lift together on a clear signal. One person calls pace and turns; everyone takes small steps and reports grip problems immediately.
Common mistakes and corrections: Load is lifted with a rounded back, swung or set down without control. → Bring the load closer, bend hips and knees, reduce the load and demonstrate the lift and set-down again.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Check surface and grip before starting; lift and set down under control. Stop for pain, stumbling or insecure grip.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: Use a lighter or smaller object; practise synchronised walking without load.
Additional structured coaching: Load: Choose a shared object everyone can hold steadily; no one should have to catch the load alone.; route: Mark a short clear route; team agrees start, stop, turn and set-down commands first.; lifting setup: Stand close to the load, brace your trunk and lift through hips and knees.; movement: Space evenly around object, use secure holds and lift together on a clear signal.; turn: One person calls pace and turns; everyone takes small steps and reports grip problems immediately.; reset: Set down together on a shared cue; nobody releases one end suddenly.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/game-team-treasure-carry-v1.webp','df8b9ac80756e67abec84ef0d0a6c3c58dfb6990d7dc7dab03f074f45a79001f',2172,724,'game-team-treasure-carry','Team Treasure Carry',7,'f988c3818063c2ed0b1f7dfe2a99ac6ed7e3e02e069521a0da847ca03b790aba','adult_woman',4,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 4 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 231faef7-3dbe-41b9-afb0-9c8e36642077

Category and type: carry-lift; game

Difficulty and safety context: beginner; risk low; minimum age 7; supervision normal.

Impact and coordination: low; moderate.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Core / Core

Movement patterns: Tragen / Carry, Gehen / Walk

German exercise reference
Name: Team-Schatztransport
Summary: Kooperationsspiel: Teams transportieren leichte Spielmarken einzeln aus einem Depot in ihre Zielzone.
Purpose: Kooperationsspiel: Teams transportieren leichte Spielmarken einzeln aus einem Depot in ihre Zielzone.
Setup: Spielfläche, Start-/Wartezonen und Bewegungsrichtung klar markieren. Regeln und Stoppsignal vor dem Start demonstrieren.
Starting position: Alle starten hinter der Markierung mit freiem Blick auf den eigenen Bewegungsweg und warten auf das Signal.
Ordered execution: 1. Ziel, Spielfeld, Rollen und Stoppsignal kurz erklären; eine Proberunde ohne Zeitdruck durchführen.
2. Jede Person darf pro Weg genau eine leichte Marke transportieren. Marken werden aufgenommen statt geworfen oder entrissen; nach der Ablage wechselt die nächste Person.
3. Während der Runde Abstände halten, Rollen fair wechseln und nur freigegebene Wege bzw. Stationen benutzen.
4. Auf Stoppsignal vollständig anhalten, Ergebnis ohne Ausscheiden auswerten und für die nächste Runde sicher zurücksetzen.
Finish and reset: Auf Stoppsignal Bewegung kontrolliert beenden, Material zurücklegen und die Fläche für die nächste Runde ordnen.
Breathing cue: Gleichmäßig weiteratmen; Intensität so wählen, dass kurze Anweisungen verstanden werden.
Tempo cue: Saubere Wege und Regeln vor Geschwindigkeit; nach jedem Signal erst orientieren, dann beschleunigen.
Coaching cues: Erst schauen, dann bewegen; Fair wechseln und Abstand halten; Sauber vor schnell
Quality criteria: Regeln werden verstanden, Abstände bleiben erhalten und Aufgaben werden technisch kontrolliert statt hektisch ausgeführt.
Common mistakes and corrections: Das Spiel wird zum Sprint und Abstände gehen verloren. → Tempo reduzieren, Laufwege verbreitern und die Runde erst nach sicherer Neuordnung starten.; Einzelne Personen dominieren Rollen oder Entscheidungen. → Rollen nach jeder Runde verbindlich wechseln und Erfolg als Teamziel definieren.
Safety notes: Keine Körperkontakte erzwingen, Laufwege trennen und bei rutschigem Boden, Schmerz oder Kontrollverlust sofort stoppen.
Prerequisites: Stoppsignal und Spielfeldgrenzen verstehen; benötigte Grundbewegungen schmerzfrei ausführen können.
Fallback: Gleiche Spielidee ohne Zeitdruck als Geh-/Markierungsaufgabe mit vereinfachter Regel durchführen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Team Treasure Carry
Summary: Cooperation game: teams move lightweight tokens one at a time from a depot into their home zone.
Purpose: Cooperation game: teams move lightweight tokens one at a time from a depot into their home zone.
Setup: Clearly mark the play area, start/wait zones and direction of travel. Demonstrate the rules and stop signal before starting.
Starting position: Everyone starts behind the marker with a clear view of their movement path and waits for the signal.
Ordered execution: 1. Explain the goal, area, roles and stop signal; run one untimed practice round.
2. Each person carries exactly one light token per trip. Tokens are picked up rather than thrown or grabbed from others; after delivery the next person starts.
3. During the round maintain spacing, rotate roles fairly and use approved routes/stations only.
4. Stop fully on the signal, review the result without elimination and reset safely for the next round.
Finish and reset: On the stop signal, finish under control, return equipment and reset the area for the next round.
Breathing cue: Keep breathing steadily; choose an intensity that still allows short instructions to be understood.
Tempo cue: Clean routes and rules before speed; orient first after each signal, then accelerate.
Coaching cues: Look first, then move; Rotate fairly and keep spacing; Quality before speed
Quality criteria: Rules are understood, spacing is maintained and tasks are performed with control rather than rushing.
Common mistakes and corrections: The game turns into a sprint and spacing is lost. → Reduce pace, widen routes and restart only after the area is safely reset.; Individual players dominate roles or decisions. → Rotate roles after every round and define success as a team outcome.
Safety notes: Do not force physical contact, keep routes separated and stop immediately for slippery footing, pain or loss of control.
Prerequisites: Understand the stop signal and play-area boundaries; be able to perform the required basic movements pain-free.
Fallback: Use the same game idea without time pressure as a walking/marker task with simplified rules.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/tempo-squat-v1.webp','dd2aa1b7b02ba51492796c58bc52ce638c2676cd9bd352a7a1008805ad291ca9',2172,724,'tempo-squat','Tempo Squat',10,'20688da6997b8c9bcc33aa67485295212e061b5eac34fc25f13236cb52a5972a','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ad8825e9-2294-4fba-892b-e609703da393

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 10; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Kniebeuge / Squat

German exercise reference
Name: Tempo-Kniebeuge
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stelle die Füße schulterbreit auf und strecke die Arme nach vorne.
2. Beuge Knie und Hüfte langsam über drei Zählzeiten und halte kurz inne.
3. Kehre gleichmäßig in den Stand zurück, beide Füße bleiben flach.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Tempo Squat
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Place feet shoulder-width apart and reach arms forward.
2. Bend knees and hips slowly for three counts and pause briefly.
3. Rise steadily to standing with feet flat throughout.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/tempo-run-v1.webp','fa654b6e7d2e138595064b72448fa7e60c19cccddfdd624dc192245188ad8f9d',2172,724,'tempo-run','Tempo Run',14,'6bc9348ce476933b5260842a213aaa9ccc96edffb8761ddebea68716b1910845','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: c47d6ffc-6466-4274-97e5-2b5621bd612c

Category and type: running; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Tempolauf
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Tempolauf: Finde nach dem Einlaufen ein gleichmäßiges Tempo und halte es ohne Endspurt.
Setup: Lege eine passende, freie Route fest; prüfe Untergrund, Sicht und sichere Wendepunkte.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Finde nach dem Einlaufen ein gleichmäßiges Tempo und halte es ohne Endspurt. RPE 5–7/10: zügig und gleichmäßig, kurze Sätze sind noch möglich; kein Sprint.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 5–7/10: zügig und gleichmäßig, kurze Sätze sind noch möglich; kein Sprint. Finde nach dem Einlaufen ein gleichmäßiges Tempo und halte es ohne Endspurt.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Finde nach dem Einlaufen ein gleichmäßiges Tempo und halte es ohne Endspurt. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Finde nach dem Einlaufen ein gleichmäßiges Tempo und halte es ohne Endspurt. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: endurance; Intensität: RPE 5–7/10: zügig und gleichmäßig, kurze Sätze sind noch möglich; kein Sprint.; Technikfokus: Finde nach dem Einlaufen ein gleichmäßiges Tempo und halte es ohne Endspurt.

English exercise reference
Name: Tempo Run
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Tempo Run: After warming up, settle into an even pace and hold it without a finishing sprint.
Setup: Choose an appropriate clear route; check footing, visibility and safe turn points.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. After warming up, settle into an even pace and hold it without a finishing sprint. RPE 5–7/10: comfortably hard and steady; short phrases are possible, no sprinting.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 5–7/10: comfortably hard and steady; short phrases are possible, no sprinting. After warming up, settle into an even pace and hold it without a finishing sprint.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and After warming up, settle into an even pace and hold it without a finishing sprint. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until After warming up, settle into an even pace and hold it without a finishing sprint. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: endurance; intensity: RPE 5–7/10: comfortably hard and steady; short phrases are possible, no sprinting.; technique focus: After warming up, settle into an even pace and hold it without a finishing sprint.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/trail-run-v1.webp','95a64966315120eb050caf73acdcbec16f2a4bbacda12d087e0a1d219718d409',2149,732,'trail-run','Trail Run',12,'dc5e7cc330e348ad6f9ce7c2accf495008a0a12cde6691022b6e18a60b5971f6','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 9edf448a-e064-43ca-bfd0-34acdf4964fd

Category and type: running; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Trail-/Geländelauf
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Trail-/Geländelauf: Blicke einige Schritte voraus, verkürze den Schritt auf losem Boden und halte Abstand.
Setup: Lege eine passende, freie Route fest; prüfe Untergrund, Sicht und sichere Wendepunkte.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Blicke einige Schritte voraus, verkürze den Schritt auf losem Boden und halte Abstand. RPE 3–6/10: richte das Tempo nach Untergrund und Sicht; Gehen an unsicheren Stellen ist passend.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 3–6/10: richte das Tempo nach Untergrund und Sicht; Gehen an unsicheren Stellen ist passend. Blicke einige Schritte voraus, verkürze den Schritt auf losem Boden und halte Abstand.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Blicke einige Schritte voraus, verkürze den Schritt auf losem Boden und halte Abstand. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Blicke einige Schritte voraus, verkürze den Schritt auf losem Boden und halte Abstand. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: endurance; Intensität: RPE 3–6/10: richte das Tempo nach Untergrund und Sicht; Gehen an unsicheren Stellen ist passend.; Technikfokus: Blicke einige Schritte voraus, verkürze den Schritt auf losem Boden und halte Abstand.

English exercise reference
Name: Trail Run
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Trail Run: Look a few steps ahead, shorten stride on loose ground and leave space.
Setup: Choose an appropriate clear route; check footing, visibility and safe turn points.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Look a few steps ahead, shorten stride on loose ground and leave space. RPE 3–6/10: match effort to footing and visibility; walking on unsafe sections is appropriate.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 3–6/10: match effort to footing and visibility; walking on unsafe sections is appropriate. Look a few steps ahead, shorten stride on loose ground and leave space.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Look a few steps ahead, shorten stride on loose ground and leave space. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Look a few steps ahead, shorten stride on loose ground and leave space. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: endurance; intensity: RPE 3–6/10: match effort to footing and visibility; walking on unsafe sections is appropriate.; technique focus: Look a few steps ahead, shorten stride on loose ground and leave space.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/stairs-run-v1.webp','a7e0f5e90ed46d957741ce86a0b9ac10c1d0b33e163144723ee6a15e9ca38e9e',2172,724,'stairs-run','Stair Run',14,'4f1c4a366dd8e4bd7555f0fa40d14c1b9e2adc807ffff341054fed169a1c8f81','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 1bd2347d-1fb5-4e89-ab88-3bd22d978a2d

Category and type: running; endurance

Difficulty and safety context: intermediate; risk medium; minimum age 14; supervision increased.

Impact and coordination: moderate; moderate.

Space and environment: running-route; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Laufen / Run

German exercise reference
Name: Treppenlauf
Summary: Laufübung für Technik, Ausdauer oder OCR-spezifische Laufanteile.
Purpose: Treppenlauf: Nutze eine freie Treppe mit griffigen Stufen; setze jeden Schritt sicher auf und laufe nicht abwärts.
Setup: Markiere eine freie, ebene Bahn mit Start- und Endpunkt; trenne Wartebereich und Laufrichtung.
Starting position: Stehe hinter der Startmarkierung, prüfe die freie Bahn und beginne nach dem Signal im vorgegebenen Rhythmus.
Ordered execution: 1. Prüfe die markierte Laufbahn und beginne erst, wenn sie frei ist; wärme dich mit lockerem Laufen und dynamischen Bewegungen auf.
2. Nutze eine freie Treppe mit griffigen Stufen; setze jeden Schritt sicher auf und laufe nicht abwärts. RPE 3–6/10: zügig, aber kontrolliert aufsteigen; für den Abstieg gehen und nicht überholen.
3. Beende den Abschnitt kontrolliert, gehe zur Erholung zurück und starte die nächste Wiederholung erst, wenn die geforderte Technik wieder möglich ist.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: RPE 3–6/10: zügig, aber kontrolliert aufsteigen; für den Abstieg gehen und nicht überholen. Nutze eine freie Treppe mit griffigen Stufen; setze jeden Schritt sicher auf und laufe nicht abwärts.
Coaching cues: Ruhig anlaufen; Schritt und Tempo kontrollieren; Erst erholt wiederholen
Quality criteria: Die Wiederholungen bleiben gleichmäßig; Laufhaltung und Nutze eine freie Treppe mit griffigen Stufen; setze jeden Schritt sicher auf und laufe nicht abwärts. bleiben auch zum Ende kontrolliert.
Common mistakes and corrections: Tempo oder Schrittlänge steigt so weit, dass Nutze eine freie Treppe mit griffigen Stufen; setze jeden Schritt sicher auf und laufe nicht abwärts. verloren geht. → Tempo senken, Strecke verkürzen und erst wieder steigern, wenn die Technik stabil bleibt.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Laufart: interval; Intensität: RPE 3–6/10: zügig, aber kontrolliert aufsteigen; für den Abstieg gehen und nicht überholen.; Technikfokus: Nutze eine freie Treppe mit griffigen Stufen; setze jeden Schritt sicher auf und laufe nicht abwärts.

English exercise reference
Name: Stair Run
Summary: Running drill for technique, endurance or OCR-specific running segments.
Purpose: Stair Run: Use clear stairs with grippy steps; place each foot securely and never run down.
Setup: Mark a clear, level lane with start and finish points; separate the waiting area from the running direction.
Starting position: Stand behind the start marker, check the clear lane and begin on the signal at the prescribed rhythm.
Ordered execution: 1. Check the marked running lane and start only when it is clear; warm up with easy running and dynamic movement.
2. Use clear stairs with grippy steps; place each foot securely and never run down. RPE 3–6/10: climb briskly but under control; walk down and do not overtake.
3. Finish under control, walk to recover and begin the next repetition only when the required technique is available again.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: RPE 3–6/10: climb briskly but under control; walk down and do not overtake. Use clear stairs with grippy steps; place each foot securely and never run down.
Coaching cues: Start smoothly; Control stride and pace; Repeat when recovered
Quality criteria: Repetitions remain even; running posture and Use clear stairs with grippy steps; place each foot securely and never run down. stay controlled through the finish.
Common mistakes and corrections: Pace or stride length increases until Use clear stairs with grippy steps; place each foot securely and never run down. is lost. → Reduce pace, shorten the distance and progress only when technique stays stable.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Running type: interval; intensity: RPE 3–6/10: climb briskly but under control; walk down and do not overtake.; technique focus: Use clear stairs with grippy steps; place each foot securely and never run down.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/stepping-stones-v1.webp','e382318226f886eb7552b2b25b84ec7507abc6fbc46bcae08d7a58485fce736f',2172,724,'stepping-stones','Stepping Stones',10,'e899b3d17adcf13d1024c945b2e443bb170d5d7149e4d7d607e5f35040014f00','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 53f8f5eb-998f-469c-9a7e-cf21994786da

Category and type: balance-agility; skill

Difficulty and safety context: intermediate; risk medium; minimum age 10; supervision increased.

Impact and coordination: moderate; complex.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Agilität / Richtungswechsel / Agility

German exercise reference
Name: Trittsteine
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Prüfe die festen bodennahen Trittflächen und die freien Abstände.
2. Setze einen Fuß ganz auf die nächste Trittfläche und verlagere das Gewicht langsam.
3. Ziehe den hinteren Fuß kontrolliert nach und gehe ohne Sprung weiter.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Stepping Stones
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Check the stable ground-level stepping stones and the gaps.
2. Place one foot fully on the next stone and shift weight slowly.
3. Bring the trailing foot forward under control and continue without jumping.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/forearm-flexor-stretch-v1.webp','54672cecdb008e64efc7570698893caccc5188ff834999dd697cd295938c52d1',2172,724,'forearm-flexor-stretch','Forearm Flexor Stretch',8,'fd188dcf65b6583954ba8f4603e43ecf65fc2e034e31f1b18c997f46c2e6bf69','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 2ba65d6a-c34c-4504-9fb2-232ab984691d

Category and type: cooldown; recovery

Difficulty and safety context: beginner; risk low; minimum age 8; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Unterarmbeuger Stretch
Summary: Cooldown-, Mobility- oder Regenerationsübung.
Purpose: Senkt das Tempo und unterstützt ruhige Atmung und Beweglichkeit nach der Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Halte einen Arm mit der Handfläche nach oben vor dem Körper.
2. Richte die Finger nach unten und führe sie mit der anderen Hand sanft zu dir.
3. Löse die Hand und wechsle den Arm.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Forearm Flexor Stretch
Summary: Cooldown, mobility or recovery drill.
Purpose: Reduces effort and supports calm breathing and mobility after training.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Extend one arm in front with palm up.
2. Point fingers down and gently guide them towards you using the other hand.
3. Release the hand and switch arms.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/assisted-pullup-v1.webp','492e30767c5345d54779e92879859776aa11277ddfafa0d84c739f4cbb6d3343',2172,724,'assisted-pullup','Assisted Pull-up',12,'2b81093c7f9a6bb0a9f2204d20b2aad05cb8e24a7ad1afed3f4f0b84dea4245f','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: 68851241-ef0d-405a-9ac0-4f7955b6db1d

Category and type: strength; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision increased.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Klimmzugstange / Pull-up Bar (quantity 1), Widerstandsband / Resistance Band (quantity 1)

Primary and secondary body regions: primary: Bizeps / Biceps, primary: Unterarme / Grip / Forearms / Grip, primary: Ganzkörper / Full Body, primary: Latissimus / Lats, primary: Oberer Rücken / Upper Back

Movement patterns: Ziehen / Pull

German exercise reference
Name: Unterstützter Klimmzug
Summary: Funktionelle Übung für Breitensport und OCR-Training.
Purpose: Übt die Bewegung mit stabiler Technik und einer an die Gruppe angepassten Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Greife unter direkter Aufsicht die erreichbare geprüfte Stange mit gesichertem Unterstützungsband unter einem Knie.
2. Ziehe den Körper mit Bandunterstützung ruhig nach oben, der Kopf bleibt neutral.
3. Senke dich langsam ab und löse das Band erst im sicheren Stand mit Hilfe der Aufsicht.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Assisted Pull-up
Summary: Functional exercise for recreational sport and OCR training.
Purpose: Practises the movement with stable technique and workload matched to the group.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Under direct supervision grip the checked reachable bar with the secured assistance band under one knee.
2. Pull up smoothly with band assistance, keeping the head neutral.
3. Lower slowly and have the supervisor help release the band only once standing securely.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/assisted-rig-traverse-v1.webp','880caf668a88c5edf07e65d92f3d56dc9fd75802aa7689cc4edfdab0126bc0b8',2172,724,'assisted-rig-traverse','Assisted Rig Traverse',12,'439afba033ea28b9b6d3eb2948ee9a7e64a1333bf30b1f80dfd01897a1580171','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a9cd766e-384f-4ed2-8db5-dc4d1337ff8c

Category and type: grip-rig; strength

Difficulty and safety context: intermediate; risk medium; minimum age 12; supervision direct.

Impact and coordination: low; moderate.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Feste Fußplattform am Rig / Rigid foot platform for the rig (quantity 1), Ringe / Rings (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip

Movement patterns: Hängen / Hang

German exercise reference
Name: Unterstütztes Rig-Hangeln
Summary: Grip- und Rig-Übung mit Fokus auf kontrollierte OCR-Technik.
Purpose: Entwickelt Griffkraft und sicheres Bewegen am Rig in kleinen, kontrollierten Schritten.
Setup: Niedrige Traverse, stabile Fußstütze oder Trainerhilfe und Matte; Anker vor Nutzung prüfen.
Starting position: Greife den ersten Halt mit Füßen auf der Unterstützung; Trainer erklärt Route und Hilfestellung.
Ordered execution: 1. Fasse die ersten Ringe über einer Matte und stelle beide Füße auf eine niedrige feste durchgehende Fußstütze. Die Aufsicht zeigt den Weg.
2. Gehe seitlich auf der festen Stütze weiter und wechsle jeweils nur einen Ringgriff. Die Füße bleiben auf der festen Fläche.
3. Halte an der Endmarke an und steige über die feste Stütze auf die Matte, bevor du loslässt.
Finish and reset: Stoppe am Endmarker, steige über die Unterstützung ab und gehe aus dem Bereich.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewege dich seitlich, halte Füße unterstützt und löse immer nur einen Griffpunkt zugleich. Stoppe am Endmarker, steige über die Unterstützung ab und gehe aus dem Bereich.
Common mistakes and corrections: Der Teilnehmende greift weiter oder wechselt den Griff, obwohl die aktuelle Position nicht stabil ist. → Bewegung anhalten, Füße zum Entlasten aufsetzen und erst nach sicherem Griff kontrolliert fortsetzen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Trainer prüft Gerät und Landefläche, lässt nacheinander starten und erinnert daran, vor Ermüdung kontrolliert abzusteigen.
Prerequisites: Kann sicher greifen und auf Zuruf sofort pausieren oder absteigen.
Fallback: Bodennahes seitliches Umgreifen an festen Griffen.
Additional structured coaching: Obstacle configuration: Niedrige Traverse, stabile Fußstütze oder Trainerhilfe und Matte; Anker vor Nutzung prüfen.; approach: Greife den ersten Halt mit Füßen auf der Unterstützung; Trainer erklärt Route und Hilfestellung.; execution: Bewege dich seitlich, halte Füße unterstützt und löse immer nur einen Griffpunkt zugleich.; exit: Stoppe am Endmarker, steige über die Unterstützung ab und gehe aus dem Bereich.

English exercise reference
Name: Assisted Rig Traverse
Summary: Grip and rig drill focused on controlled OCR technique.
Purpose: Develops grip strength and controlled movement on the rig.
Setup: Use a low traverse with stable foot support or coach assistance and mat; inspect anchors first.
Starting position: Take the first hold with feet on support; coach explains route and spotting.
Ordered execution: 1. Grip the first rings over a mat and plant both feet on a low rigid continuous foot platform while a coach indicates the route.
2. Step sideways along the solid platform, transferring only one ring grip at a time. Feet stay supported on a rigid surface, never on a band.
3. Stop at the end marker and step down from the platform to the mat before letting go.
Finish and reset: Stop at the end marker, dismount using support and leave the area.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Move sideways with feet supported and release only one grip point at a time. Stop at the end marker, dismount using support and leave the area.
Common mistakes and corrections: The participant reaches or changes grip before the current position is stable. → Pause, place feet down to unload and continue only after a secure grip is established.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Coach checks equipment and landing area, sends athletes one at a time and reminds them to dismount under control before fatigue.
Prerequisites: Can grip safely and pause or dismount immediately on cue.
Fallback: Practise low lateral hand transfers on fixed holds.
Additional structured coaching: Obstacle configuration: Use a low traverse with stable foot support or coach assistance and mat; inspect anchors first.; approach: Take the first hold with feet on support; coach explains route and spotting.; execution: Move sideways with feet supported and release only one grip point at a time.; exit: Stop at the end marker, dismount using support and leave the area.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/calf-mobility-v1.webp','fb0d156217fdb6bfc7f217580b0f497ea969355d9f8842c0aefc47d4a83c1bd3',2172,724,'calf-mobility','Calf Mobility',6,'c1e4dc1929964ecf8484e6effeab97d4eaf88b51a810d997b4f3aac92cb4bef5','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a4528ee7-4f1b-428d-9ae6-d1b452cbfe04

Category and type: mobility; mobility

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Hüfte / Hips

Movement patterns: Mobilisieren / Mobility

German exercise reference
Name: Waden-Mobilisation
Summary: Mobilitätsübung zur Bewegungsvorbereitung.
Purpose: Bereitet Gelenke kontrolliert auf die Bewegungen der Einheit vor.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stelle einen Fuß nach vorn, beide Fersen am Boden.
2. Schiebe das vordere Knie sanft in Richtung der Zehen und halte die Ferse unten.
3. Schiebe das Gewicht zurück und wechsle die Seite.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Calf Mobility
Summary: Mobility drill for movement preparation.
Purpose: Prepares joints in a controlled way for the session movements.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand with one foot forward and both heels down.
2. Glide the front knee gently towards the toes while keeping the heel down.
3. Shift the weight back and change sides.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/calf-stretch-v1.webp','59171c2b337f52e18641cdf167c85d8c732508b3bd9ab0768d0184fe8ed3f2f0',2172,724,'calf-stretch','Calf Stretch',6,'068d2a83b2c8e765779bdec8427fa752eb4c0ea19d46e11c134108eb65683d79','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: ae079110-6479-479e-b013-56d128db7e8d

Category and type: cooldown; recovery

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: low; simple.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body

Movement patterns: Dehnen / Stretch

German exercise reference
Name: Wadenstretch
Summary: Cooldown-, Mobility- oder Regenerationsübung.
Purpose: Senkt das Tempo und unterstützt ruhige Atmung und Beweglichkeit nach der Belastung.
Setup: Schaffe rutschfesten Platz und lege benötigtes Material griffbereit an den Rand.
Starting position: Nimm eine stabile, schmerzfreie Ausgangsposition ein und richte den Blick auf den Bewegungsweg.
Ordered execution: 1. Stehe in Schrittstellung, die Fußspitzen zeigen nach vorn.
2. Beuge das vordere Knie und halte die hintere Ferse bei langem Bein unten, bis die Wade leicht zieht.
3. Verlagere das Gewicht zurück und wechsle die Seite.
Finish and reset: Kehre kontrolliert zum Start zurück, sichere Material und gib den Platz für die nächste Person frei.
Breathing cue: Atme gleichmäßig; halte nicht die Luft an. Bei Anstrengung ruhig ausatmen.
Tempo cue: Kontrolliert bewegen, kurz stabilisieren und ohne Schwung in die nächste Wiederholung gehen.
Coaching cues: Ruhig starten; Sauber vor schnell; Atme weiter
Quality criteria: Bewegung bleibt schmerzfrei und kontrolliert; Körperposition und Gerät bleiben während jeder Wiederholung stabil.
Common mistakes and corrections: Tempo wird zu hoch und die Haltung kippt. → Tempo senken und nur saubere Wiederholungen zählen.; Blick oder Aufmerksamkeit verlässt den Bewegungsweg. → Warte kurz, richte den Blick neu aus und setze kontrolliert fort.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Bei Schmerzen, Schwindel oder unsicherem Untergrund abbrechen; Belastung so wählen, dass saubere Wiederholungen möglich bleiben.
Prerequisites: Keine besondere Voraussetzung; Grundbewegung schmerzfrei ausführen können.
Fallback: Bei fehlendem oder gesperrtem Gerät auf eine bodennahe, kontrollierte Variante derselben Bewegungsrichtung wechseln.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Calf Stretch
Summary: Cooldown, mobility or recovery drill.
Purpose: Reduces effort and supports calm breathing and mobility after training.
Setup: Clear a non-slip space and place any needed equipment within reach.
Starting position: Take a stable, pain-free starting position and look along the movement path.
Ordered execution: 1. Stand in a split stance with toes pointing forward.
2. Bend the front knee with the rear leg straight and heel down to feel a gentle calf stretch.
3. Shift back and change sides.
Finish and reset: Return under control, secure equipment and clear the space for the next person.
Breathing cue: Breathe steadily; do not hold your breath. Exhale calmly during effort.
Tempo cue: Move with control, stabilise briefly and avoid swinging into the next repetition.
Coaching cues: Start smoothly; Quality before speed; Keep breathing
Quality criteria: Movement stays pain-free and controlled; body position and equipment remain stable throughout each repetition.
Common mistakes and corrections: Pace gets too fast and posture breaks down. → Slow down and count only clean repetitions.; Attention leaves the movement path. → Pause, refocus and continue under control.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Stop for pain, dizziness or unsafe footing; choose a workload that allows clean repetitions.
Prerequisites: No special prerequisite; athlete can perform the basic movement without pain.
Fallback: If equipment is unavailable or closed, use a low-level controlled variation of the same movement pattern.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/wall-pushup-v1.webp','baffad9acd513b2ea664d0c4e12b33e4bd9dd5bc2bc1d187e451ced83c8ffe4c',2172,724,'wall-pushup','Wall Push-up',6,'21a8418c856bcea3cf6ea4eff19c30d3c8cd089411417f096dbf1e7cdd4f5405','adult_woman',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: a64b1316-9e04-4de6-bb41-065614417734

Category and type: strength; strength

Difficulty and safety context: beginner; risk low; minimum age 6; supervision normal.

Impact and coordination: low; moderate.

Space and environment: small; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Brust / Chest, secondary: Schultern / Shoulders, secondary: Oberarme / Upper Arms

Movement patterns: Drücken / Push

German exercise reference
Name: Wandliegestütz
Summary: Drücke dich mit den Händen an einer stabilen Wand kontrolliert von der Wand weg und zurück.
Purpose: Trainiert die Druckbewegung mit geringer, leicht skalierbarer Last.
Setup: Nutze eine feste, nicht rollende Wand mit freier Fläche davor.
Starting position: Stelle dich etwa eine Armlänge von der Wand entfernt hin und setze die Hände auf Brusthöhe auf.
Ordered execution: 1. Prüfe die Wand und stelle die Füße rutschfest auf.
2. Beuge die Arme und führe den Körper als Einheit zur Wand.
3. Drücke die Wand weg und kehre ruhig in den Stand zurück.
Finish and reset: Drücke dich zurück in den aufrechten Stand und lockere die Arme.
Breathing cue: Atme beim Wegdrücken aus und beim Heranbeugen ein.
Tempo cue: Beuge und strecke die Arme ruhig, ohne in der Endposition einzuschnappen.
Coaching cues: Körper bleibt lang; Ruhig von der Wand wegdrücken
Quality criteria: Kopf, Rumpf und Becken bleiben in einer Linie; die Brust nähert sich kontrolliert der Wand.
Common mistakes and corrections: Die Hüfte hängt durch. → Spanne den Bauch leicht an und bewege Schultern und Becken gemeinsam.; Belastung oder Tempo zu früh steigern. → Nur eine Schwierigkeit zugleich erhöhen und die saubere Technik bestätigen.; Startposition oder Sicherheitsbereich nicht prüfen. → Vor jedem Versuch Ausgangsposition, Gerät und freie Zone kurz kontrollieren.
Safety notes: Wähle einen rutschfesten Stand; stoppe bei Schulter- oder Handgelenkschmerz.
Prerequisites: Stabiler Stand und beschwerdefreies Abstützen an der Wand.
Fallback: Wanddrücken im Stand ohne Armbeugung.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Wall Push-up
Summary: Press away from a stable wall with control, then return.
Purpose: Trains the pushing pattern with a low, easily scaled load.
Setup: Use a firm, non-moving wall with clear space in front.
Starting position: Stand about an arm length from the wall and place hands at chest height.
Ordered execution: 1. Check the wall and place your feet on non-slip flooring.
2. Bend your arms and move your body toward the wall as one unit.
3. Press away from the wall and return calmly to standing.
Finish and reset: Press back to an upright stand and relax the arms.
Breathing cue: Exhale as you press away and inhale as you lean in.
Tempo cue: Bend and straighten the arms smoothly without locking out.
Coaching cues: Keep your body long; Press away smoothly
Quality criteria: Head, trunk and hips stay aligned; the chest approaches the wall under control.
Common mistakes and corrections: The hips sag. → Brace gently and move shoulders and hips together.; Increasing load or pace too early. → Increase one difficulty only and confirm clean technique first.; Skipping the start position or safety-zone check. → Check the start position, equipment and clear zone before every attempt.
Safety notes: Use non-slip footing; stop for shoulder or wrist pain.
Prerequisites: Stable standing and pain-free hand support on the wall.
Fallback: Standing wall press without bending the arms.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/club-weaver-v1.webp','99d6132e41f5d9cca03553011f3963515688c1e8a733b3738224f20d08d37568',2172,724,'club-weaver','Weaver – OCRFRA',14,'57d6c21931e8bf6cfc51a045ae070c89f177545354ea909bde2ab583b5831540','adult_man',3,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult man. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 3 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: daeb9722-2a45-4aa7-ab83-9460efc89652

Category and type: ocr-skill; obstacle

Difficulty and safety context: advanced; risk high; minimum age 14; supervision direct.

Impact and coordination: moderate; complex.

Space and environment: rig-area; indoor suitable true; outdoor suitable true.

Equipment: Weaver mit waagerechten Querbalken / Weaver with horizontal beams at waist and chest height (quantity 1)

Primary and secondary body regions: primary: Unterarme / Grip / Forearms / Grip, primary: Schultern / Shoulders, secondary: Core / Core

Movement patterns: Balancieren / Balance, Klettern / Climb, Hängen / Hang

German exercise reference
Name: Weaver – OCRFRA
Summary: Bewege dich kontrolliert durch eine versetzte Griff- und Trittfolge des freigegebenen Weaver-Hindernisses.
Purpose: Schult versetzte Griff-, Tritt- und Orientierungswechsel.
Setup: Weaver mit Matten, Endmarker und freiem Abstieg.
Starting position: Ersten Kontaktpunkt im Stand sichern.
Ordered execution: 1. Sichere auf der Matte den ersten Hand- und Fußkontakt am Weaver mit abwechselnd hüft- und brusthohen Querbalken.
2. Steige über den niedrigeren Balken und unter dem nächsten höheren hindurch, nur ein Kontaktpunkt wechselt.
3. Steige am Endmarker kontrolliert auf die Matte ab.
Finish and reset: Am Ende über die vorgesehene Seite absteigen.
Breathing cue: Atmung ruhig halten.
Tempo cue: Nur einen Kontaktpunkt nach dem anderen lösen.
Coaching cues: Ein Kontaktpunkt pro Wechsel; Abstieg vorbereiten
Quality criteria: Griff und Tritt bleiben vor jedem Wechsel sicher.
Common mistakes and corrections: Mehrere Kontaktpunkte werden gleichzeitig gelöst. → Auf den letzten sicheren Griff zurückgehen und nur einen Punkt wechseln.
Safety notes: Direkte Aufsicht und keine ermüdete Nutzung.
Prerequisites: Sicherer Hang und kontrollierter Abstieg.
Fallback: Niedrige Traverse.
Additional structured coaching: Obstacle configuration: Freigegebener Weaver mit Matten, markiertem Ein-/Ausstieg und nur einem Teilnehmenden.; approach: Warten, bis der Weaver frei ist; erste Griff- und Trittposition vom sicheren Stand prüfen.; execution: Hände und Füße versetzt durch die Station führen; jeweils nur einen Kontaktpunkt lösen.; exit: Am Endmarker kontrolliert absteigen, nicht abspringen, und den Ausgang freigeben.

English exercise reference
Name: Weaver – OCRFRA
Summary: Move under control through the staggered hand and foot sequence of the approved Weaver obstacle.
Purpose: Trains staggered hand, foot and orientation changes.
Setup: Weaver with mats, end marker and clear dismount.
Starting position: Secure the first contact point from standing.
Ordered execution: 1. From the mat take a secure first hand and foot contact on the Weaver, a row of parallel wooden crossbeams set at alternating waist and chest height.
2. Climb across the top of a lower beam then pass under the next higher beam, keeping contact and changing one point at a time.
3. Dismount under control onto the mat at the end marker.
Finish and reset: Dismount on the designated side at the end.
Breathing cue: Keep breathing steadily.
Tempo cue: Release only one contact point at a time.
Coaching cues: One contact per transfer; Prepare the dismount
Quality criteria: Grip and foothold are secure before every transfer.
Common mistakes and corrections: Several contact points are released at once. → Return to the last secure grip and move only one contact at a time.
Safety notes: Direct supervision and no fatigued attempts.
Prerequisites: Secure hang and controlled dismount.
Fallback: Low traverse.
Additional structured coaching: Obstacle configuration: Approved Weaver with mats, marked entry/exit and one athlete at a time.; approach: Wait until the Weaver is clear and check the first hand and foot positions from standing.; execution: Move hands and feet through the station in sequence, releasing only one contact at a time.; exit: Dismount under control at the end marker; never jump and clear the exit.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.'),
  ('named/seed-cards/game-zone-switch-v1.webp','27c113b16db723d3712dc7c8bf7f158bd59c0c138ddc3f10cc2b4fab2a52b42d',2172,724,'game-zone-switch','Zone Switch',12,'5c9825ca193e8662a942b571a080b2659b1353a08e223920e3ecd03d0d599a2c','adult_woman',4,'Create a clear instructional movement storyboard for OCRCraft, a German recreational-sport and obstacle-course training planner. Illustration type: friendly flat editorial artwork with anatomically readable movement, crisp dark outlines, warm skin tones, solid color fills and a plain warm-white background. Keep the movement demonstration prominent. Clothing: dark navy functional OCR sportswear with restrained coral-red panels, consistent across every frame. No logos, lettering, headbands, brands or unrelated carried objects; keep the rendering illustrated rather than photographic. Use readable silhouettes, consistent adult body proportions and only the floor, safety spacing and equipment needed to explain the exercise. No decorative clutter or captions.

Use one randomly selected adult presentation for the main demonstrator: an adult woman. Keep that same main demonstrator in every frame; never show a child or a male/female comparison lineup.

Show only the participants the exercise itself requires. Partner or team participants may appear as supporting people when the structured setup or execution steps require them; do not add extra people for representation.

Create exactly 4 sequential frames in reading order, one frame for each numbered item in the structured execution steps. Use a clear left-to-right storyboard with small unobtrusive step numbers and simple directional arrows where they clarify motion.

Keep the same athlete, clothing, equipment, camera angle and scale in every frame. Make the change in body position between consecutive frames clear and biomechanically plausible.

Illustrate the exact catalog exercise described below. This catalog content is the source of truth for movement mechanics; do not invent a different exercise or add unlisted equipment.

Exercise ID: feb4400d-fd05-4d83-8f0f-6ead048eacb8

Category and type: balance-agility; game

Difficulty and safety context: beginner; risk low; minimum age 12; supervision normal.

Impact and coordination: moderate; moderate.

Space and environment: large; indoor suitable true; outdoor suitable true.

Equipment: Not specified in the exercise catalog.

Primary and secondary body regions: primary: Ganzkörper / Full Body, secondary: Sprunggelenke / Füße / Ankles / Feet

Movement patterns: Agilität / Richtungswechsel / Agility

German exercise reference
Name: Zonenwechsel
Summary: Reaktionsspiel für Jugendliche: Teams wechseln auf Signale zwischen klar markierten Bewegungszonen.
Purpose: Reaktionsspiel für Jugendliche: Teams wechseln auf Signale zwischen klar markierten Bewegungszonen.
Setup: Spielfläche, Start-/Wartezonen und Bewegungsrichtung klar markieren. Regeln und Stoppsignal vor dem Start demonstrieren.
Starting position: Alle starten hinter der Markierung mit freiem Blick auf den eigenen Bewegungsweg und warten auf das Signal.
Ordered execution: 1. Ziel, Spielfeld, Rollen und Stoppsignal kurz erklären; eine Proberunde ohne Zeitdruck durchführen.
2. Zonen erhalten unterschiedliche Bewegungsaufträge. Auf Signal wird kontrolliert zur nächsten freien Zone gewechselt; Laufrichtung und Wartebereich verhindern Gegenverkehr.
3. Während der Runde Abstände halten, Rollen fair wechseln und nur freigegebene Wege bzw. Stationen benutzen.
4. Auf Stoppsignal vollständig anhalten, Ergebnis ohne Ausscheiden auswerten und für die nächste Runde sicher zurücksetzen.
Finish and reset: Auf Stoppsignal Bewegung kontrolliert beenden, Material zurücklegen und die Fläche für die nächste Runde ordnen.
Breathing cue: Gleichmäßig weiteratmen; Intensität so wählen, dass kurze Anweisungen verstanden werden.
Tempo cue: Saubere Wege und Regeln vor Geschwindigkeit; nach jedem Signal erst orientieren, dann beschleunigen.
Coaching cues: Erst schauen, dann bewegen; Fair wechseln und Abstand halten; Sauber vor schnell
Quality criteria: Regeln werden verstanden, Abstände bleiben erhalten und Aufgaben werden technisch kontrolliert statt hektisch ausgeführt.
Common mistakes and corrections: Das Spiel wird zum Sprint und Abstände gehen verloren. → Tempo reduzieren, Laufwege verbreitern und die Runde erst nach sicherer Neuordnung starten.; Einzelne Personen dominieren Rollen oder Entscheidungen. → Rollen nach jeder Runde verbindlich wechseln und Erfolg als Teamziel definieren.
Safety notes: Keine Körperkontakte erzwingen, Laufwege trennen und bei rutschigem Boden, Schmerz oder Kontrollverlust sofort stoppen.
Prerequisites: Stoppsignal und Spielfeldgrenzen verstehen; benötigte Grundbewegungen schmerzfrei ausführen können.
Fallback: Gleiche Spielidee ohne Zeitdruck als Geh-/Markierungsaufgabe mit vereinfachter Regel durchführen.
Additional structured coaching: Not specified in the exercise catalog.

English exercise reference
Name: Zone Switch
Summary: Reaction game for youth: teams switch between clearly marked movement zones on signals.
Purpose: Reaction game for youth: teams switch between clearly marked movement zones on signals.
Setup: Clearly mark the play area, start/wait zones and direction of travel. Demonstrate the rules and stop signal before starting.
Starting position: Everyone starts behind the marker with a clear view of their movement path and waits for the signal.
Ordered execution: 1. Explain the goal, area, roles and stop signal; run one untimed practice round.
2. Zones have different movement tasks. On the signal, move under control to the next free zone; one-way routes and waiting areas prevent opposing traffic.
3. During the round maintain spacing, rotate roles fairly and use approved routes/stations only.
4. Stop fully on the signal, review the result without elimination and reset safely for the next round.
Finish and reset: On the stop signal, finish under control, return equipment and reset the area for the next round.
Breathing cue: Keep breathing steadily; choose an intensity that still allows short instructions to be understood.
Tempo cue: Clean routes and rules before speed; orient first after each signal, then accelerate.
Coaching cues: Look first, then move; Rotate fairly and keep spacing; Quality before speed
Quality criteria: Rules are understood, spacing is maintained and tasks are performed with control rather than rushing.
Common mistakes and corrections: The game turns into a sprint and spacing is lost. → Reduce pace, widen routes and restart only after the area is safely reset.; Individual players dominate roles or decisions. → Rotate roles after every round and define success as a team outcome.
Safety notes: Do not force physical contact, keep routes separated and stop immediately for slippery footing, pain or loss of control.
Prerequisites: Understand the stop signal and play-area boundaries; be able to perform the required basic movements pain-free.
Fallback: Use the same game idea without time pressure as a walking/marker task with simplified rules.
Additional structured coaching: Not specified in the exercise catalog.

The ordered execution steps are the source of truth for the sequence. Each frame must depict its corresponding step; do not collapse the exercise into one pose, add unlisted movements, or invent extra stages. The image explains movement over time and is not a comparison of people.

Never invent physical contact: only show touching, high-fives, grabbing or shared contact when a structured execution step explicitly requires it. Respect all stated distance and no-contact rules in every frame.

Safety is more important than dramatic action: show stable footing, controlled range, clear space and the stated supervision context. Do not depict pain, unsafe loading, a fall, collision, or an unlisted obstacle configuration.')
) m(file_name,digest,w,h,seed,canonical,age,steps,figure,frames,prompt)
JOIN exercises e ON e.seed_key=m.seed AND e.canonical_name=m.canonical AND e.min_age=m.age AND NOT e.archived
WHERE (SELECT sha256(string_agg(s.locale||s.step_order::VARCHAR||s.instruction,'' ORDER BY s.locale,s.step_order))
       FROM exercise_execution_steps s WHERE s.exercise_id=e.id AND s.locale IN ('de','en'))=m.steps
  AND NOT EXISTS (SELECT 1 FROM exercise_media_assets a WHERE a.exercise_id=e.id AND a.media_type IN ('image','illustration'))
  AND NOT EXISTS (SELECT 1 FROM exercise_image_generation_jobs j WHERE j.exercise_id=e.id)
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=e.id::VARCHAR);
INSERT INTO schema_migrations(version,name) VALUES (143,'seed_illustrations');
COMMIT;
