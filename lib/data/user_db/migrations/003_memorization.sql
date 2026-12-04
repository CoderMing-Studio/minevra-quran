-- Migration 003: Silent memorization Leitner boxes, repetition targets, and daily tracking
-- Strictly additive; preserves all v1 and v2 user data.

ALTER TABLE memorization ADD COLUMN box INTEGER NOT NULL DEFAULT 1;
ALTER TABLE memorization ADD COLUMN target_repetitions INTEGER NOT NULL DEFAULT 5;
ALTER TABLE memorization ADD COLUMN completed_repetitions INTEGER NOT NULL DEFAULT 0;

CREATE TABLE IF NOT EXISTS memorization_daily (
  day TEXT PRIMARY KEY,
  ayahs_reviewed INTEGER NOT NULL DEFAULT 0,
  ayahs_memorized INTEGER NOT NULL DEFAULT 0,
  repetitions_done INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_memorization_status
  ON memorization(status, next_review_at ASC);
