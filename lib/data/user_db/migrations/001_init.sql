-- Migration 001: Initial user.db schema
-- Managed via PRAGMA user_version. Never drop or recreate user.db on upgrade.

CREATE TABLE IF NOT EXISTS settings (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS tracks (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  mode TEXT NOT NULL,
  target_days INTEGER,
  start_sura INTEGER NOT NULL DEFAULT 1,
  start_ayah INTEGER NOT NULL DEFAULT 1,
  current_sura INTEGER NOT NULL DEFAULT 1,
  current_ayah INTEGER NOT NULL DEFAULT 1,
  is_active INTEGER NOT NULL DEFAULT 1,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS reading_progress (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  track_id TEXT NOT NULL REFERENCES tracks(id) ON DELETE CASCADE,
  sura INTEGER NOT NULL,
  ayah INTEGER NOT NULL,
  page INTEGER,
  juz INTEGER,
  completed_at INTEGER NOT NULL,
  UNIQUE(track_id, sura, ayah)
);

CREATE TABLE IF NOT EXISTS notes (
  id TEXT PRIMARY KEY,
  sura INTEGER NOT NULL,
  start_ayah INTEGER NOT NULL,
  end_ayah INTEGER NOT NULL,
  title TEXT,
  body_md TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS tags (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  color TEXT,
  created_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS ayah_tags (
  sura INTEGER NOT NULL,
  ayah INTEGER NOT NULL,
  tag_id TEXT NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
  created_at INTEGER NOT NULL,
  PRIMARY KEY (sura, ayah, tag_id)
);

CREATE TABLE IF NOT EXISTS highlights (
  id TEXT PRIMARY KEY,
  sura INTEGER NOT NULL,
  ayah INTEGER NOT NULL,
  color TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  UNIQUE(sura, ayah)
);

CREATE TABLE IF NOT EXISTS bookmarks (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  sura INTEGER NOT NULL,
  ayah INTEGER NOT NULL,
  note TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS collections (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  description TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS collection_items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  collection_id TEXT NOT NULL REFERENCES collections(id) ON DELETE CASCADE,
  sura INTEGER NOT NULL,
  start_ayah INTEGER NOT NULL,
  end_ayah INTEGER NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0,
  note TEXT,
  created_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  sura INTEGER NOT NULL,
  ayah INTEGER NOT NULL,
  page INTEGER,
  visited_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS stats_daily (
  day TEXT PRIMARY KEY,
  ayahs_read INTEGER NOT NULL DEFAULT 0,
  seconds_spent INTEGER NOT NULL DEFAULT 0,
  notes_created INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS memorization (
  sura INTEGER NOT NULL,
  ayah INTEGER NOT NULL,
  status TEXT NOT NULL DEFAULT 'new',
  ease_factor REAL NOT NULL DEFAULT 2.5,
  interval_days INTEGER NOT NULL DEFAULT 0,
  repetitions INTEGER NOT NULL DEFAULT 0,
  next_review_at INTEGER,
  last_reviewed_at INTEGER,
  updated_at INTEGER NOT NULL,
  PRIMARY KEY (sura, ayah)
);

CREATE TABLE IF NOT EXISTS installed_packs (
  pack_id TEXT PRIMARY KEY,
  type TEXT NOT NULL,
  lang TEXT NOT NULL,
  title TEXT NOT NULL,
  author TEXT,
  version TEXT NOT NULL,
  schema_version INTEGER NOT NULL,
  file_path TEXT NOT NULL,
  size_bytes INTEGER NOT NULL DEFAULT 0,
  sha256 TEXT NOT NULL,
  text_sha256 TEXT,
  license TEXT NOT NULL,
  source TEXT NOT NULL,
  is_enabled INTEGER NOT NULL DEFAULT 1,
  sort_order INTEGER NOT NULL DEFAULT 0,
  installed_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS saved_searches (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  query TEXT NOT NULL,
  filters_json TEXT,
  created_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS recent_searches (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  query TEXT NOT NULL UNIQUE,
  searched_at INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_tracks_active ON tracks(is_active, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_reading_progress_track ON reading_progress(track_id, completed_at DESC);
CREATE INDEX IF NOT EXISTS idx_reading_progress_ref ON reading_progress(sura, ayah);
CREATE INDEX IF NOT EXISTS idx_notes_ref ON notes(sura, start_ayah, end_ayah);
CREATE INDEX IF NOT EXISTS idx_notes_updated ON notes(updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_ayah_tags_tag ON ayah_tags(tag_id);
CREATE INDEX IF NOT EXISTS idx_highlights_ref ON highlights(sura, ayah);
CREATE INDEX IF NOT EXISTS idx_bookmarks_ref ON bookmarks(sura, ayah);
CREATE INDEX IF NOT EXISTS idx_collection_items_col ON collection_items(collection_id, sort_order ASC);
CREATE INDEX IF NOT EXISTS idx_history_visited ON history(visited_at DESC);
CREATE INDEX IF NOT EXISTS idx_memorization_review ON memorization(next_review_at ASC);
CREATE INDEX IF NOT EXISTS idx_installed_packs_type_lang ON installed_packs(type, lang, is_enabled, sort_order ASC);
CREATE INDEX IF NOT EXISTS idx_recent_searches_time ON recent_searches(searched_at DESC);
