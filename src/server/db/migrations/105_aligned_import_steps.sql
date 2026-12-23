-- One frame per movement. Keep adjacent setup cues and repetition instructions
-- with the associated pose. In four cases English splits a single German step.
-- Zero skips only the repeated lower/repeat cycle in the cable curl export.
BEGIN TRANSACTION;
CREATE TEMP TABLE sequences AS
SELECT e.id,v.original,v.frames FROM (VALUES
  ('assisted lying leg raise with lateral throw down','43d1060385f662a0c0aae414a878b550c24a62915589c5fb3c1724d15998a4f4','12345677'),
  ('band fixed back close grip pulldown','adcca1fc0850d7c407fffb1e4dfb55ae9f72355110bb3d74530b452ff6189ed0','12345677'),
  ('band fixed back underhand pulldown','71ab2a713eae5f7714a14b74c261ddaf71fd3f2bd2988c8f0e0d5043b963324e','112345677'),
  ('band horizontal pallof press','4fa6f14ea397ff33b7ba8406ef4721b527700c87b0c6e5d0893fa30f285aa7f6','112345677'),
  ('band one arm twisting chest press','086dc7fe8708dd44470147e7c3e0b00d073bf62e99a46d23cb716386f3ef412a','12345677'),
  ('barbell bench squat','16bc345788e7f0cf4a258b7937c6098b91ee9e2bdec9b28b9941d7b20f8f96b2','12345677'),
  ('barbell full squat','6f06ac1b98579f7d5059ea4d9ff949b983e586ecc429a6b87e21f06f098408a4','12345677'),
  ('barbell full squat (back pov)','d994ee7b17526cb764952120f94b0fe59d7dde3059002d721f80e5f721a47231','12345677'),
  ('barbell full squat (side pov)','73ba3029361f2dce75e4482635801f0e7974c1a5304229e228eaaa29a07d1031','12345677'),
  ('barbell one arm snatch','518e6aa302f31aa03fa5e94d47acd9a4a93ea144ca3c128ba33fdc22ff447335','12345677'),
  ('barbell pin presses','6ca568351d4d49ecb54cf07a3897b2e6a4262fb5c81b60c34f421cf7cd461c13','12345677'),
  ('barbell prone incline curl','d78287d299bbfa2153a7570d8f4af363a0109653094231468812314e271d61da','112345677'),
  ('barbell prone incline curl with intensive','3839899ce4c62068ef116ecee421beeac16d5a98b0b9ab19d759048cfa6cba4f','112345677'),
  ('barbell reverse grip incline bench row','529ab5cc0b27f962ada56b3aeaffddc38debaf37a2aca19a569b16b3273077ed','12345677'),
  ('barbell squat jump step rear lunge','bd2c0cf8de98ea10496172f7303dabfda12331b17a3c820fcd2746f75290053b','12345677'),
  ('cable bench press','fb853368924eb02859227f2a1e3aa2a5eb350ab2448b7862627c1fe58730d2f7','12345677'),
  ('cable decline press','3805407811a1554af6f075874f275b7902ca0c3d8324225679dc48187559c225','12345677'),
  ('cable incline fly (on stability ball)','1bfb617fc48f65c466dda0c75ce0a7453fada2d5cbc933caf9860662ae4ccfa9','112345677'),
  ('cable incline triceps extension','e5f2b0a1abac205b6c37003098f3adeb03b297ca6235750cfb3bfef638ce9992','12345677'),
  ('cable judo flip','31a7ca36f3da81d7c3153f25fd0809c7ed2b3096eab07563713113aaa9e8bdd9','12345677'),
  ('cable judo flip with static','4ea0b791061974581f92a23bc3220f00f1b664e103dd31f3d5b0a387b52f9f9b','12345677'),
  ('cable lateral pulldown (with rope attachment) core','dc6f0538957e2a021fc0daa8500eb2af67d6ec10229e3728e98f2c909ab3b95b','12345677'),
  ('cable lying bicep curl','5a106b95d5df0f25b5cde8152edd349bf5ab0b99b9ae97be0a0e7aaac33b2b66','12345677'),
  ('cable lying close-grip curl','74c40a608bebd6214e20e96c61c6b0b790e410c8a757f9a4699cc1f8b97f0b94','12345677'),
  ('cable one arm curl','334a31b91612b964cf41ba02e466544b049a6a6fc3b2afa6bd93bf3496c50942','123450006'),
  ('cable one arm pulldown','286746275abadfce63c6a5a9a569ad6d4d25cd674184a6263b6b2636e616f865','123456777'),
  ('cable one arm reverse preacher curl','095b6f651799ac9aed04a65d4033067a94f1f7d39746e448d79aaac76fcd4b3f','123456777'),
  ('cable one arm straight back high row (kneeling)','166e3acba59a6b44b5acb193fd494a4378c61481fb22816cd8f2b26ddd47e0b4','12345677'),
  ('cable one arm tricep pushdown','7aa593bc41ba0dbca3ce8c6eb291d4a3a350fc11dc5a9d81896211ac9afe2330','12345677'),
  ('cable overhead curl','63f5f4e2035ef95d88df30cf7582278cf00a1635b587748e286cc6885cfab740','12345677'),
  ('cable pulldown bicep curl','f88a23861ca59b74bc8c94ab0a85d7cf6ded54f54f2df2c68c6e72091e8cb9a8','12345677'),
  ('cable reverse curl','587c8008702244de80b81e802aa11b2c0a328d974fd3e921fefcaf0dd4e005a9','12345677'),
  ('cable rope hammer preacher curl','ccad673d9f812ec5be30df40621606943503c69893a22693deee6a9e841201f6','12345677'),
  ('cable rope one arm hammer preacher curl','b1b07e1073d0e9749322325fd51bce79107dec3458c1165f2ab237d859a69135','12345677'),
  ('cable squat row (with rope attachment) heavy','c224959b1211a4b012a48fc978d83dc7dcb71c07c710f4fc9d2c39de32fccd3c','12345677'),
  ('cable squatting curl','f577ee5060e853d936fa73a200c6efa8697b6e2c89a8ba68204df15167390175','12345677'),
  ('cable standing fly','71e007a7aff3eb0b23ebddc55580f12e5babc3e891b61f7cbc560a4376f0b28f','112345677'),
  ('cable standing inner curl','0470098c5d9c6a3e3ece584f4a896180e7f2e16b2002cac49eca51f04c5c4dd0','1234556'),
  ('cable standing twist row (v-bar)','03801c4e5a0239b1e5b7f576ddf5eeaf3a9e3cf893ccdb36e1a2631a0f692522','1123344566'),
  ('cable triceps pushdown (v-bar) (with arm blaster)','1e9a2ddb4e81c6e629687332256f709c3437da40420e7f3487981422036ba070','12345677'),
  ('cable twisting pull','22aedd9465837f7554ab0dd3be12fad143014e79422bfa7bd0ba7e48e8d7a1c1','12345677'),
  ('cable twisting pull with intensified','9d13acf60778a9a8114919d3b117099aa71bace378263beec7474fac91632ac4','12345677'),
  ('cable upper chest crossovers','fb06953d6803762709153e1ed8856989bfe4aaa32dcfb184100e3ecd4058af07','12345677'),
  ('cable upper row','3ca3e2e31140f19f1e8bd36ccf23b43dfa75d790511ef9fe47ec8d109c50178d','12345677'),
  ('chest dip (on dip-pull-up cage)','a22d1986bf8c24e16fd3b67e6d07d0cd45abc07bcbd0ba6bfdb215150ec62106','12345677'),
  ('dumbbell alternate biceps curl (with arm blaster)','ec17e50acf54e7253af9d71e41c33b73f7979d0de80374baf86e17a74a45cb6e','12345677'),
  ('dumbbell burpee','6206d1e0faaa5530455f4e9937f2b41dfd9cf8fcedbfbb3511f61006f77273d9','12345677'),
  ('dumbbell hammer curl with traditional','4368590dc8ad9eb1a097b47935d2a796cc6fa6359d3749b91a188df5c8182b24','12345677'),
  ('dumbbell hammer curls (with arm blaster)','f27df50b08a484a684c01acf4ad845c642ae67298216bf325a7ae5ceab5ef7a1','12345677'),
  ('dumbbell incline biceps curl','a8bfa5c7a9ee8a3c8655d19afa9e33aa342605c38d29980eb17ac80baac5ef9c','12345677'),
  ('dumbbell incline hammer curl','e778c50fb390fe2a94193f77e0815b7a8c5c74b4dc80b50ec295d0778a146ed0','12345677'),
  ('dumbbell one arm snatch','52d3c9f1dcafa8e6208a0c0e337afae1b5eeda70124a4f81169b0162e1e6eea9','12345677'),
  ('dumbbell palm rotational bent over row','852a435cfead2eb612755c70ed72e2c6aadfd6a32d59431cd3a87110b753472d','12345677'),
  ('dumbbell peacher hammer curl','cb0ac78d93b65eef00b0c461db8ef5b668e8ea7b3350280f5441debba3e935f8','12345677'),
  ('dumbbell pullover hip extension on exercise ball','b653b85483c266fb1b13bf31044368f8070b2bec693d6dc54cf018d163d88dfa','12345677'),
  ('dumbbell reverse grip incline bench one arm row','769f5cabd030ea7b4562de3511ee4a76befc252915fa0256727dfd5044480208','11223345555'),
  ('dumbbell seated alternate hammer curl on exercise ball','34e191fcf342de6c0aa498e21e1367c4e8ba1281faa7525a2191219d72d0ee54','12345677'),
  ('dumbbell seated one arm bicep curl on exercise ball with leg raised','4be3753cd2097167cf7c5949773b573d4a0d541911eedb70ce7995684d9179ab','12345677'),
  ('dumbbell standing alternate hammer curl and press','e127f892bee74edc413a8289171a27bd6ba71b43eecfb13328fbf45ce67242c9','11223455677'),
  ('dumbbell twisting bench press','4c11c72612f1e92ea34bb12ae846995a0638c25dff725fff39fb807629c8f49a','12345677'),
  ('exercise ball one leg prone lower body rotation fierce','807419761514e1d6ee4f65899c45ec921095b9bb85633ccf65a7e1396ea0ee46','12345677'),
  ('flexible cable triceps pushdown (v-bar)','68c56b3054de717335cad85898c4e5a6283d67ef1cc9b9474683622760282797','12345677'),
  ('incline twisting sit-up','691d2c4b3c0ba1a9420daa751e65cd8e24edf4477d6829be483b049a52a4e6ce','12345677'),
  ('kettlebell advanced windmill','6b42de147c5000c3c09443ae15ffda9787ca2abfb7ad5e05032f8d33a97ac108','112345677'),
  ('kettlebell bent press','a6caa5b3c806eda6f38f1c63176fbce0ab97821130ee0df230645d422f916576','12345677'),
  ('kettlebell bottoms up clean from the hang position','27e4989f8b1490c0b5850c8771ffca309e7439fbf2ec6bf33338cd07139db44b','12345677'),
  ('kettlebell double jerk','6c01682ea5fe477c6e1df48fb6ab5e156baa5c5728269268096d453a7062d268','12345677'),
  ('kettlebell hang clean','6bd421effe4cf9833b60c906631885d86854db19276b6ee09255e59f614d945a','122345'),
  ('kettlebell one arm jerk','d8e8e28ea0473229639fc37a4dce4eae2055ae761336e7d871865880cd6a4421','12345677'),
  ('kettlebell turkish get up (squat style)','8496e7e9c71e7efe70be83c60415c70f96ec209658323e883e2614022c095f44','112345677'),
  ('lever deadlift','914f2d40162f63860f6cceef99004285f312eecd168e69c99daa09870aa9335a','12345677'),
  ('lever narrow grip seated row','c7a4d7a0b11bb7e1033477322782567080da2d3bc4f94729c0ee6eeaeb491b72','12345677'),
  ('lever narrow grip seated row - strength variation','c261fe94c125058a9435ec1b6f0f785feb8318d7ab57eee8cd26135e905df6a7','12345677'),
  ('lever seated crunch v. 2','83c8b8e2921ecce021d4b60a54d4aca43a7e1603f2c12f98d52b4185ccb7f6a1','123445'),
  ('lever seated row','f3a8cd1b0f6589972f060b4c8eeec2308cffd74a57f977af989219db484b3ab5','12345677'),
  ('pike-to-cobra push-up','a69fe84ff41bf527d23e553fbc7a0f83460c8c2cd901aed196f811cb109ea529','12345677'),
  ('pointed cable palm rotational row','1f18445853e00ac051581ed0cad422e75c04b063c57e044676ad5ebf449fcc0a','12345677'),
  ('power clean','5ef81406f9bd0df68c512ae40356a488a2eae58e08995f217c2d8d61019f50c2','12345677'),
  ('rope climb','f284607c2fad664e30e1f523c783c1a3a273582befdf56f1c3cf50095032ab1c','12345677'),
  ('sled lying squat','64c583137af77262d34c2c39e5a4cbd5232f9924878b756a8b7f4a2ae9471d08','12345677'),
  ('smith behind neck press','5ad4fcb95ea938dd33a8a2612dc6861bfdf73115e06e5d4b96d2b1440107e127','12345677'),
  ('smith front squat (clean grip)','a3e3629243c6040f4906c293ed2060b66987e1db78638cbe7b8cbec07b0ca105','112345677'),
  ('smith full squat','83a62cb9030482ed588eef84843116e2cafc62be054fafd7c34cb559cdc3c23f','112345677'),
  ('smith hack squat','89f79df946b254195a315f621f8be0b43d828f0730615b5a3345c8dadf74d26f','1122345566'),
  ('smith incline reverse-grip press','fdb5e83aa7600c3fe82e3dc26aca26164fc30858f18fa21ba8cccfe19bd4c141','12345677'),
  ('smith low bar squat','882fce024f44e0b734c00546aad4ba399506454d58071d43f51d47656bd27456','11223455677'),
  ('smith machine bicep curl','a302684702a8705d0c2775f062ee645a52dfe61cde1697a78af0f1b709483b55','12345677'),
  ('smith squat','bd9a0d220ea6e1e2471fd72bae27b0c999c2686d9ce38b7e03198a0f2d4787f2','112345677'),
  ('smith standing behind head military press','4ba4db18daa6ee5aab0e46f5edbf51d0810a702efc20a70247b5bfb86f22a6b9','112345677'),
  ('smith toe raise','c36c1045091b1d69451f7e480f3b1e7294cf057b7ad655cd8b61e7478762c0ab','12345677'),
  ('snatch pull','c130575a994d6e659fe1e421584f2748c5d60acd23590699f26652c44ccd7cba','122345677'),
  ('traditional barbell romanian deadlift','efcfd8c47d8aef25e5fa7cc363c2baeef04b61a654a8830d7fbcf44987f78f3e','12345677'),
  ('twin handle parallel grip lat pulldown','dc33e61aafb50958c6c88c68b56ba6665e266dab383f450cf6e551921b54600f','12345677'),
  ('weighted front plank','7e710c220da3f43234827261eec0de819101f7e2ccc366e9b42d9d07c486c41d','12345677'),
  ('weighted seated bicep curl (on stability ball)','c1ba50111fc7922fe1c48b081e17433efc86b9d50c67a4ca1cc198a4e3063d33','123445')
) v(original,fingerprint,frames) JOIN exercises e ON e.canonical_name=v.original
JOIN (SELECT exercise_id,sha256(string_agg(locale||step_order||instruction,'' ORDER BY locale,step_order)) AS digest
      FROM exercise_execution_steps GROUP BY exercise_id) s ON s.exercise_id=e.id AND s.digest=v.fingerprint
WHERE NOT e.archived AND e.seed_key IS NULL AND e.min_age IS NULL
 AND EXISTS (SELECT 1 FROM exercise_source_references r WHERE r.exercise_id=e.id AND r.source_type='dataset')
 AND NOT EXISTS (SELECT 1 FROM audit_events a WHERE a.entity_id=e.id::varchar AND a.entity_type='exercise')
 AND NOT EXISTS (SELECT 1 FROM exercise_media_assets m WHERE m.exercise_id=e.id AND m.media_type IN ('image','illustration') AND m.review_status<>'rejected');
CREATE TEMP TABLE aligned_steps AS
SELECT s.exercise_id,s.locale,
  IF(s.locale='de' AND x.original IN ('cable standing inner curl','kettlebell hang clean','lever seated crunch v. 2','weighted seated bicep curl (on stability ball)'),
     s.step_order,substr(x.frames,s.step_order,1)::INTEGER) AS frame,
  string_agg(s.instruction,' ' ORDER BY s.step_order) AS description
FROM exercise_execution_steps s JOIN sequences x ON s.exercise_id=x.id
WHERE s.locale IN ('de','en') GROUP BY 1,2,3;
DELETE FROM exercise_execution_steps WHERE exercise_id IN (SELECT id FROM sequences) AND locale IN ('de','en');
INSERT INTO exercise_execution_steps (exercise_id,locale,step_order,instruction)
SELECT exercise_id,locale,frame,description FROM aligned_steps WHERE frame>0;
UPDATE exercise_translations t SET instructions=c.description FROM
 (SELECT exercise_id,locale,string_agg(description,' ' ORDER BY frame) AS description FROM aligned_steps
  WHERE frame>0 GROUP BY 1,2) c
WHERE t.exercise_id=c.exercise_id AND t.locale=c.locale AND t.exercise_id IN (SELECT id FROM sequences WHERE original='cable one arm curl');
DROP TABLE aligned_steps;
DROP TABLE sequences;
UPDATE search_index_state SET status='dirty',last_error=NULL;
INSERT INTO schema_migrations(version,name) VALUES (105,'aligned_import_steps');
COMMIT;
