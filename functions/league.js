"use strict";

const { FieldValue, FieldPath } = require("firebase-admin/firestore");
const { HttpsError } = require("firebase-functions/v2/https");
const { username, ROUNDS, PAGE_SIZE, dayKey, offsetDay, periods, makeChallenge, score, playerKey, alias, view, directoryFeeds } = require("./league-core.cjs");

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
      !["open", "answer", "skip"].includes(input.action) ||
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
      const skipped = input.action === "skip";
      if (session.openedAt === null || (!skipped && !round.choices.includes(input.choice))) {
        throw new HttpsError(
          "failed-precondition",
          "Önce bu turun yayınını aç ve bir ülke seç.",
        );
      }
      const elapsedMs = Math.max(0, ms - session.openedAt);
      const correct = !skipped && input.choice === round.country;
      session.answers.push({
        country: round.country,
        choice: skipped ? "" : input.choice,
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
  async function profile(uid, input = {}) {
    const player = playerKey(uid);
    const ref = db.collection('radioNames').doc(player);
    if (input.action === 'get') return {name:(await ref.get()).get('name') ?? null};
    const name = username(input.name);
    if (input.action !== 'set' || !name) throw new HttpsError('invalid-argument','Geçersiz kullanıcı adı.');
    const key = name.toLocaleLowerCase('tr');
    const keys = db.collection('radioNameKeys');
    return db.runTransaction(async tx => {
      const [old, claimed] = await tx.getAll(ref,keys.doc(key));
      if (claimed.exists && claimed.get('player') !== player)
        throw new HttpsError('already-exists','Bu kullanıcı adı alınmış.');
      if (old.exists && old.get('key') !== key) tx.delete(keys.doc(old.get('key')));
      tx.set(keys.doc(key),{player});
      tx.set(ref,{name,key});
      return {name};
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
    const mine = own.exists ? {...own.data(),id:key,me:true} : null;
    const listed = mine ? [...rows,mine] : rows;
    const ids = [...new Set(listed.map(row=>row.id))];
    if (ids.length) {
      const docs = await db.getAll(...ids.map(id=>db.collection('radioNames').doc(id)));
      const names = new Map(docs.filter(d=>d.exists).map(d=>[d.id,d.get('name')]));
      for (const row of listed) row.name = names.get(row.id) ?? row.name;
    }
    const last = rows.at(-1);
    return {
      periodKey: period,
      rows,
      mine,
      after:
        page.size > PAGE_SIZE ? { points: last.points, id: last.id } : null,
    };
  }
  return { daily, board, profile };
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
