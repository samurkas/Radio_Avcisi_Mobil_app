"use strict";

const { randomInt, createHash } = require("node:crypto");
const catalog = require("./stations.json");

const ROUNDS = 5;
const PAGE_SIZE = 30;
const ZONE = "Europe/Istanbul";
const clock = new Intl.DateTimeFormat("sv-SE", {
  timeZone: ZONE,
  year: "numeric",
  month: "2-digit",
  day: "2-digit",
});
function dayKey(ms) {
  return clock.format(new Date(ms));
}
function offsetDay(key, days) {
  const date = new Date(key + "T12:00:00Z");
  date.setUTCDate(date.getUTCDate() + days);
  return date.toISOString().slice(0, 10);
}
function periods(day) {
  const dow = new Date(day + "T12:00:00Z").getUTCDay();
  return {
    day: "d-" + day,
    week: "w-" + offsetDay(day, -((dow + 6) % 7)),
    month: "m-" + day.slice(0, 7),
  };
}
function shuffle(values) {
  const copy = [...values];
  for (let i = copy.length - 1; i > 0; i--) {
    const j = randomInt(i + 1);
    [copy[i], copy[j]] = [copy[j], copy[i]];
  }
  return copy;
}
function makeChallenge() {
  const codes = Object.keys(catalog);
  const regions = [...new Set(codes.map((c) => catalog[c].region))];
  const targets = shuffle(regions)
    .slice(0, ROUNDS)
    .map(
      (region) => shuffle(codes.filter((c) => catalog[c].region === region))[0],
    );
  return targets.map((country) => ({
    country,
    choices: shuffle([
      country,
      ...shuffle(codes.filter((c) => c !== country)).slice(0, 3),
    ]),
  }));
}
function score(correct, elapsedMs) {
  // Connection allowance is identical for all players. Elapsed time comes from the server.
  const used = Math.max(0, Math.min(20000, elapsedMs - 4000));
  return correct ? 600 + Math.round(400 * (1 - used / 20000)) : 0;
}
const playerKey = (uid) => createHash("sha256").update(uid).digest("hex");
const alias = (key) => "Avcı " + key.slice(0, 6).toUpperCase();
function view(day, session, profile) {
  const answers = session?.answers || [];
  const started = session?.openedAt ?? null;
  const activeStreak = [day, offsetDay(day, -1)].includes(profile?.lastDay)
    ? profile.streak
    : 0;
  return {
    day,
    stage:
      answers.length === ROUNDS
        ? "done"
        : started !== null
          ? "live"
          : session
            ? "ready"
            : "idle",
    index: answers.length,
    total: answers.reduce((a, b) => a + b.points, 0),
    correct: answers.filter((a) => a.correct).length,
    streak: activeStreak,
    history: answers,
    openedAt: started,
  };
}
async function directoryFeeds(code) {
  const defaults = catalog[code].urls;
  for (const host of ["de1", "nl1"]) {
    try {
      const url = new URL(
        "https://" +
          host +
          ".api.radio-browser.info/json/stations/bycountrycodeexact/" +
          code,
      );
      url.search = new URLSearchParams({
        hidebroken: "true",
        order: "clickcount",
        reverse: "true",
        limit: "30",
      });
      const res = await fetch(url, {
        headers: { "User-Agent": "RadyoAvcisi/2.0" },
        signal: AbortSignal.timeout(2200),
      });
      if (!res.ok) continue;
      const rows = await res.json();
      const urls = rows
        .filter(
          (r) =>
            r.countrycode === code &&
            Number(r.lastcheckok) === 1 &&
            ["MP3", "AAC", "AAC+", "OGG", "OPUS"].includes(r.codec) &&
            /^https:\/\//i.test(r.url_resolved) &&
            !/\.(m3u8?|pls|asx|xspf)([?#]|$)/i.test(r.url_resolved),
        )
        .map((r) => r.url_resolved);
      if (urls.length) return [...new Set([urls[0], ...shuffle([...new Set(urls.slice(1))]).slice(0, 4), ...defaults])];
    } catch {
      /* Try the other official directory mirror, then the station's own feed. */
    }
  }
  return defaults;
}
function username(value) {
  if (typeof value !== 'string') return null;
  const name = value.trim().normalize('NFC');
  return /^[A-Za-zÇĞİÖŞÜçğıöşü0-9_]{3,20}$/u.test(name) ? name : null;
}
module.exports = { username, ROUNDS, PAGE_SIZE, dayKey, offsetDay, periods, makeChallenge, score, playerKey, alias, view, directoryFeeds };
