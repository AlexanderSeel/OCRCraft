BEGIN TRANSACTION;
ALTER TABLE training_generation_history ADD COLUMN save_key VARCHAR;
CREATE UNIQUE INDEX idx_training_generation_save_key ON training_generation_history(save_key);
INSERT INTO schema_migrations (version, name) VALUES (93, 'training_save_retries');
COMMIT;
