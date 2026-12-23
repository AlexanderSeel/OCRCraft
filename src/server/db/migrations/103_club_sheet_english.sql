-- English counterparts for the club sheets. Preserve local translations,
-- German originals, setup restrictions and all trainer decisions.
BEGIN TRANSACTION;
CREATE TEMP TABLE sheet_translations AS
SELECT t.exercise_id,c.* FROM (VALUES
  ('ape','Legs, shoulder support and coordination','From a low squat, plant your hands shoulder-width apart. Shift your weight and hop your feet sideways past your hands in small jumps. Change direction.','Land softly and keep your hands steady. Pause if you feel discomfort.'),
  ('cat','Spinal mobility','Start on hands and knees. Slowly round your back and lower your head, then gently reverse the movement.','Keep breathing. Move only as far as feels comfortable.'),
  ('chaos','Coordination and teamwork','Stand in a circle and pass one ball in a fixed order. Put your hands behind your back after passing. Add a second ball once everyone knows the sequence.','Use gentle underarm passes. Do not throw at anyone. Stay in the circle.'),
  ('chase','Reaction speed','Play rock paper scissors. The loser moves towards their own line. The winner tags them gently on the back or upper arm.','Walk briskly if the ground is slippery. Do not push.'),
  ('cobra','Open the chest','Lie face down, gently lift your upper body and open your chest. Hold for 30 seconds.','Keep breathing. Move only as far as feels comfortable.'),
  ('cones','Reaction and attention','Run around the outside of the rope circle. On the whistle, each player places one cone in the middle. Anyone without a cone distributes the cones for the next round.','Keep paths clear. Do not compete for the same cone.'),
  ('dog','Back and hamstrings','Plant your hands and feet, lift your hips and lengthen your back. Ease your heels towards the ground. Hold for 30 seconds.','Keep breathing. Move only as far as feels comfortable.'),
  ('flip','Reaction and spatial awareness','Turn cones to face your team''s direction. Stop on the signal. Add three squats before each flip, then use three jumping jacks instead.','Flip one cone per turn. No guarding, pushing or diving.'),
  ('frog','Hip mobility','Kneel, open your knees and gently ease your hips back. Hold for 30 seconds.','Keep breathing. Move only as far as feels comfortable.'),
  ('hoops','Coordination and balance','Jump with both feet into the next hoop. Align with the pool noodle and land with one foot on either side of it.','Leave room to land. Start only when the path is clear.'),
  ('ice','Communication, balance and planning','Share two mats as a team. Pass a third mat forward and lay it down. Move up together, then pass the empty mat forward. Repeat to the finish line.','Stop if someone touches the ground and help them back. Never pull an occupied mat or jump. Use dry surfaces only. Use small teams on small mats.'),
  ('ladder','Grip strength and body tension','Traverse the ladder hand over hand along the rungs.','Provide direct supervision. Step down under control before grip weakens.'),
  ('meerkat','Back, glutes and core','Lie face down with chest and pelvis on the mat. Lift one arm and the opposite leg slightly. Hold briefly, lower and switch sides.','Keep your head aligned with your back. Avoid arching. Use small, pain-free movements.'),
  ('mobile','Prepare the joints for movement','Walk while gently turning and nodding your head and circling shoulders, arms and hands. Stop walking, turn your torso, circle your hips, bend your knees, move your ankles and rise onto your toes.','Use gentle movements and leave space between participants.'),
  ('ninja','Balance','Follow the demonstrated path across the angled steps in order.','Go one at a time at your own pace. Provide direct supervision and keep the landing clear. Check setup and age clearance on site.'),
  ('peg','Grip and body control','Change grips on the suspended pegboard as demonstrated.','Go one at a time at your own pace. Provide direct supervision and keep the landing clear. Check setup and age clearance on site.'),
  ('rescue','Reaction and spatial awareness','Carry one baby animal from the centre to a nest at the edge. If gently tagged, put it back, run once around the outside of the cage and rejoin.','Do not push or block anyone.'),
  ('sloth','Grip and shoulder stability','Hang still from a low bar, rings or straps. Vary hand spacing. Feet may touch the ground. Make several short attempts.','Check grips. Do not swing. Step down before grip weakens.'),
  ('tunnel','Core and shoulder stability','One child starts on hands and knees with feet in a hoop. Their partner slides the hoop towards their hands. Crawl forward until both feet are inside the hoop again.','Move the hoop slowly and keep it clear of hands and feet.'),
  ('window','Body control','Step through the opening and place your feet down under control on the far side.','Check the ground. Do not jump or dive head first.')
) c(sheet,purpose,step_text,cue)
JOIN exercises e ON e.seed_key='club-sheet-'||c.sheet
JOIN exercise_translations t ON t.exercise_id=e.id AND t.locale='en'
WHERE t.summary='Club session · see German source before use' AND t.instructions IS NULL
 AND NOT e.archived AND NOT EXISTS (SELECT 1 FROM exercise_execution_steps s WHERE s.exercise_id=e.id AND s.locale='en');

UPDATE exercise_translations t SET summary=s.purpose,instructions=s.step_text||' '||s.cue,coaching_cues=coalesce(nullif(t.coaching_cues,''),s.cue)
FROM sheet_translations s WHERE t.exercise_id=s.exercise_id AND t.locale='en';
INSERT INTO exercise_execution_steps (exercise_id,locale,step_order,instruction)
SELECT exercise_id,'en',1,step_text FROM sheet_translations;
DROP TABLE sheet_translations;
UPDATE search_index_state SET status='dirty',last_error=NULL;
INSERT INTO schema_migrations(version,name) VALUES (103,'club_sheet_english');
COMMIT;
