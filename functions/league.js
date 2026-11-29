"use strict";

const { randomInt, createHash } = require("node:crypto");
const { FieldValue, FieldPath } = require("firebase-admin/firestore");
const { HttpsError } = require("firebase-functions/v2/https");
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
      if (urls.length) return [...new Set([...urls.slice(0, 3), ...defaults])];
    } catch {
      /* Try the other official directory mirror, then the station's own feed. */
    }
  }
  return defaults;
}
function todayGuard(day, expected) {
  if (expected !== day)
    throw new HttpsError(
      "failed-precondition",
      "Yeni günlük seri açıldı. Ana ekrana dön.",
    );
}
function makeLeague(db, { now = Date.now, feeds = directoryFeeds } = {}) {
  async function challenge(day) {
    const ref = db.collection("radioDays").doc(day);
    const doc = await ref.get();
    if (doc.exists) return { ref, rounds: doc.get("rounds") };
    const rounds = await db.runTransaction(async (tx) => {
      const existing = await tx.get(ref);
      if (existing.exists) return existing.get("rounds");
      const fresh = makeChallenge();
      tx.create(ref, { rounds: fresh });
      return fresh;
    });
    return { ref, rounds };
  }
  async function getFeeds(ref, index, country) {
    const feedRef = ref.collection("feeds").doc(String(index));
    // Failed feeds can recover during a day; only the URLs rotate, never the countries or the clock.
    const fresh = (snap) =>
      snap.exists && now() - (snap.get("fetchedAt") || 0) < 600000;
    const cached = await feedRef.get();
    if (fresh(cached)) return cached.get("urls");
    const candidates = await feeds(country);
    return db.runTransaction(async (tx) => {
      const existing = await tx.get(feedRef);
      if (fresh(existing)) return existing.get("urls");
      tx.set(feedRef, { urls: candidates, fetchedAt: now() });
      return candidates;
    });
  }
  async function daily(uid, input = {}) {
    const day = dayKey(now());
    const profileRef = db.collection("radioPlayers").doc(uid);
    const sessionRef = profileRef.collection("sessions").doc(day);
    if (input.action === "status") {
      const [s, p] = await db.getAll(sessionRef, profileRef);
      const nextMidnight = Date.parse(offsetDay(day, 1) + "T00:00:00+03:00");
      return {
        ...view(day, s.data(), p.data()),
        untilRolloverMs: Math.max(1, nextMidnight - now()),
      };
    }
    todayGuard(day, input.day);
    const index = input.index;
    if (
      !["open", "answer"].includes(input.action) ||
      !Number.isInteger(index) ||
      index < 0 ||
      index >= ROUNDS
    ) {
      throw new HttpsError("invalid-argument", "Geçersiz tur.");
    }
    const { ref, rounds } = await challenge(day);
    const round = rounds[index];
    const urls =
      input.action === "open"
        ? await getFeeds(ref, index, round.country)
        : null;
    return db.runTransaction(async (tx) => {
      const [sessionSnap, profileSnap] = await tx.getAll(
        sessionRef,
        profileRef,
      );
      const ms = now();
      todayGuard(dayKey(ms), day);
      const session = sessionSnap.data() || { answers: [], openedAt: null };
      const profile = profileSnap.data() || {};
      // A retry or stale device must see the canonical state and never advance another round.
      if (index !== session.answers.length) return view(day, session, profile);
      if (input.action === "open") {
        if (session.openedAt === null) {
          session.openedAt = ms;
          tx.set(sessionRef, session);
        }
        return {
          ...view(day, session, profile),
          clip: { urls, choices: round.choices },
        };
      }
      if (session.openedAt === null || !round.choices.includes(input.choice)) {
        throw new HttpsError(
          "failed-precondition",
          "Önce bu turun yayınını aç ve bir ülke seç.",
        );
      }
      const elapsedMs = Math.max(0, ms - session.openedAt);
      const correct = input.choice === round.country;
      session.answers.push({
        country: round.country,
        choice: input.choice,
        correct,
        points: score(correct, elapsedMs),
        elapsedMs,
      });
      session.openedAt = null;
      tx.set(sessionRef, session);
      if (session.answers.length === ROUNDS) {
        profile.streak =
          profile.lastDay === offsetDay(day, -1)
            ? (profile.streak || 0) + 1
            : 1;
        profile.lastDay = day;
        tx.set(profileRef, profile, { merge: true });
        const result = view(day, session, profile);
        const key = playerKey(uid);
        for (const period of Object.values(periods(day))) {
          const entry = db
            .collection("radioBoards")
            .doc(period)
            .collection("entries")
            .doc(key);
          tx.set(
            entry,
            {
              name: alias(key),
              points: FieldValue.increment(result.total),
              correct: FieldValue.increment(result.correct),
              plays: FieldValue.increment(1),
            },
            { merge: true },
          );
        }
      }
      return view(day, session, profile);
    });
  }
  async function board(uid, input = {}) {
    if (!["day", "week", "month"].includes(input.period))
      throw new HttpsError("invalid-argument", "Dönem seç.");
    const period = periods(dayKey(now()))[input.period];
    if (input.periodKey && input.periodKey !== period)
      throw new HttpsError(
        "failed-precondition",
        "Sıralama dönemi değişti. Listeyi yenile.",
      );
    const key = playerKey(uid);
    const entries = db
      .collection("radioBoards")
      .doc(period)
      .collection("entries");
    let query = entries
      .orderBy("points", "desc")
      .orderBy(FieldPath.documentId(), "desc");
    if (input.after) {
      const { points, id } = input.after;
      if (
        !Number.isSafeInteger(points) ||
        points < 0 ||
        typeof id !== "string" ||
        !/^[0-9a-f]{64}$/.test(id)
      ) {
        throw new HttpsError("invalid-argument", "Geçersiz sayfa.");
      }
      query = query.startAfter(points, id);
    }
    const [page, own] = await Promise.all([
      query.limit(PAGE_SIZE + 1).get(),
      entries.doc(key).get(),
    ]);
    const rows = page.docs
      .slice(0, PAGE_SIZE)
      .map((d) => ({ ...d.data(), id: d.id, me: d.id === key }));
    const last = rows.at(-1);
    return {
      periodKey: period,
      rows,
      mine: own.exists ? own.data() : null,
      after:
        page.size > PAGE_SIZE ? { points: last.points, id: last.id } : null,
    };
  }
  return { daily, board };
}
module.exports = {
  makeLeague,
  dayKey,
  periods,
  score,
  makeChallenge,
  playerKey,
  view,
};
