CREATE TABLE players (
  id TEXT PRIMARY KEY,
  secret_hash TEXT NOT NULL,
  name TEXT NOT NULL,
  -- Set by hand to take a cheater or an offensive name off the board.
  hidden INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL
) STRICT;

-- Every accepted run. The key is the run token's id, so a token counts only once.
CREATE TABLE runs (
  id TEXT PRIMARY KEY,
  player_id TEXT NOT NULL REFERENCES players (id) ON DELETE CASCADE,
  season TEXT NOT NULL,
  score INTEGER NOT NULL,
  seconds INTEGER NOT NULL,
  kills INTEGER NOT NULL,
  input TEXT NOT NULL,
  submitted_at INTEGER NOT NULL
) STRICT;

CREATE INDEX runs_by_player ON runs (player_id);

-- The best run of each player in each season: the board itself.
CREATE TABLE bests (
  season TEXT NOT NULL,
  player_id TEXT NOT NULL REFERENCES players (id) ON DELETE CASCADE,
  score INTEGER NOT NULL,
  seconds INTEGER NOT NULL,
  input TEXT NOT NULL,
  achieved_at INTEGER NOT NULL,
  PRIMARY KEY (season, player_id)
) STRICT, WITHOUT ROWID;

CREATE INDEX bests_by_score ON bests (season, score DESC, achieved_at);
CREATE INDEX bests_by_player ON bests (player_id);
