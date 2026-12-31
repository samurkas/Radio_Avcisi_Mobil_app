import test from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { readFileSync } from 'node:fs';
import { league } from '../league.mjs';
import { createWorker, createRateLimiter } from '../router.mjs';
import { dayKey, periods, score, makeChallenge, username, catalogSize } from '../core.mjs';
import catalog from '../stations.json' with { type: 'json' };

function createMemoryDb() {
  const sqlite = new DatabaseSync(':memory:');
  sqlite.exec(readFileSync(new URL('../migrations/0001_league.sql', import.meta.url), 'utf8'));
  sqlite.exec(readFileSync(new URL('../migrations/0002_usernames.sql', import.meta.url), 'utf8'));
  sqlite.exec(readFileSync(new URL('../migrations/0003_app_foundation.sql', import.meta.url), 'utf8'));
  sqlite.exec(readFileSync(new URL('../migrations/0004_passport_and_tracks.sql', import.meta.url), 'utf8'));
  const db = {
    prepare(query) {
      const statement = sqlite.prepare(query);
      return {
        bind(...args) {
          return {
            first: async () => statement.get(...args) ?? null,
            all: async () => ({ results: statement.all(...args) }),
            run: async () => statement.run(...args),
          };
        },
      };
    },
    async batch(statements) {
      sqlite.exec('BEGIN');
      try {
        for (const s of statements) await s.run();
        sqlite.exec('COMMIT');
      } catch (e) {
        sqlite.exec('ROLLBACK');
        throw e;
      }
    },
    close: () => sqlite.close(),
  };
  return db;
}

test('Istanbul midnight, Monday week boundary, and month boundary', () => {
  assert.equal(dayKey(Date.parse('2026-11-30T21:00:00Z')), '2026-12-01');
  assert.deepEqual(periods('2027-01-01'), {
    day: 'd-2027-01-01',
    week: 'w-2026-12-28',
    month: 'm-2027-01',
  });
  assert.equal(periods('2026-11-30').week, 'w-2026-11-30');
});

test('Scoring bounds, expanded catalog, 5 unique regions, and region-aware choices', () => {
  assert.deepEqual(
    [0, 4000, 14000, 24000, 999999].map((t) => score(true, t)),
    [1000, 1000, 800, 600, 600],
  );
  assert.equal(score(false, 1), 0);
  assert.ok(catalogSize() >= 50, `Expected 50+ countries, got ${catalogSize()}`);

  const rounds = makeChallenge();
  assert.equal(rounds.length, 5);
  assert.equal(new Set(rounds.map((r) => r.country)).size, 5);
  assert.equal(new Set(rounds.map((r) => catalog[r.country].region)).size, 5);
  for (const r of rounds) {
    assert.equal(new Set(r.choices).size, 4);
    assert.ok(r.choices.includes(r.country));
    const sameRegionCount = r.choices.filter(
      (c) => c !== r.country && catalog[c].region === catalog[r.country].region,
    ).length;
    assert.ok(sameRegionCount >= 1, `Expected at least 1 same-region distractor for ${r.country}`);
  }
});

test('Username validation enforces format and moderation blocklist', () => {
  assert.equal(username('İzmir_35'), 'İzmir_35');
  assert.equal(username('kagan_TR'), 'kagan_TR');
  assert.equal(username('gokhan12'), 'gokhan12');
  assert.equal(username('x'), null);
  assert.equal(username('admin'), null);
  assert.equal(username('ADMIN'), null);
  assert.equal(username('destek_1'), null);
  assert.equal(username('radyo_avcisi'), null);
  assert.equal(username('radio_avcisi'), null);
  assert.equal(username('zonara'), null);
  assert.equal(username('Zonara'), null);
  assert.equal(username('siktir123'), null);
  assert.equal(username('test_amk'), null);
});

test('Two devices, D1 station cache, reveal metadata, rank, username uniqueness, deletion, and feedback', async () => {
  const db = createMemoryDb();
  let time = Date.parse('2026-11-30T12:00:00Z');
  let feedCalls = 0;
  const api = league(db, {
    now: () => time,
    feeds: async (country) => {
      feedCalls++;
      return {
        urls: [`https://example.test/${country}`],
        stations: [
          {
            url: `https://example.test/${country}`,
            name: `Test Radio ${country}`,
            language: 'english',
            state: 'Capital',
            tags: ['news'],
          },
        ],
      };
    },
  });

  const day = (await api.daily('a', { action: 'status' })).day;
  const int64 = (n) => ({ '@type': 'type.googleapis.com/google.protobuf.Int64Value', value: String(n) });
  const uint64 = (n) => ({ '@type': 'type.googleapis.com/google.protobuf.UInt64Value', value: String(n) });
  for (const index of ['0', int64('bad'), int64('9007199254740992'), uint64(-1), int64(5)]) {
    await assert.rejects(api.daily('a', { action: 'open', day, index }), { code: 'INVALID_ARGUMENT' });
  }

  for (let index = 0; index < 5; index++) {
    const open = { action: 'open', day, index: index === 0 ? int64(index) : index };
    const first = await api.daily('a', open);
    assert.equal(first.clip.stations, undefined); // No pre-guess metadata leak
    time += 1000;
    assert.equal((await api.daily('a', open)).openedAt, first.openedAt);
    const actualCountry = first.clip.urls[0].split('/').pop();
    const answer = { action: 'answer', day, index: uint64(index), choice: actualCountry };
    const [res] = await Promise.all([api.daily('a', answer), api.daily('a', answer)]);
    if (res.revealStations) {
      assert.equal(res.revealStations[0].name, `Test Radio ${actualCountry}`);
    }
  }
  assert.equal(feedCalls, 5);

  const state = await api.daily('a', { action: 'status' });
  assert.equal(state.total, 5000);
  assert.equal(state.streak, 1);

  // Player B plays the same day: station_cache must serve all 5 rounds without calling feeds again!
  for (let index = 0; index < 5; index++) {
    const opened = await api.daily('b', { action: 'open', day, index });
    const actualCountry = opened.clip.urls[0].split('/').pop();
    const action = index === 2 ? 'skip' : 'answer';
    const input = { action, day, index, choice: actualCountry };
    const result = await api.daily('b', input);
    assert.equal(result.index, index + 1);
    if (action === 'skip') {
      assert.equal(result.history[index].choice, '');
      assert.equal(result.history[index].correct, false);
    }
  }
  assert.equal(feedCalls, 5, 'Expected D1 station_cache to serve player B');

  // Player C scores 3000 (2 skips)
  for (let index = 0; index < 5; index++) {
    const opened = await api.daily('c', { action: 'open', day, index });
    const actualCountry = opened.clip.urls[0].split('/').pop();
    const action = index < 2 ? 'skip' : 'answer';
    await api.daily('c', { action, day, index, choice: actualCountry });
  }

  // Exact rank check
  assert.equal((await api.board('a', { period: 'day' })).mine.rank, 1);
  assert.equal((await api.board('b', { period: 'day' })).mine.rank, 2);
  assert.equal((await api.board('c', { period: 'day' })).mine.rank, 3);

  // Pagination with protobuf Int64
  const { rows } = await api.board('a', { period: 'day' });
  const after = { points: int64(rows[0].points), id: rows[0].id };
  const page2 = await api.board('a', { period: 'day', after });
  assert.equal(page2.rows.length, 2);

  // Usernames
  assert.equal((await api.profile('a', { action: 'get' })).name, null);
  await api.profile('a', { action: 'set', name: 'İzmir35' });
  await assert.rejects(api.profile('b', { action: 'set', name: 'izmir35' }), { code: 'ALREADY_EXISTS' });
  await assert.rejects(api.profile('b', { action: 'set', name: 'admin' }), { code: 'INVALID_ARGUMENT' });
  await api.profile('a', { action: 'set', name: 'Radyo_78' });
  await api.profile('b', { action: 'set', name: 'izmir35' });

  // Feedback (guest and signed-in)
  await assert.rejects(api.feedback(null, { category: 'invalid', message: 'hello world' }), {
    code: 'INVALID_ARGUMENT',
  });
  await assert.rejects(api.feedback(null, { category: 'bug', message: 'no' }), {
    code: 'INVALID_ARGUMENT',
  });
  assert.deepEqual(
    await api.feedback('a', { category: 'bug', message: 'Bir istasyon geç açılıyor.', appVersion: '2.1.0' }),
    { ok: true },
  );
  assert.deepEqual(
    await api.feedback(null, { category: 'suggestion', message: 'Gece modu harika olmuş.' }),
    { ok: true },
  );

  // Favorites (add, list, validation, remove, wiped on account delete)
  await assert.rejects(
    api.favorites('a', {
      action: 'add',
      stationUuid: 'bad-http',
      name: 'HTTP Radio',
      streamUrl: 'http://example.test/insecure.mp3',
    }),
    { code: 'INVALID_ARGUMENT' },
  );
  assert.deepEqual(
    await api.favorites('a', {
      action: 'add',
      stationUuid: 'fip-fr',
      name: 'FIP',
      streamUrl: 'https://icecast.radiofrance.fr/fip-midfi.mp3',
      countryCode: 'FR',
      language: 'french',
      tags: 'jazz,culture',
    }),
    { saved: true },
  );
  assert.deepEqual(
    await api.favorites('a', {
      action: 'add',
      stationUuid: 'dlf-de',
      name: 'Deutschlandfunk',
      streamUrl: 'https://st01.sslstream.dlf.de/dlf/01/128/mp3/stream.mp3',
      countryCode: 'DE',
    }),
    { saved: true },
  );
  const favList1 = await api.favorites('a', { action: 'list' });
  assert.equal(favList1.items.length, 2);
  assert.deepEqual(await api.favorites('a', { action: 'remove', stationUuid: 'dlf-de' }), { removed: true });
  const favList2 = await api.favorites('a', { action: 'list' });
  assert.equal(favList2.items.length, 1);
  assert.equal(favList2.items[0].stationUuid, 'fip-fr');

  // Passport stamps (upsert batch, conflict merge MIN firstDiscoveredMs / MAX discoverCount, validation)
  await assert.rejects(
    api.passport('a', { action: 'upsert', countryCode: 'FRA', source: 'listen' }),
    { code: 'INVALID_ARGUMENT' },
  );
  await assert.rejects(
    api.passport('a', { action: 'upsert', countryCode: 'FR', source: 'invalid' }),
    { code: 'INVALID_ARGUMENT' },
  );
  assert.deepEqual(
    await api.passport('a', {
      action: 'upsert',
      stamps: [
        {
          countryCode: 'FR',
          source: 'listen',
          firstDiscoveredMs: 2000,
          discoverCount: 2,
          stationName: 'FIP',
        },
        {
          countryCode: 'JP',
          source: 'challenge',
          firstDiscoveredMs: 3000,
          discoverCount: 1,
          stationName: 'Retroko Tokyo',
        },
      ],
    }),
    { saved: 2 },
  );
  await api.passport('a', {
    action: 'upsert',
    stamps: [
      {
        countryCode: 'fr',
        source: 'challenge',
        firstDiscoveredMs: 1000,
        discoverCount: 1,
        stationName: '',
      },
      {
        countryCode: 'FR',
        source: 'listen',
        firstDiscoveredMs: 5000,
        discoverCount: 4,
        stationName: 'France Inter',
      },
    ],
  });
  const stampsA = (await api.passport('a', { action: 'list' })).items;
  assert.equal(stampsA.length, 2);
  const frStamp = stampsA.find((s) => s.countryCode === 'FR');
  assert.equal(frStamp.firstDiscoveredMs, 1000);
  assert.equal(frStamp.discoverCount, 4);
  assert.equal(frStamp.source, 'challenge');
  assert.equal(frStamp.stationName, 'France Inter');

  // Saved tracks (add, list, validation, remove)
  await assert.rejects(
    api.tracks('a', {
      action: 'add',
      trackId: 'tr-http',
      title: 'Artist - Song',
      streamUrl: 'http://example.test/insecure.mp3',
    }),
    { code: 'INVALID_ARGUMENT' },
  );
  assert.deepEqual(
    await api.tracks('a', {
      action: 'add',
      trackId: 'tr-1',
      title: 'Miles Davis - So What',
      stationName: 'FIP',
      streamUrl: 'https://icecast.radiofrance.fr/fip-midfi.mp3',
      countryCode: 'FR',
      countryName: 'Fransa',
      capturedAt: 10000,
    }),
    { saved: true },
  );
  assert.deepEqual(
    await api.tracks('a', {
      action: 'add',
      trackId: 'tr-2',
      title: 'Nujabes - Feather',
      stationName: 'Retroko Tokyo',
      streamUrl: '',
      countryCode: 'JP',
      countryName: 'Japonya',
      capturedAt: 20000,
    }),
    { saved: true },
  );
  const trackList1 = (await api.tracks('a', { action: 'list' })).items;
  assert.equal(trackList1.length, 2);
  assert.equal(trackList1[0].trackId, 'tr-2');
  assert.deepEqual(await api.tracks('a', { action: 'remove', trackId: 'tr-2' }), { removed: true });
  assert.equal((await api.tracks('a', { action: 'list' })).items.length, 1);

  // Account deletion wipes player data, favorites, passport stamps, saved tracks, and anonymizes feedback
  assert.deepEqual(await api.account('a', { action: 'delete' }), { deleted: true });
  assert.equal((await api.profile('a', { action: 'get' })).name, null);
  assert.equal((await api.favorites('a', { action: 'list' })).items.length, 0);
  assert.equal((await api.passport('a', { action: 'list' })).items.length, 0);
  assert.equal((await api.tracks('a', { action: 'list' })).items.length, 0);
  assert.equal((await api.board('a', { period: 'day' })).mine, null);
  assert.equal((await api.board('b', { period: 'day' })).mine.rank, 1);
  assert.equal((await api.daily('a', { action: 'status' })).stage, 'idle');

  const fbRow = await db.prepare('SELECT player, category FROM beta_feedback WHERE category=?').bind('bug').first();
  assert.equal(fbRow.player, null);

  // Rollover
  time += 86400000;
  assert.equal((await api.board('b', { period: 'day' })).rows.length, 0);
  assert.equal((await api.board('b', { period: 'week' })).mine.points, 4000);
  db.close();
});

test('HTTP router serves legal pages, supports both envelope styles, and enforces rate limit', async () => {
  const db = createMemoryDb();
  const now = () => Date.parse('2026-11-30T12:00:00Z');
  const worker = createWorker({
    privacyHtml: '<h1>Gizlilik Politikası</h1>',
    termsHtml: '<h1>Kullanım Koşulları</h1>',
    deleteAccountHtml: '<h1>Hesap ve Veri Silme</h1>',
    verifyToken: async (token) => (token === 'valid' ? 'user-1' : null),
    now,
    rateLimiter: createRateLimiter(),
  });
  const env = { DB: db, FIREBASE_PROJECT_ID: 'radio-master-4d4f2' };

  for (const [path, marker] of [
    ['/gizlilik', '<h1>Gizlilik Politikası</h1>'],
    ['/kullanim-kosullari', '<h1>Kullanım Koşulları</h1>'],
    ['/hesap-sil', '<h1>Hesap ve Veri Silme</h1>'],
  ]) {
    const res = await worker.fetch(new Request('https://worker.test' + path), env);
    assert.equal(res.status, 200);
    assert.ok((await res.text()).includes(marker));
  }

  // Plain JSON body (no Firebase Callable envelope)
  const plainRes = await worker.fetch(
    new Request('https://worker.test/radioProfile', {
      method: 'POST',
      headers: { Authorization: 'Bearer valid', 'Content-Type': 'application/json' },
      body: JSON.stringify({ action: 'get' }),
    }),
    env,
  );
  assert.equal(plainRes.status, 200);
  assert.deepEqual(await plainRes.json(), { data: { name: null } });

  // Authenticated favorites route
  const favAddRes = await worker.fetch(
    new Request('https://worker.test/radioFavorites', {
      method: 'POST',
      headers: { Authorization: 'Bearer valid', 'Content-Type': 'application/json' },
      body: JSON.stringify({
        action: 'add',
        stationUuid: 'fip-1',
        name: 'FIP',
        streamUrl: 'https://icecast.radiofrance.fr/fip-midfi.mp3',
        countryCode: 'FR',
      }),
    }),
    env,
  );
  assert.equal(favAddRes.status, 200);
  assert.deepEqual(await favAddRes.json(), { data: { saved: true } });

  const favListRes = await worker.fetch(
    new Request('https://worker.test/radioFavorites', {
      method: 'POST',
      headers: { Authorization: 'Bearer valid', 'Content-Type': 'application/json' },
      body: JSON.stringify({ action: 'list' }),
    }),
    env,
  );
  assert.equal(favListRes.status, 200);
  assert.equal((await favListRes.json()).data.items.length, 1);

  // Authenticated passport route
  const passportUpsertRes = await worker.fetch(
    new Request('https://worker.test/radioPassport', {
      method: 'POST',
      headers: { Authorization: 'Bearer valid', 'Content-Type': 'application/json' },
      body: JSON.stringify({
        stamps: [
          { countryCode: 'FR', source: 'listen', firstDiscoveredMs: 1234, discoverCount: 1, stationName: 'FIP' },
        ],
      }),
    }),
    env,
  );
  // Missing action should return 400 INVALID_ARGUMENT
  assert.equal(passportUpsertRes.status, 400);

  const passportOkRes = await worker.fetch(
    new Request('https://worker.test/radioPassport', {
      method: 'POST',
      headers: { Authorization: 'Bearer valid', 'Content-Type': 'application/json' },
      body: JSON.stringify({
        action: 'upsert',
        stamps: [
          { countryCode: 'FR', source: 'listen', firstDiscoveredMs: 1234, discoverCount: 1, stationName: 'FIP' },
        ],
      }),
    }),
    env,
  );
  assert.equal(passportOkRes.status, 200);
  assert.deepEqual(await passportOkRes.json(), { data: { saved: 1 } });

  const passportListRes = await worker.fetch(
    new Request('https://worker.test/radioPassport', {
      method: 'POST',
      headers: { Authorization: 'Bearer valid', 'Content-Type': 'application/json' },
      body: JSON.stringify({ action: 'list' }),
    }),
    env,
  );
  assert.equal(passportListRes.status, 200);
  assert.equal((await passportListRes.json()).data.items.length, 1);

  // Authenticated tracks route
  const trackAddRes = await worker.fetch(
    new Request('https://worker.test/radioTracks', {
      method: 'POST',
      headers: { Authorization: 'Bearer valid', 'Content-Type': 'application/json' },
      body: JSON.stringify({
        data: {
          action: 'add',
          trackId: 'tk-1',
          title: 'Daft Punk - Voyager',
          stationName: 'FIP',
          streamUrl: 'https://icecast.radiofrance.fr/fip-midfi.mp3',
          countryCode: 'FR',
          countryName: 'France',
          capturedAt: 5555,
        },
      }),
    }),
    env,
  );
  assert.equal(trackAddRes.status, 200);
  assert.deepEqual(await trackAddRes.json(), { data: { saved: true } });

  const trackListRes = await worker.fetch(
    new Request('https://worker.test/radioTracks', {
      method: 'POST',
      headers: { Authorization: 'Bearer valid', 'Content-Type': 'application/json' },
      body: JSON.stringify({ action: 'list' }),
    }),
    env,
  );
  assert.equal(trackListRes.status, 200);
  assert.equal((await trackListRes.json()).data.items.length, 1);

  // Unauthenticated guest feedback allowed
  const fbRes = await worker.fetch(
    new Request('https://worker.test/radioFeedback', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ data: { category: 'suggestion', message: 'Çok güzel uygulama!' } }),
    }),
    env,
  );
  assert.equal(fbRes.status, 200);

  // Rate limit returns 429 RESOURCE_EXHAUSTED
  const tightWorker = createWorker({
    privacyHtml: '',
    termsHtml: '',
    deleteAccountHtml: '',
    verifyToken: async () => 'user-1',
    now,
    rateLimiter: () => false,
  });
  const rlRes = await tightWorker.fetch(
    new Request('https://worker.test/radioDaily', {
      method: 'POST',
      headers: { Authorization: 'Bearer valid', 'Content-Type': 'application/json' },
      body: JSON.stringify({ action: 'status' }),
    }),
    env,
  );
  assert.equal(rlRes.status, 429);
  assert.equal((await rlRes.json()).error.status, 'RESOURCE_EXHAUSTED');

  db.close();
});
