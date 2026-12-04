-- Migration 002: Study workspace extensions (tafsir-linked notes, passage highlights, favorites)
-- Strictly additive; preserves all v1 user data.

ALTER TABLE notes ADD COLUMN source_pack_id TEXT;
ALTER TABLE notes ADD COLUMN tafsir_block_id INTEGER;

CREATE TABLE IF NOT EXISTS passage_highlights (
  id TEXT PRIMARY KEY,
  sura INTEGER NOT NULL,
  ayah INTEGER NOT NULL,
  pack_id TEXT NOT NULL,
  target_type TEXT NOT NULL,
  start_offset INTEGER NOT NULL,
  end_offset INTEGER NOT NULL,
  excerpt TEXT NOT NULL,
  color TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS favorites (
  sura INTEGER NOT NULL,
  ayah INTEGER NOT NULL,
  created_at INTEGER NOT NULL,
  PRIMARY KEY (sura, ayah)
);

CREATE INDEX IF NOT EXISTS idx_passage_highlights_ref
  ON passage_highlights(sura, ayah, pack_id);
CREATE INDEX IF NOT EXISTS idx_favorites_created
  ON favorites(created_at DESC);
