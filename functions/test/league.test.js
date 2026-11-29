"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const {
  score,
  periods,
  dayKey,
  makeChallenge,
  makeLeague,
  playerKey,
} = require("../league");
test("İstanbul gece yarısı, pazartesi ve ay sınırı", () => {
  assert.equal(dayKey(Date.parse("2026-11-30T21:00:00Z")), "2026-12-01");
  assert.deepEqual(periods("2027-01-01"), {
    day: "d-2027-01-01",
    week: "w-2026-12-28",
    month: "m-2027-01",
  });
  assert.equal(periods("2026-11-30").week, "w-2026-11-30");
});
test("Hız puanı sınırlı, yanlış sıfır ve beş tur birbirinden farklı", () => {
  assert.deepEqual(
    [0, 4000, 14000, 24000, 999999].map((t) => score(true, t)),
    [1000, 1000, 800, 600, 600],
  );
  assert.equal(score(false, 1), 0);
  const rounds = makeChallenge();
  assert.equal(new Set(rounds.map((r) => r.country)).size, 5);
  const catalog = require("../stations.json");
  assert.equal(new Set(rounds.map((r) => catalog[r.country].region)).size, 5);
  rounds.forEach((r) => {
    assert.equal(new Set(r.choices).size, 4);
    assert.ok(r.choices.includes(r.country));
  });
});
test(
  "İki cihaz, tekrar gönderim, dönemler, sayfalama ve sonraki gün",
  {
    skip: !process.env.FIRESTORE_EMULATOR_HOST,
    timeout: 90000,
  },
  async () => {
    const { initializeApp, deleteApp } = require("firebase-admin/app");
    const { getFirestore } = require("firebase-admin/firestore");
    const app = initializeApp(
      { projectId: "demo-radio" },
      "league-" + process.pid,
    );
    try {
      const db = getFirestore(app);
      let ms = Date.parse("2026-11-30T11:00:00Z");
      const api = makeLeague(db, {
        now: () => ms,
        feeds: async () => ["https://example.test/live"],
      });
      const uid = "test-" + Date.now();
      const day = dayKey(ms);
      for (let index = 0; index < 5; index++) {
        const open = { action: "open", day, index };
        const a = await api.daily(uid, open);
        const b = await api.daily(uid, open);
        assert.deepEqual(a, b);
        assert.equal(a.clip.country, undefined);
        const actual = (await db.doc("radioDays/" + day).get()).get("rounds")[
          index
        ].country;
        const submit = {
          action: "answer",
          day,
          index,
          choice: actual,
          points: 99999999,
          openedAt: 0,
        };
        await assert.rejects(api.daily(uid, { ...submit, choice: "XX" }));
        ms += 14000;
        const [answer, duplicate] = await Promise.all([
          api.daily(uid, submit),
          api.daily(uid, submit),
        ]);
        assert.deepEqual(answer, duplicate);
        assert.equal(answer.history[index].points, 800);
      }
      const done = await api.daily(uid, { action: "open", day, index: 0 });
      assert.equal(done.stage, "done");
      assert.equal(done.streak, 1);
      for (const period of ["day", "week", "month"]) {
        const page = await api.board(uid, { period });
        assert.equal(page.mine.points, 4000);
        assert.equal(page.mine.plays, 1);
        assert.equal(page.mine.correct, 5);
      }
      const batch = db.batch();
      for (let i = 0; i < 34; i++) {
        batch.set(
          db.doc("radioBoards/d-" + day + "/entries/" + playerKey("row" + i)),
          { name: "Test", points: i + 1, correct: 1, plays: 1 },
        );
      }
      await batch.commit();
      const first = await api.board(uid, { period: "day" });
      const second = await api.board(uid, {
        period: "day",
        after: first.after,
        periodKey: first.periodKey,
      });
      assert.equal(first.rows.length, 30);
      assert.ok(second.rows.length >= 5);
      assert.ok(
        second.rows.every((r) => !first.rows.some((s) => s.id === r.id)),
      );
      ms += 86400000;
      await assert.rejects(api.daily(uid, { action: "open", day, index: 0 }));
      const next = await api.daily(uid, { action: "status" });
      assert.equal(next.stage, "idle");
      assert.equal(next.streak, 1);
      assert.equal((await api.board(uid, { period: "day" })).mine, null);
      assert.equal(
        (await api.board(uid, { period: "week" })).mine.points,
        4000,
      );
    } finally {
      await deleteApp(app);
    }
  },
);
