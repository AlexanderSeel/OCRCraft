-- Separate machine-based originals from proposals. Keep the environment review
-- ledger as historical evidence of the original automatic substitutions.
BEGIN TRANSACTION;

INSERT OR IGNORE INTO equipment (seed_key,name_de,name_en,quantity_available) VALUES
 ('external-treadmill','Laufband','Treadmill',0),
 ('external-ghd','Glute-Ham-Gerät','Glute-ham developer',0);

-- Only standard import records with no individual edits or accepted age.
-- Match both the current setup and the original system-generated variant.
CREATE TEMP TABLE pending_setup AS
SELECT e.id,e.canonical_name,eq.seed_key AS prior_key,
 CASE
   WHEN e.canonical_name='inverse leg curl (on pull-up cable machine)' THEN 'external-cable'
   WHEN e.canonical_name='glute-ham raise' THEN 'external-ghd'
   WHEN e.canonical_name='cycle cross trainer' THEN 'external-elliptical-machine'
   WHEN e.canonical_name='walking on incline treadmill' THEN 'external-treadmill'
   WHEN e.canonical_name='stationary bike walk' THEN 'external-stationary-bike'
   WHEN starts_with(en.outdoor_variant,'Outdoor variation: leverage machine →') AND eq.seed_key='resistance-band' THEN 'external-leverage-machine'
   WHEN starts_with(en.outdoor_variant,'Outdoor variation: sled machine →') AND eq.seed_key='sled' THEN 'external-sled-machine'
   WHEN starts_with(en.outdoor_variant,'Outdoor variation: smith machine →') AND eq.seed_key='resistance-band' THEN 'external-smith-machine'
   WHEN starts_with(en.outdoor_variant,'Outdoor variation: cable →') AND eq.seed_key='resistance-band' THEN 'external-cable'
 END AS gym_key,
 CASE
   WHEN eq.seed_key='kettlebell' AND starts_with(en.outdoor_variant,'Outdoor variation: dumbbell →') THEN 'external-dumbbell'
   WHEN eq.seed_key='sandbag' AND starts_with(en.outdoor_variant,'Outdoor variation: barbell →') THEN 'external-barbell'
   WHEN eq.seed_key='resistance-band' AND starts_with(en.outdoor_variant,'Outdoor variation: ez barbell →') THEN 'external-ez-barbell'
   WHEN eq.seed_key='sandbag' AND starts_with(en.outdoor_variant,'Outdoor variation: olympic barbell →') THEN 'external-olympic-barbell'
   WHEN eq.seed_key='kettlebell' AND e.canonical_name='sledge hammer' THEN 'external-hammer'
   WHEN eq.seed_key='sandbag' AND e.canonical_name='trap bar deadlift' THEN 'external-trap-bar'
   WHEN eq.seed_key='sandbag' AND (contains(e.canonical_name,'weighted') OR e.canonical_name IN ('otis up','wrist rollerer','controlled wrist rollerer')) THEN 'external-weighted'
   WHEN eq.seed_key='mat' AND contains(e.canonical_name,'bosu ball') THEN 'external-bosu-ball'
   WHEN eq.seed_key='mat' AND contains(e.canonical_name,'ball') THEN 'external-stability-ball'
   WHEN eq.seed_key='mat' AND contains(e.canonical_name,'wheel roller') THEN 'external-wheel-roller'
   WHEN eq.seed_key='mat' AND starts_with(e.canonical_name,'roller ') THEN 'external-roller'
   WHEN eq.seed_key='resistance-band' AND ((contains(e.canonical_name,'assisted') AND NOT starts_with(e.canonical_name,'band ')) OR e.canonical_name='behind head chest stretch') THEN 'external-assisted'
 END AS original_key
FROM exercises e
JOIN exercise_details en ON en.exercise_id=e.id AND en.locale='en'
JOIN exercise_details de ON de.exercise_id=e.id AND de.locale='de'
JOIN exercise_environment_reviews v ON v.exercise_id=e.id
JOIN exercise_equipment m ON m.exercise_id=e.id AND m.quantity_required=1
JOIN equipment eq ON eq.id=m.equipment_id AND NOT eq.archived
WHERE e.seed_key IS NULL AND NOT e.archived AND e.min_age IS NULL AND e.outdoor_suitable
 AND e.suitable_for_kids IS NULL AND e.suitable_for_youth IS NULL AND e.suitable_for_adults IS NULL
 AND en.level_1='Shorten the range of motion or reduce the load.'
 AND de.level_1='Bewegungsumfang oder Last reduzieren.'
 AND (coalesce(en.outdoor_variant,'')='' OR starts_with(en.outdoor_variant,'Outdoor variation: '))
 AND (coalesce(de.outdoor_variant,'')='' OR starts_with(de.outdoor_variant,'Outdoor-Variante: '))
 AND v.reason IN ('Studio-/Provider-Gerät auf portables Outdoor- oder Hallen-Equipment normalisiert.',
                  'Kein studioexklusives Equipment erkannt.')
 AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id AND r.source_type='dataset')
 AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_type='exercise' AND a.entity_id=e.id::VARCHAR)
 AND NOT EXISTS (SELECT 1 FROM exercise_equipment other WHERE other.exercise_id=e.id AND other.equipment_id<>eq.id)
 AND NOT EXISTS (SELECT 1 FROM exercise_outdoor_variant_equipment o WHERE o.exercise_id=e.id AND (o.equipment_id<>eq.id OR o.quantity_required<>1));

-- A cable exercise without a reviewed portable variant still describes a cable
-- station. A future new variant can be proposed independently of this original.
INSERT OR IGNORE INTO exercise_tags (exercise_id,tag_id)
SELECT id,'fitnessstudio' FROM pending_setup WHERE gym_key IS NOT NULL;

-- Only the gym originals need a fixed apparatus. Unknown outdoor suitability
-- for the rest keeps a proposed substitution out of outdoor filters.
UPDATE exercises SET outdoor_suitable=IF(p.gym_key IS NOT NULL,false,NULL),updated_at=current_timestamp
FROM pending_setup p WHERE exercises.id=p.id;

-- Remove the generic instructions only after preserving the original setup.
UPDATE exercise_details SET outdoor_variant=NULL
WHERE exercise_id IN (SELECT id FROM pending_setup);
DELETE FROM exercise_outdoor_variant_equipment WHERE exercise_id IN (SELECT id FROM pending_setup WHERE gym_key IS NOT NULL OR original_key IS NOT NULL);
DELETE FROM exercise_equipment WHERE exercise_id IN (
 SELECT p.id FROM pending_setup p JOIN equipment eq ON eq.seed_key=coalesce(p.gym_key,p.original_key) AND NOT eq.archived
);
INSERT INTO exercise_equipment(exercise_id,equipment_id,quantity_required)
SELECT p.id,eq.id,1 FROM pending_setup p JOIN equipment eq ON eq.seed_key=coalesce(p.gym_key,p.original_key) AND NOT eq.archived;

-- Correct machine names only where they are still unedited import defaults.
UPDATE equipment SET name_de=v.de,name_en=v.en
FROM (VALUES
 ('external-leverage-machine','leverage machine','Hebelmaschine','Lever machine'),
 ('external-sled-machine','sled machine','Beinpressenschlitten','Leg press sled'),
 ('external-elliptical-machine','elliptical machine','Crosstrainer','Elliptical trainer'),
 ('external-stationary-bike','stationary bike','Fahrradergometer','Stationary bike'),
 ('external-dumbbell','dumbbell','Kurzhantel','Dumbbell'),
 ('external-barbell','barbell','Langhantel','Barbell'),
 ('external-ez-barbell','ez barbell','SZ-Stange','EZ bar'),
 ('external-olympic-barbell','olympic barbell','Olympische Langhantel','Olympic barbell'),
 ('external-trap-bar','trap bar','Sechskantstange','Trap bar'),
 ('external-stability-ball','stability ball','Gymnastikball','Stability ball'),
 ('external-bosu-ball','bosu ball','Balance-Halbkugel','Balance dome'),
 ('external-roller','roller','Rolle','Roller'),
 ('external-wheel-roller','wheel roller','Bauchroller','Ab wheel'),
 ('external-hammer','hammer','Hammer','Hammer'),
 ('external-weighted','weighted','Zusatzlast','Additional load'),
 ('external-assisted','assisted','Unterstützung prüfen','Check assistance'),
 ('external-cable','cable','Kabelzug','Cable machine'),
 ('external-smith-machine','smith machine','Multipresse','Smith machine')
) v(key,original,de,en)
WHERE equipment.seed_key=v.key AND name_de=v.original AND name_en=v.original;

DROP TABLE pending_setup;
UPDATE search_index_state SET status='dirty',last_error=NULL;
INSERT INTO schema_migrations(version,name) VALUES (111,'separate_gym_imports');
COMMIT;
