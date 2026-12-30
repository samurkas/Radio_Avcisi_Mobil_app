CREATE TABLE IF NOT EXISTS passport_stamps (
  player TEXT NOT NULL,
  country_code TEXT NOT NULL,
  first_discovered_ms INTEGER NOT NULL,
  discover_count INTEGER NOT NULL DEFAULT 1,
  source TEXT NOT NULL DEFAULT 'listen',
  station_name TEXT NOT NULL DEFAULT '',
  PRIMARY KEY (player, country_code)
);

CREATE TABLE IF NOT EXISTS saved_tracks (
  player TEXT NOT NULL,
  track_id TEXT NOT NULL,
  title TEXT NOT NULL,
  station_name TEXT NOT NULL DEFAULT '',
  stream_url TEXT NOT NULL DEFAULT '',
  country_code TEXT NOT NULL DEFAULT '',
  country_name TEXT NOT NULL DEFAULT '',
  captured_at INTEGER NOT NULL,
  PRIMARY KEY (player, track_id)
);

CREATE INDEX IF NOT EXISTS idx_saved_tracks_player_captured
  ON saved_tracks(player, captured_at DESC);
