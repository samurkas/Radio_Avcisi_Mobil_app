import {
  ROUNDS,
  PAGE_SIZE,
  CACHE_TTL_MS,
  dayKey,
  offsetDay,
  periods,
  makeChallenge,
  score,
  playerKey,
  alias,
  view,
  directoryFeeds,
  username as validateUsername,
} from './core.mjs';

export class LeagueError extends Error {
  constructor(code, message) {
    super(message);
    this.code = code;
  }
}

function requireInput(valid, message = 'Geçersiz istek.') {
  if (!valid) throw new LeagueError('INVALID_ARGUMENT', message);
}

// Firebase callable clients can send a 64-bit integer as a typed JSON object.
function nonnegativeInteger(raw) {
  let value = raw;
  if (raw && typeof raw === 'object') {
    const type = raw['@type'];
    requireInput(
      type === 'type.googleapis.com/google.protobuf.Int64Value' ||
        type === 'type.googleapis.com/google.protobuf.UInt64Value',
    );
    requireInput(typeof raw.value === 'string' && /^(0|[1-9][0-9]*)$/.test(raw.value));
    value = Number(raw.value);
  }
  requireInput(Number.isSafeInteger(value) && value >= 0);
  return value;
}

function checkDay(expected, ms) {
  if (expected !== dayKey(ms)) {
    throw new LeagueError('FAILED_PRECONDITION', 'Yeni günlük seri açıldı.');
  }
}

function normalizeFeedResult(raw) {
  if (Array.isArray(raw)) {
    const urls = raw.filter((u) => typeof u === 'string' && u.length > 0);
    return {
      urls,
      stations: urls.map((url) => ({ url, name: '', language: '', state: '', tags: [] })),
    };
  }
  const urls = Array.isArray(raw?.urls) ? raw.urls.filter((u) => typeof u === 'string' && u.length > 0) : [];
  const stations = Array.isArray(raw?.stations)
    ? raw.stations
    : urls.map((url) => ({ url, name: '', language: '', state: '', tags: [] }));
  return { urls, stations };
}

const FEEDBACK_CATEGORIES = new Set(['bug', 'broken_stream', 'suggestion', 'other']);

export function league(db, { now = Date.now, feeds = directoryFeeds } = {}) {
  const sql = (query, ...values) => db.prepare(query).bind(...values);

  async function state(player, day) {
    const session = await sql('SELECT answers, opened FROM sessions WHERE player=? AND day=?', player, day).first();
    const profile = await sql('SELECT lastDay, streak FROM profiles WHERE player=?', player).first();
    return {
      ...view(day, session && { answers: JSON.parse(session.answers), openedAt: session.opened }, profile),
      untilRolloverMs: Math.max(1, Date.parse(offsetDay(day, 1) + 'T00:00:00+03:00') - now()),
    };
  }

  async function getCachedFeeds(country) {
    const cached = await sql(
      'SELECT urls, stations, fetched_at FROM station_cache WHERE country=?',
      country,
    ).first();
    if (cached && now() - Number(cached.fetched_at) < CACHE_TTL_MS) {
      return {
        urls: JSON.parse(cached.urls),
        stations: JSON.parse(cached.stations || '[]'),
      };
    }
    const fresh = normalizeFeedResult(await feeds(country));
    if (fresh.urls.length > 0) {
      await sql(
        `INSERT INTO station_cache(country, urls, stations, fetched_at) VALUES (?,?,?,?)
         ON CONFLICT(country) DO UPDATE SET urls=excluded.urls, stations=excluded.stations, fetched_at=excluded.fetched_at`,
        country,
        JSON.stringify(fresh.urls),
        JSON.stringify(fresh.stations),
        now(),
      ).run();
    }
    return fresh;
  }

  async function daily(uid, input) {
    const player = playerKey(uid);
    const day = dayKey(now());
    if (input.action === 'status') return state(player, day);
    checkDay(input.day, now());
    const i = nonnegativeInteger(input.index);
    requireInput(['open', 'answer', 'skip'].includes(input.action) && i < ROUNDS);
    let current = await state(player, day);
    if (current.index !== i) return current;
    let challenge = await sql('SELECT rounds FROM challenges WHERE day=?', day).first();
    if (!challenge) {
      await sql('INSERT OR IGNORE INTO challenges VALUES (?,?)', day, JSON.stringify(makeChallenge())).run();
      challenge = await sql('SELECT rounds FROM challenges WHERE day=?', day).first();
    }
    const round = JSON.parse(challenge.rounds)[i];
    if (input.action === 'open') {
      const feedData = await getCachedFeeds(round.country);
      checkDay(day, now());
      const { week, month } = periods(day);
      await db.batch([
        sql('INSERT OR IGNORE INTO sessions(player, day, week, month) VALUES (?,?,?,?)', player, day, week, month),
        sql('UPDATE sessions SET opened=? WHERE player=? AND day=? AND turn=? AND opened IS NULL', now(), player, day, i),
      ]);
      current = await state(player, day);
      return current.index === i ? { ...current, clip: { urls: feedData.urls, choices: round.choices } } : current;
    }
    const skipped = input.action === 'skip';
    requireInput(skipped || round.choices.includes(input.choice));
    if (current.openedAt == null) throw new LeagueError('FAILED_PRECONDITION', 'Önce turu başlat.');
    const ms = now();
    checkDay(day, ms);
    const correct = !skipped && round.country === input.choice;
    const elapsedMs = Math.max(0, ms - current.openedAt);
    const points = score(correct, elapsedMs);
    const answer = { country: round.country, choice: skipped ? '' : input.choice, correct, elapsedMs, points };
    await sql(
      `UPDATE sessions SET answers=json_insert(answers,'$[#]',json(?)), turn=turn+1,
       opened=NULL, points=points+?, correct=correct+? WHERE player=? AND day=? AND turn=? AND opened=?`,
      JSON.stringify(answer),
      points,
      Number(correct),
      player,
      day,
      i,
      current.openedAt,
    ).run();
    const next = await state(player, day);
    const cached = await sql('SELECT stations FROM station_cache WHERE country=?', round.country).first();
    const revealStations = cached?.stations ? JSON.parse(cached.stations) : [];
    return { ...next, revealStations };
  }

  async function profile(uid, input) {
    const player = playerKey(uid);
    if (input.action === 'get') {
      const row = await sql('SELECT name FROM usernames WHERE player=?', player).first();
      return { name: row?.name ?? null };
    }
    requireInput(input.action === 'set');
    const name = validateUsername(input.name);
    requireInput(name !== null, 'Bu kullanıcı adı geçersiz veya kullanılamaz.');
    const key = name.toLocaleLowerCase('tr');
    const saved = await sql(
      `INSERT INTO usernames(player,name,name_key)
       SELECT ?,?,? WHERE NOT EXISTS (SELECT 1 FROM usernames WHERE name_key=? AND player<>?)
       ON CONFLICT(player) DO UPDATE SET name=excluded.name,name_key=excluded.name_key RETURNING name`,
      player,
      name,
      key,
      key,
      player,
    ).first();
    if (!saved) throw new LeagueError('ALREADY_EXISTS', 'Bu kullanıcı adı alınmış.');
    return saved;
  }

  async function board(uid, input) {
    requireInput(['day', 'week', 'month'].includes(input.period));
    const periodKey = periods(dayKey(now()))[input.period];
    const player = playerKey(uid);
    if (input.periodKey && input.periodKey !== periodKey) {
      throw new LeagueError('FAILED_PRECONDITION', 'Sıralamayı yenile.');
    }
    let filter = '';
    const args = [periodKey];
    if (input.after != null) {
      const { id } = input.after;
      const points = nonnegativeInteger(input.after.points);
      requireInput(typeof id === 'string' && /^[a-f0-9]{64}$/.test(id));
      filter = ' AND (points,player)<(?,?)';
      args.push(points, id);
    }
    const select =
      'SELECT player AS id, name, points, correct, plays FROM scores LEFT JOIN usernames USING(player) WHERE period=?';
    const { results } = await sql(
      select + filter + ' ORDER BY points DESC,player DESC LIMIT ?',
      ...args,
      PAGE_SIZE + 1,
    ).all();
    const own = await sql(select + ' AND player=?', periodKey, player).first();
    let mineRank = null;
    if (own) {
      const rankRow = await sql(
        'SELECT COUNT(*) + 1 AS rank FROM scores WHERE period=? AND (points > ? OR (points = ? AND player > ?))',
        periodKey,
        own.points,
        own.points,
        player,
      ).first();
      mineRank = Number(rankRow?.rank ?? 1);
    }
    const row = (r, extra = {}) => ({ ...r, name: r.name ?? alias(r.id), me: r.id === player, ...extra });
    const rows = results.slice(0, PAGE_SIZE).map((r) => row(r));
    const last = rows.at(-1);
    return {
      periodKey,
      rows,
      mine: own ? row(own, { rank: mineRank }) : null,
      after: results.length > PAGE_SIZE ? { id: last.id, points: last.points } : null,
    };
  }

  async function account(uid, input) {
    requireInput(input.action === 'delete');
    const player = playerKey(uid);
    await db.batch([
      sql('DELETE FROM sessions WHERE player=?', player),
      sql('DELETE FROM profiles WHERE player=?', player),
      sql('DELETE FROM scores WHERE player=?', player),
      sql('DELETE FROM usernames WHERE player=?', player),
      sql('DELETE FROM favorites WHERE player=?', player),
      sql('DELETE FROM passport_stamps WHERE player=?', player),
      sql('DELETE FROM saved_tracks WHERE player=?', player),
      sql('UPDATE beta_feedback SET player=NULL WHERE player=?', player),
    ]);
    return { deleted: true };
  }

  async function feedback(uidOrNull, input) {
    const category = typeof input.category === 'string' ? input.category.trim() : '';
    const message = typeof input.message === 'string' ? input.message.trim() : '';
    const appVersion = typeof input.appVersion === 'string' ? input.appVersion.trim().slice(0, 40) : '';
    const deviceInfo = typeof input.deviceInfo === 'string' ? input.deviceInfo.trim().slice(0, 160) : '';
    requireInput(FEEDBACK_CATEGORIES.has(category), 'Geçersiz geri bildirim kategorisi.');
    requireInput(message.length >= 5 && message.length <= 1000, 'Mesaj 5–1000 karakter arasında olmalı.');
    const player = uidOrNull ? playerKey(uidOrNull) : null;
    await sql(
      'INSERT INTO beta_feedback(player, category, message, app_version, device_info, created_at) VALUES (?,?,?,?,?,?)',
      player,
      category,
      message,
      appVersion,
      deviceInfo,
      now(),
    ).run();
    return { ok: true };
  }

  async function favorites(uid, input) {
    const player = playerKey(uid);
    if (input.action === 'list') {
      const { results } = await sql(
        `SELECT station_uuid AS stationUuid, name, stream_url AS streamUrl,
                country_code AS countryCode, language, tags, created_at AS createdAt
         FROM favorites WHERE player=? ORDER BY created_at DESC LIMIT 200`,
        player,
      ).all();
      return { items: results };
    }
    const stationUuid = typeof input.stationUuid === 'string' ? input.stationUuid.trim() : '';
    requireInput(stationUuid.length >= 1 && stationUuid.length <= 128, 'Geçersiz istasyon kimliği.');
    if (input.action === 'remove') {
      await sql('DELETE FROM favorites WHERE player=? AND station_uuid=?', player, stationUuid).run();
      return { removed: true };
    }
    requireInput(input.action === 'add');
    const name = typeof input.name === 'string' ? input.name.trim() : '';
    const streamUrl = typeof input.streamUrl === 'string' ? input.streamUrl.trim() : '';
    const countryCode = typeof input.countryCode === 'string' ? input.countryCode.trim().toUpperCase().slice(0, 8) : '';
    const language = typeof input.language === 'string' ? input.language.trim().slice(0, 64) : '';
    const tags = typeof input.tags === 'string' ? input.tags.trim().slice(0, 200) : '';
    requireInput(name.length >= 1 && name.length <= 160, 'Geçersiz istasyon adı.');
    requireInput(/^https:\/\//i.test(streamUrl) && streamUrl.length <= 512, 'Yalnızca HTTPS yayın adresi kaydedilebilir.');
    await sql(
      `INSERT INTO favorites(player, station_uuid, name, stream_url, country_code, language, tags, created_at)
       VALUES (?,?,?,?,?,?,?,?)
       ON CONFLICT(player, station_uuid) DO UPDATE SET
         name=excluded.name, stream_url=excluded.stream_url,
         country_code=excluded.country_code, language=excluded.language, tags=excluded.tags`,
      player,
      stationUuid,
      name,
      streamUrl,
      countryCode,
      language,
      tags,
      now(),
    ).run();
    return { saved: true };
  }

  async function passport(uid, input) {
    const player = playerKey(uid);
    if (input.action === 'list') {
      const { results } = await sql(
        `SELECT country_code AS countryCode, first_discovered_ms AS firstDiscoveredMs,
                discover_count AS discoverCount, source, station_name AS stationName
         FROM passport_stamps WHERE player=? ORDER BY first_discovered_ms DESC LIMIT 250`,
        player,
      ).all();
      return { items: results };
    }
    requireInput(input.action === 'upsert');
    const rawList = input.stamps !== undefined ? input.stamps : [input];
    requireInput(Array.isArray(rawList) && rawList.length >= 1 && rawList.length <= 100, 'Geçersiz pasaport damgası listesi.');

    const statements = [];
    for (const raw of rawList) {
      requireInput(raw && typeof raw === 'object' && !Array.isArray(raw));
      const countryCode = typeof raw.countryCode === 'string' ? raw.countryCode.trim().toUpperCase() : '';
      requireInput(/^[A-Z]{2}$/.test(countryCode), 'Geçersiz ülke kodu.');
      const source = raw.source === 'challenge' ? 'challenge' : raw.source === 'listen' ? 'listen' : '';
      requireInput(source !== '', 'Geçersiz keşif kaynağı.');
      const firstDiscoveredMs = raw.firstDiscoveredMs == null ? now() : nonnegativeInteger(raw.firstDiscoveredMs);
      const discoverCount = raw.discoverCount == null ? 1 : nonnegativeInteger(raw.discoverCount);
      requireInput(discoverCount >= 1 && discoverCount <= 100000, 'Geçersiz keşif sayısı.');
      const stationName = typeof raw.stationName === 'string' ? raw.stationName.trim().slice(0, 160) : '';
      statements.push(
        sql(
          `INSERT INTO passport_stamps(player, country_code, first_discovered_ms, discover_count, source, station_name)
           VALUES (?,?,?,?,?,?)
           ON CONFLICT(player, country_code) DO UPDATE SET
             first_discovered_ms = MIN(passport_stamps.first_discovered_ms, excluded.first_discovered_ms),
             discover_count = MAX(passport_stamps.discover_count, excluded.discover_count),
             source = CASE WHEN passport_stamps.source = 'challenge' OR excluded.source = 'challenge' THEN 'challenge' ELSE excluded.source END,
             station_name = CASE WHEN excluded.station_name <> '' THEN excluded.station_name ELSE passport_stamps.station_name END`,
          player,
          countryCode,
          firstDiscoveredMs,
          discoverCount,
          source,
          stationName,
        ),
      );
    }
    await db.batch(statements);
    return { saved: statements.length };
  }

  async function tracks(uid, input) {
    const player = playerKey(uid);
    if (input.action === 'list') {
      const { results } = await sql(
        `SELECT track_id AS trackId, title, station_name AS stationName,
                stream_url AS streamUrl, country_code AS countryCode,
                country_name AS countryName, captured_at AS capturedAt
         FROM saved_tracks WHERE player=? ORDER BY captured_at DESC LIMIT 200`,
        player,
      ).all();
      return { items: results };
    }
    const trackId = typeof input.trackId === 'string' ? input.trackId.trim() : '';
    requireInput(trackId.length >= 1 && trackId.length <= 128, 'Geçersiz parça kimliği.');
    if (input.action === 'remove') {
      await sql('DELETE FROM saved_tracks WHERE player=? AND track_id=?', player, trackId).run();
      return { removed: true };
    }
    requireInput(input.action === 'add');
    const title = typeof input.title === 'string' ? input.title.trim() : '';
    requireInput(title.length >= 1 && title.length <= 200, 'Geçersiz parça başlığı.');
    const stationName = typeof input.stationName === 'string' ? input.stationName.trim().slice(0, 160) : '';
    const streamUrl = typeof input.streamUrl === 'string' ? input.streamUrl.trim() : '';
    requireInput(
      streamUrl === '' || (/^https:\/\//i.test(streamUrl) && streamUrl.length <= 512),
      'Yalnızca HTTPS yayın adresi kaydedilebilir.',
    );
    const countryCode = typeof input.countryCode === 'string' ? input.countryCode.trim().toUpperCase().slice(0, 8) : '';
    const countryName = typeof input.countryName === 'string' ? input.countryName.trim().slice(0, 80) : '';
    const capturedAt = input.capturedAt == null ? now() : nonnegativeInteger(input.capturedAt);
    await sql(
      `INSERT INTO saved_tracks(player, track_id, title, station_name, stream_url, country_code, country_name, captured_at)
       VALUES (?,?,?,?,?,?,?,?)
       ON CONFLICT(player, track_id) DO UPDATE SET
         title=excluded.title,
         station_name=excluded.station_name,
         stream_url=excluded.stream_url,
         country_code=excluded.country_code,
         country_name=excluded.country_name,
         captured_at=MIN(saved_tracks.captured_at, excluded.captured_at)`,
      player,
      trackId,
      title,
      stationName,
      streamUrl,
      countryCode,
      countryName,
      capturedAt,
    ).run();
    return { saved: true };
  }

  return { daily, board, profile, account, feedback, favorites, passport, tracks };
}
