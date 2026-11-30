CREATE TABLE challenges (day TEXT PRIMARY KEY, rounds TEXT NOT NULL);
CREATE TABLE sessions (
  player TEXT NOT NULL, day TEXT NOT NULL, week TEXT NOT NULL, month TEXT NOT NULL,
  answers TEXT NOT NULL DEFAULT '[]', turn INTEGER NOT NULL DEFAULT 0,
  opened INTEGER, points INTEGER NOT NULL DEFAULT 0, correct INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (player, day)
);
CREATE TABLE profiles (player TEXT PRIMARY KEY, lastDay TEXT NOT NULL, streak INTEGER NOT NULL);
CREATE TABLE scores (
  period TEXT NOT NULL, player TEXT NOT NULL, points INTEGER NOT NULL,
  correct INTEGER NOT NULL, plays INTEGER NOT NULL, PRIMARY KEY (period, player)
);
CREATE INDEX ranking ON scores(period, points DESC, player DESC);
CREATE TRIGGER finish AFTER UPDATE OF turn ON sessions WHEN NEW.turn = 5 AND OLD.turn = 4 BEGIN
  INSERT INTO scores VALUES
    ('d-' || NEW.day, NEW.player, NEW.points, NEW.correct, 1),
    (NEW.week, NEW.player, NEW.points, NEW.correct, 1),
    (NEW.month, NEW.player, NEW.points, NEW.correct, 1)
  ON CONFLICT(period,player) DO UPDATE SET points=points+excluded.points,
    correct=correct+excluded.correct, plays=plays+1;
  INSERT INTO profiles VALUES (NEW.player, NEW.day, 1)
  ON CONFLICT(player) DO UPDATE SET streak=CASE WHEN lastDay=date(NEW.day,'-1 day')
    THEN streak+1 ELSE 1 END, lastDay=NEW.day;
END;
