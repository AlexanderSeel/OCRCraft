BEGIN TRANSACTION;

-- Keep source links and saved sessions intact. Only rename known original labels.
CREATE TEMP TABLE station_labels AS
SELECT e.id,e.canonical_name,
  IF(e.seed_key='hip-90-90',' · 10+',' · Import') AS suffix,
  CASE e.canonical_name WHEN '90/90 Hip Switch' THEN '90/90 Hüftwechsel'
    WHEN 'hanging pike' THEN 'Hängender Pike' ELSE 'Hängende schräge Kniehebung' END AS original_de
FROM exercises e WHERE NOT e.archived AND (
  (e.seed_key='hip-90-90' AND e.min_age=10 AND e.canonical_name='90/90 Hip Switch')
  OR (e.seed_key IS NULL AND e.min_age IS NULL AND e.canonical_name IN ('hanging pike','hanging oblique knee raise')
    AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id AND r.provider='hasaneyldrm/exercises-dataset'))
) AND EXISTS (SELECT 1 FROM exercises other WHERE NOT other.archived AND other.id<>e.id
  AND other.seed_key IN ('hip-90-90-switch','hanging-pike','hanging-oblique-knee-raise')
  AND lower(other.canonical_name)=lower(e.canonical_name))
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=e.id::VARCHAR AND a.action='exercise.content-review');

UPDATE exercise_translations t SET name=t.name||s.suffix FROM station_labels s
WHERE t.exercise_id=s.id AND ((t.locale='de' AND t.name=s.original_de) OR (t.locale='en' AND t.name=s.canonical_name));
UPDATE exercises e SET canonical_name=e.canonical_name||s.suffix FROM station_labels s WHERE e.id=s.id;
DROP TABLE station_labels;

-- Outdoor station proposals. A trainer must confirm suitability before planning.
CREATE TEMP TABLE circuit_station AS SELECT * FROM (VALUES
  ('circuit-jack', 'drill', 'balance-agility', 'coordination,endurance', 'walk,agility', 'calves,shoulders,glutes', 'mobility-coordination', 'alternating', 'frontal'),
  ('circuit-heel', 'drill', 'balance-agility', 'coordination,balance', 'walk,balance', 'ankles-feet,calves,quadriceps', 'balance-precision', 'alternating', 'sagittal'),
  ('circuit-lunge', 'strength', 'strength', 'strength,balance', 'lunge,brace', 'glutes,quadriceps,hips', 'strength-conditioning', 'alternating', 'frontal'),
  ('circuit-press', 'strength', 'strength', 'strength_endurance,coordination', 'push,brace', 'shoulders,core,upper-back', 'strength-conditioning', 'bilateral', 'sagittal')
) AS v(seed_key,kind,category,goals,patterns,regions,skill,laterality,plane);

CREATE TEMP TABLE circuit_text AS SELECT * FROM (VALUES
  ('circuit-jack',
    'de',
    'Step Jack ohne Sprung',
    'Schritt-Hampelmann',
    'Arme und Schritte im gleichen Takt bewegen.',
    'Seitlich eine Armlänge und einen Schritt Platz lassen.',
    'Füße zusammen, Arme locker unten.',
    'Rechts zur Seite treten und die Arme bis Schulterhöhe öffnen. Beim Schließen Arme senken.',
    'Links wiederholen und mittig stoppen.',
    'Immer einen Fuß am Boden lassen.',
    'Schultern locker halten.',
    'Beide Füße springen gleichzeitig.',
    'Langsam auf einen Fuß verlagern.',
    'Seitlich tippen, Hände an der Hüfte.',
    'Abwechselnde Schritte mit Armöffnung.',
    'Nach zwei Schritten eine ruhige Pause im Stand einbauen.',
    'Locker am Platz gehen.'),
  ('circuit-jack',
    'en',
    'Low-impact Step Jack',
    'Step-out jack',
    'Coordinate arm opening with a side step.',
    'Leave room for a step and an arm span to each side.',
    'Feet together and arms down.',
    'Step right and open both arms to shoulder height. Bring feet together as arms lower.',
    'Repeat left and stop in the middle.',
    'Keep one foot grounded.',
    'Relax the shoulders.',
    'Both feet leave the ground.',
    'Shift slowly onto one foot.',
    'Tap to the side with hands at hips.',
    'Alternate steps with arm opening.',
    'Add a steady pause every two steps.',
    'Walk in place.'),
  ('circuit-heel',
    'de',
    'Fersentippen im Wechsel',
    'Heel Dig',
    'Die Ferse präzise vorn aufsetzen.',
    'Pro Person einen freien Schritt nach vorn einplanen.',
    'Hüftbreit stehen, Hände an den Hüften.',
    'Rechte Ferse kurz vor dem Körper auftippen, Zehen dabei anheben. Gewicht links lassen.',
    'Rechts zurückstellen und Seite wechseln.',
    'Standknie locker lassen.',
    'Aufrecht bleiben.',
    'Das Gewicht kippt nach vorn.',
    'Ferse näher am Standfuß platzieren.',
    'Nur die Zehen im Stand anheben.',
    'Abwechselnd vorn mit der Ferse tippen.',
    'Beim Tippen kurz innehalten und ruhig zurückkehren.',
    'Kleine Schritte am Platz.'),
  ('circuit-heel',
    'en',
    'Alternating Heel Dig',
    'Forward heel tap',
    'Place the heel accurately in front.',
    'Leave one free step ahead of each person.',
    'Stand hip-width with hands at hips.',
    'Tap the right heel just ahead, toes up. Keep weight on the left foot.',
    'Step back to centre and switch sides.',
    'Soften the standing knee.',
    'Stay upright.',
    'Weight tips forward.',
    'Place the heel closer to the standing foot.',
    'Lift only the toes while standing.',
    'Tap alternate heels in front.',
    'Pause briefly on the tap and return smoothly.',
    'Take small steps in place.'),
  ('circuit-lunge',
    'de',
    'Flacher seitlicher Ausfallschritt',
    'Seitlicher Lastwechsel',
    'Das Bein beim seitlichen Verlagern kontrolliert belasten.',
    'Eine freie Schrittlänge zu beiden Seiten lassen.',
    'Hüftbreit stehen, Hände vor der Brust.',
    'Nach rechts treten, Hüfte leicht zurückschieben und das rechte Knie wenig beugen. Beide Füße am Boden halten.',
    'Zur Mitte zurückdrücken, aufrichten und wechseln.',
    'Knie in Fußrichtung führen.',
    'Nur so weit gehen, wie die Ferse unten bleibt.',
    'Das gebeugte Knie kippt nach innen.',
    'Schritt und Beugung verkleinern.',
    'Im breiten Stand nur das Gewicht verlagern.',
    'Flache Schritte zu beiden Seiten.',
    'Vor der Rückkehr kurz stabil halten.',
    'Aufrecht zur Seite tippen.'),
  ('circuit-lunge',
    'en',
    'Shallow Lateral Lunge',
    'Side lunge',
    'Control the load as weight shifts sideways.',
    'Leave a full step clear on each side.',
    'Stand hip-width with hands in front of the chest.',
    'Step right, send hips slightly back and soften the right knee. Keep both feet grounded.',
    'Push back to centre, stand tall and switch sides.',
    'Track the knee over the foot.',
    'Keep the heel grounded throughout.',
    'The bent knee falls inward.',
    'Shorten the step and reduce depth.',
    'Only shift weight in a wide stance.',
    'Perform shallow steps on both sides.',
    'Hold briefly before returning.',
    'Tap to the side standing tall.'),
  ('circuit-press',
    'de',
    'Armstrecken im Stand',
    'Schulterdrücken ohne Gewicht',
    'Die Arme bei ruhigem Rumpf nach oben führen.',
    'Über Kopf und seitlich freien Raum prüfen.',
    'Locker stehen, Hände neben den Schultern, Ellenbogen leicht vor dem Körper.',
    'Beide Hände langsam nach oben strecken, nur so weit es angenehm bleibt.',
    'Zur Schulterhöhe absenken und Arme ausschütteln.',
    'Rippen über dem Becken halten.',
    'Nacken locker lassen.',
    'Der Rücken weicht ins Hohlkreuz aus.',
    'Bewegungsweg verkürzen und ausatmen.',
    'Hände nur bis Augenhöhe führen.',
    'Beide Arme ruhig heben und senken.',
    'Abwechselnd einen Arm strecken, ohne zur Seite zu kippen.',
    'Schultern locker kreisen.'),
  ('circuit-press',
    'en',
    'Standing Unloaded Press',
    'No-weight overhead press',
    'Reach up with a steady torso.',
    'Check overhead and lateral clearance.',
    'Stand relaxed with hands at shoulders and elbows slightly forward.',
    'Slowly reach both hands up within a comfortable range.',
    'Lower to shoulder height and relax the arms.',
    'Keep ribs over the pelvis.',
    'Relax the neck.',
    'The lower back arches.',
    'Reduce range and breathe out.',
    'Raise hands only to eye level.',
    'Lift and lower both arms smoothly.',
    'Alternate arms without leaning to either side.',
    'Circle shoulders gently.')
) AS v(seed_key,locale,title,synonym,aim,layout,start_pose,action_text,finish,cue1,cue2,mistake,correction,easy,standard,challenge,fallback);

INSERT INTO exercises (
  seed_key,canonical_name,category,default_phase,risk_level,min_age,indoor,outdoor,
  exercise_type,difficulty,impact_level,coordination_complexity,progression_required,
  space_requirement,supports_reps,supports_seconds,supports_minutes,supports_metres,
  supports_rounds,supports_attempts,setup_seconds,transition_seconds,station_capacity,
  suitable_for_kids,suitable_for_youth,suitable_for_adults,supervision,indoor_suitable,
  outdoor_suitable,laterality,movement_plane,surface_requirements,weather_terrain,obstacle_configuration,
  max_simultaneous_participants,default_duration_seconds
)
SELECT s.seed_key,(SELECT title FROM circuit_text en WHERE en.seed_key=s.seed_key AND en.locale='en'),s.category,'main','low',6,false,true,
  s.kind,'beginner','low',IF(s.kind='strength','simple','moderate'),true,
  'medium',false,true,true,false,true,false,30,20,8,
  true,true,true,'increased',false,true,laterality,plane,
  'Ebene, griffige Fläche ohne Löcher oder Hindernisse im Auslauf.',
  'Bei Nässe, schlechter Sicht oder Gegenverkehr Station aussetzen.',
  NULL,8,60
FROM circuit_station s JOIN circuit_text t USING (seed_key) WHERE t.locale='de';

CREATE TEMP TABLE circuit AS
SELECT e.id,e.seed_key,e.exercise_type,e.station_capacity,e.setup_seconds,e.transition_seconds,
       e.supervision,e.space_requirement,s.goals,s.patterns,s.regions,s.skill
FROM exercises e JOIN circuit_station s USING (seed_key);

CREATE TEMP TABLE circuit_coaching AS
SELECT m.*,t.* EXCLUDE(seed_key),
  IF(locale='de',
     'Ebene, griffige Fläche und freie Wege prüfen. Stoppsignal vorführen. Bei Nässe, Gegenverkehr, Unsicherheit oder Schmerzen abbrechen.',
     'Check for level, firm footing and clear paths. Demonstrate the stop signal. Stop if wet, in conflicting traffic, unsure or in pain.')
  || IF(locale='de',' In Sichtweite bleiben.',' Stay within sight.') AS safety,
  IF(locale='de','Kurze Durchgänge mit Pausen nach Bedarf. Vor dem Wechsel alle Wege räumen.',
                 'Use short turns and rest as needed. Clear all paths before rotating.') AS rest
FROM circuit m JOIN circuit_text t USING(seed_key);

INSERT INTO exercise_translations (exercise_id,locale,name,summary,instructions,coaching_cues,common_mistakes)
SELECT id,locale,title,aim,concat_ws(' ',layout,start_pose,action_text,finish,safety),
       concat_ws(' ',cue1,cue2),concat_ws(' ',mistake,correction) FROM circuit_coaching;
INSERT INTO exercise_aliases SELECT id,locale,synonym FROM circuit_coaching;

INSERT INTO exercise_details (
  exercise_id,locale,purpose,setup,start_position,finish_reset,breathing_cue,tempo_cue,safety_notes,
  quality_criteria,beginner_prescription,standard_prescription,advanced_prescription,work_rest_guidance,
  level_1,level_2,level_3,child_youth_variant,prerequisites,fallback_exercise,difficulty,supervision,
  space_requirement,setup_seconds,transition_seconds,station_capacity,outdoor_variant
)
SELECT id,locale,aim,layout,start_pose,finish,
       IF(locale='de','Ruhig weiteratmen.','Breathe freely.'),
       IF(locale='de','Im eigenen Tempo, ohne Wettlauf.','Move at your own pace without racing.'),
       safety,concat_ws(' ',cue1,cue2),easy,standard,challenge,rest,easy,standard,challenge,
       IF(locale='de','Erst vormachen, dann einzeln erproben. ','Demonstrate first, then try individually. ') || easy,
       IF(locale='de','Stoppsignal verstehen und sicher stehen können.','Understand the stop signal and stand steadily.'),
       fallback,'beginner',supervision,space_requirement,setup_seconds,transition_seconds,station_capacity,
       concat_ws(' ',layout,safety)
FROM circuit_coaching;
INSERT INTO exercise_execution_steps
SELECT id,locale,step,instruction FROM circuit_coaching, LATERAL (VALUES (1,start_pose),(2,action_text),(3,finish)) v(step,instruction);
INSERT INTO exercise_coaching_cues
SELECT id,locale,n,cue FROM circuit_coaching, LATERAL (VALUES (1,cue1),(2,cue2)) v(n,cue);
INSERT INTO exercise_common_mistakes SELECT id,locale,1,mistake,correction FROM circuit_coaching;
INSERT INTO exercise_training_phases SELECT id,'main' FROM circuit;
INSERT INTO exercise_training_goals SELECT id,unnest(string_split(goals,',')) FROM circuit;
INSERT INTO exercise_movement_patterns SELECT id,unnest(string_split(patterns,',')) FROM circuit;
INSERT INTO exercise_body_regions SELECT id,region,IF(region=split_part(regions,',',1),'primary','secondary')
  FROM circuit, unnest(string_split(regions,',')) v(region);
INSERT INTO exercise_ocr_skills SELECT id,skill,'primary' FROM circuit;
INSERT INTO exercise_tags SELECT id,unnest(['kids','low-impact','coordination']) FROM circuit;
INSERT INTO exercise_source_references (exercise_id,provider,title,source_url,source_type,notes)
SELECT id,'OCRCraft','Zirkel · ' || title,'/exercises/' || id::VARCHAR,'ai_assisted',
  'Vorschlag für eine Fachprüfung. Altersgrenze, Aufbau, Freizone und Kapazität lokal bestätigen.'
FROM circuit_coaching WHERE locale='de';

INSERT INTO exercise_environment_reviews (exercise_id,disposition,reason,review_status)
SELECT id,'portable','Bodennahe Outdoor-Variante. Wege, Fläche und Aufsicht lokal prüfen.','pending' FROM circuit;

UPDATE search_index_state SET status='dirty',last_error=NULL;
DROP TABLE circuit_coaching;
DROP TABLE circuit;
DROP TABLE circuit_text;
DROP TABLE circuit_station;
INSERT INTO schema_migrations(version,name) VALUES (96,'circuit_stations');
COMMIT;
