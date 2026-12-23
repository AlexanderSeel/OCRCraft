BEGIN TRANSACTION;

-- A missing measurement must stay distinguishable from a measured two metres.
ALTER TABLE exercise_obstacle_guidance ALTER COLUMN clear_zone_metres DROP NOT NULL;

-- Only the original unedited imports. A plan for a young group is not an age clearance.
CREATE TEMP TABLE sheet_obstacles AS
SELECT e.id, p.*
FROM (VALUES
  ('club-sheet-peg','Suspended pegboard',16,'grip-hang',
   'Hängendes Pegboard','Suspended pegboard',
   'Befestigung, Fallhöhe, Lochabstände und Reichweite prüfen. Beidseitig sicheren Griff und Abstieg mit Bodenhilfe zeigen.',
   'Check mounting, fall height, hole spacing and reach. Demonstrate a secure grip on both sides and a supported dismount.',
   'Nur einen kontrollierten Griffwechsel zeigen. Bei Pendeln oder unsicherem Griff sofort mit Hilfe absteigen.',
   'Make one controlled grip change. Step down with assistance if the board swings or grip becomes uncertain.',
   'Griffwechsel im Stand ohne Last nachstellen.','Rehearse the grip change standing without a load.'),
  ('club-sheet-ninja','Angled ninja steps',12,'balance-precision',
   'Geneigte Trittflächen','Angled steps',
   'Standfestigkeit, Tritthöhen, Neigung, Abstände und rutschfeste Oberflächen prüfen. Sicheren Einbeinstand am Boden zeigen.',
   'Check stability, step heights, slope, gaps and traction. Demonstrate single-leg balance on the ground.',
   'Einzeln von Fläche zu Fläche steigen. Nicht springen. Bei Rutschen oder zu großem Abstand abbrechen.',
   'Step from one surface to the next without jumping. Stop if a step slips or the gap is too wide.',
   'Markierungen auf ebenem Boden abgehen.','Walk between markers on level ground.'),
  ('club-sheet-window','Window obstacle step-through',12,'wall-vault',
   'Hindernisrahmen mit Durchstieg','Obstacle frame with opening',
   'Schwellenhöhe, lichte Öffnung, Kanten und Auftritt auf beiden Seiten prüfen. Bodennahe Übersteigprobe ohne Anlauf.',
   'Check sill height, clear opening, edges and footing on both sides. Rehearse a low step-over without a run-up.',
   'Mit den Füßen zuerst durchsteigen. Bei fehlender Kopffreiheit auslassen. Kein Sprung und kein Kopfsprung.',
   'Step through feet first. Skip if there is insufficient headroom. Do not jump or dive.',
   'Über eine Bodenlinie steigen.','Step across a line on the ground.'),
  ('club-sheet-ladder','Low rig suspended ladder',14,'traverse',
   'Hängende Leiter am niedrigen Rig','Suspended ladder on a low rig',
   'Aufhängung, Fallhöhe, Sprossenabstand und Reichweite prüfen. Sicheren Stützgriff und kontrollierten Abstieg zeigen.',
   'Check anchors, fall height, rung spacing and reach. Demonstrate a secure supported grip and a controlled dismount.',
   'Ohne Schwung zur nächsten Sprosse greifen. Vor nachlassendem Griff mit Hilfe absteigen.',
   'Reach for the next rung without swinging. Step down with assistance before grip weakens.',
   'Im Stand abwechselnd nach erreichbaren Markierungen greifen.','Alternate reaching for nearby markers while standing.')
) p(key,original,age,skill,gear_de,gear_en,prereq_de,prereq_en,exit_de,exit_en,easy_de,easy_en)
JOIN exercises e ON e.seed_key=p.key AND e.canonical_name=p.original
JOIN exercise_obstacle_guidance g ON g.exercise_id=e.id AND g.locale='de'
WHERE NOT e.archived AND e.exercise_type='obstacle' AND e.min_age IS NULL
  AND e.difficulty='beginner' AND e.risk_level='high' AND e.supervision='direct'
  AND e.suitable_for_kids IS FALSE AND e.suitable_for_youth IS TRUE AND e.suitable_for_adults IS FALSE
  AND e.station_capacity=1 AND e.updated_at=e.created_at
  AND g.clear_zone_metres=2 AND contains(g.equipment_configuration,'ungeprüfte Editorwert')
  AND e.club_obstacle_height_cm IS NULL AND e.club_obstacle_span_cm IS NULL AND e.club_obstacle_reach_cm IS NULL
  AND NOT EXISTS (SELECT 1 FROM exercise_obstacle_guidance l WHERE l.exercise_id=e.id AND l.locale='en')
  AND NOT EXISTS (SELECT 1 FROM club_obstacle_review_state s WHERE s.exercise_id=e.id)
  AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=e.id::VARCHAR);

UPDATE exercises e SET min_age=p.age, difficulty='advanced', coordination_complexity='complex',
  progression_required=true, supports_seconds=false, supports_rounds=false, supports_minutes=false,
  updated_at=current_timestamp
FROM sheet_obstacles p WHERE e.id=p.id;

UPDATE exercise_obstacle_guidance g SET clear_zone_metres=NULL,
  equipment_configuration=p.gear_de||' · Fallschutz und Freizone vor Ort prüfen.',
  prerequisites=p.prereq_de, approach='Nur einzeln nach Einweisung und Freigabe mit direkter Aufsicht starten.',
  exit_reset=p.exit_de, fallback_exercise=p.easy_de
FROM sheet_obstacles p WHERE g.exercise_id=p.id AND g.locale='de';

INSERT INTO exercise_obstacle_guidance (exercise_id,locale,equipment_configuration,prerequisites,approach,
  execution,exit_reset,fallback_exercise,station_capacity,clear_zone_metres)
SELECT p.id,'en',p.gear_en||' · Check fall protection and clearance on site.',p.prereq_en,
  'One at a time under direct supervision after instruction and clearance.',s.instruction,
  p.exit_en,p.easy_en,1,NULL
FROM sheet_obstacles p JOIN exercise_execution_steps s ON s.exercise_id=p.id AND s.locale='en' AND s.step_order=1;

INSERT INTO club_obstacle_review_state (exercise_id,dimensions_status,dimensions_note)
SELECT id,'review','Maße, Freizone, Fallschutz und Herstellerangaben vor Ort prüfen.' FROM sheet_obstacles;
INSERT OR IGNORE INTO exercise_ocr_skills SELECT id,skill,'primary' FROM sheet_obstacles;
INSERT INTO equipment (seed_key,name_de,name_en,quantity_available)
SELECT key,gear_de,gear_en,0 FROM sheet_obstacles p
WHERE NOT EXISTS (SELECT 1 FROM equipment eq WHERE eq.seed_key=p.key);
INSERT OR IGNORE INTO exercise_equipment (exercise_id,equipment_id,quantity_required)
SELECT p.id,eq.id,1 FROM sheet_obstacles p JOIN equipment eq ON eq.seed_key=p.key AND NOT eq.archived;
DROP TABLE sheet_obstacles;
UPDATE search_index_state SET status='dirty',last_error=NULL;
INSERT INTO schema_migrations(version,name) VALUES (140,'club_obstacle_proposals');
COMMIT;
