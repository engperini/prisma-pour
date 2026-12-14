PRAGMA foreign_keys = ON;

CREATE TABLE players (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  name_key TEXT NOT NULL UNIQUE,
  install_hash TEXT NOT NULL UNIQUE,
  created_at INTEGER NOT NULL
);

CREATE TABLE sessions (
  id TEXT PRIMARY KEY,
  player_id INTEGER NOT NULL REFERENCES players(id),
  mode TEXT NOT NULL CHECK(mode IN ('casual', 'desafio')),
  level INTEGER NOT NULL CHECK(level >= 0),
  started_at INTEGER NOT NULL,
  finished_at INTEGER,
  claim_id TEXT UNIQUE
);
CREATE INDEX sessions_active ON sessions(player_id, started_at) WHERE finished_at IS NULL;

CREATE TABLE scores (
  player_id INTEGER NOT NULL REFERENCES players(id),
  mode TEXT NOT NULL CHECK(mode IN ('casual', 'desafio')),
  level INTEGER NOT NULL,
  day TEXT NOT NULL,
  score INTEGER NOT NULL CHECK(score >= 0),
  elapsed_ms INTEGER NOT NULL,
  pours INTEGER NOT NULL,
  undos INTEGER NOT NULL,
  hints INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  PRIMARY KEY (player_id, mode, level, day)
);
CREATE INDEX scores_daily ON scores(mode, day, player_id);
