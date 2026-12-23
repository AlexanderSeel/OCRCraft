-- DuckDB checks incoming foreign keys before child deletes in the same
-- transaction become visible. Updating the indexed updated_by column also
-- replaces the provider row. The repository therefore owns the parent check
-- and deletes assignments and providers in the same transaction.
BEGIN TRANSACTION;

CREATE TABLE ai_provider_assignments_v2 (
  provider_instance_id UUID NOT NULL,
  capability VARCHAR NOT NULL CHECK (capability IN ('training','exercise_draft','image')),
  priority INTEGER NOT NULL DEFAULT 10 CHECK (priority BETWEEN 1 AND 9999),
  enabled BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMP NOT NULL DEFAULT current_timestamp,
  updated_at TIMESTAMP NOT NULL DEFAULT current_timestamp,
  PRIMARY KEY (provider_instance_id, capability)
);

INSERT INTO ai_provider_assignments_v2
SELECT provider_instance_id, capability, priority, enabled, created_at, updated_at
FROM ai_provider_assignments;

DROP TABLE ai_provider_assignments;
ALTER TABLE ai_provider_assignments_v2 RENAME TO ai_provider_assignments;
CREATE INDEX idx_ai_provider_assignments_route
  ON ai_provider_assignments(capability, enabled, priority);

INSERT INTO schema_migrations (version,name) VALUES (92,'ai_provider_assignment_updates');
COMMIT;
