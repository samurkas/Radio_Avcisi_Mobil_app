CREATE TABLE IF NOT EXISTS station_cache (
  country TEXT PRIMARY KEY,
  urls TEXT NOT NULL,
  stations TEXT NOT NULL DEFAULT '[]',
  fetched_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS favorites (
  player TEXT NOT NULL,
  station_uuid TEXT NOT NULL,
  name TEXT NOT NULL,
  stream_url TEXT NOT NULL,
  country_code TEXT NOT NULL DEFAULT '',
  language TEXT NOT NULL DEFAULT '',
  tags TEXT NOT NULL DEFAULT '',
  created_at INTEGER NOT NULL,
  PRIMARY KEY (player, station_uuid)
);

CREATE INDEX IF NOT EXISTS idx_favorites_player_created
  ON favorites(player, created_at DESC);

CREATE TABLE IF NOT EXISTS beta_feedback (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  player TEXT,
  category TEXT NOT NULL,
  message TEXT NOT NULL,
  app_version TEXT NOT NULL DEFAULT '',
  device_info TEXT NOT NULL DEFAULT '',
  created_at INTEGER NOT NULL
);
