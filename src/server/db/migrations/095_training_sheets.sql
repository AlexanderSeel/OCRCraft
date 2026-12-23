BEGIN TRANSACTION;

-- Optional source metadata. Items remain the authority for order, titles and minutes.
CREATE TABLE IF NOT EXISTS training_sheet_sources (
  session_id UUID PRIMARY KEY,
  source_file VARCHAR UNIQUE NOT NULL,
  source_sha256 VARCHAR NOT NULL,
  session_date DATE NOT NULL,
  starts_at TIME,
  focus VARCHAR NOT NULL,
  equipment VARCHAR NOT NULL,
  review_note VARCHAR NOT NULL
);

-- Parallel stations and timed sequences share one time budget in training_items.
-- No foreign key on the editable item: deletes and replacements invalidate the join.
CREATE TABLE IF NOT EXISTS training_station_cards (
  item_id UUID NOT NULL,
  item_exercise_id UUID,
  position INTEGER NOT NULL,
  exercise_id UUID NOT NULL,
  title VARCHAR NOT NULL,
  purpose VARCHAR NOT NULL,
  instructions VARCHAR NOT NULL,
  equipment VARCHAR NOT NULL,
  safety VARCHAR NOT NULL,
  media_id UUID,
  PRIMARY KEY (item_id, position)
);

INSERT INTO schema_migrations(version,name) VALUES (95,'training_sheets');
COMMIT;
