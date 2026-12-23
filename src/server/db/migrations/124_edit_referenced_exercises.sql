-- DuckDB rewrites a parent row when an indexed column occurs in SET, even
-- when the category and phase have not changed. The rewrite conflicts with
-- references from translations, training items and media. Both columns have
-- few distinct values. Leave these lookups to a scan and keep all constraints.
BEGIN TRANSACTION;
DROP INDEX IF EXISTS exercises_category_idx;
DROP INDEX IF EXISTS exercises_default_phase_idx;
INSERT INTO schema_migrations(version,name) VALUES (124,'edit_referenced_exercises');
COMMIT;
