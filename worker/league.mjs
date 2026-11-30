import core from '../functions/league-core.cjs';
const { dayKey, offsetDay, view, score, periods, alias, playerKey, makeChallenge, directoryFeeds, ROUNDS, PAGE_SIZE } = core;
export class LeagueError extends Error {
  constructor(code, message) { super(message); this.code = code; }
}
function requireInput(valid) {
  if (!valid) throw new LeagueError('INVALID_ARGUMENT', 'Geçersiz istek.');
}
// Firebase callable clients can send a 64-bit integer as a typed JSON object.
function nonnegativeInteger(raw) {
  let value = raw;
  if (raw && typeof raw === 'object') {
    const type = raw['@type'];
    requireInput(type === 'type.googleapis.com/google.protobuf.Int64Value' ||
      type === 'type.googleapis.com/google.protobuf.UInt64Value');
    requireInput(typeof raw.value === 'string' && /^(0|[1-9][0-9]*)$/.test(raw.value));
    value = Number(raw.value);
  }
  requireInput(Number.isSafeInteger(value) && value >= 0);
  return value;
}
function checkDay(expected, ms) {
  if (expected !== dayKey(ms)) throw new LeagueError('FAILED_PRECONDITION', 'Yeni günlük seri açıldı.');
}

export function league(db, { now = Date.now, feeds = directoryFeeds } = {}) {
  const sql = (query, ...values) => db.prepare(query).bind(...values);
  async function state(player, day) {
    const session = await sql('SELECT answers, opened FROM sessions WHERE player=? AND day=?', player, day).first();
    const profile = await sql('SELECT lastDay, streak FROM profiles WHERE player=?', player).first();
    return { ...view(day, session && {answers: JSON.parse(session.answers), openedAt: session.opened}, profile),
      untilRolloverMs: Math.max(1, Date.parse(offsetDay(day, 1) + 'T00:00:00+03:00') - now()) };
  }
  async function daily(uid, input) {
    const player = playerKey(uid), day = dayKey(now());
    if (input.action === 'status') return state(player, day);
    checkDay(input.day, now());
    const i = nonnegativeInteger(input.index);
    requireInput(['open','answer','skip'].includes(input.action) && i < ROUNDS);
    let current = await state(player, day);
    if (current.index !== i) return current;
    let challenge = await sql('SELECT rounds FROM challenges WHERE day=?', day).first();
    if (!challenge) {
      await sql('INSERT OR IGNORE INTO challenges VALUES (?,?)', day, JSON.stringify(makeChallenge())).run();
      challenge = await sql('SELECT rounds FROM challenges WHERE day=?', day).first();
    }
    const round = JSON.parse(challenge.rounds)[i];
    if (input.action === 'open') {
      const urls = await feeds(round.country);
      checkDay(day, now());
      const {week, month} = periods(day);
      await db.batch([
        sql('INSERT OR IGNORE INTO sessions(player, day, week, month) VALUES (?,?,?,?)', player, day, week, month),
        sql('UPDATE sessions SET opened=? WHERE player=? AND day=? AND turn=? AND opened IS NULL', now(), player, day, i)
      ]);
      current = await state(player, day);
      return current.index === i ? {...current, clip:{urls, choices:round.choices}} : current;
    }
    const skipped = input.action === 'skip';
    requireInput(skipped || round.choices.includes(input.choice));
    if (current.openedAt == null) throw new LeagueError('FAILED_PRECONDITION','Önce turu başlat.');
    const ms = now();
    checkDay(day, ms);
    const correct = !skipped && round.country === input.choice, elapsedMs = Math.max(0, ms-current.openedAt);
    const points = score(correct, elapsedMs);
    const answer = {country:round.country, choice:skipped ? '' : input.choice, correct, elapsedMs, points};
    await sql(`UPDATE sessions SET answers=json_insert(answers,'$[#]',json(?)), turn=turn+1,
      opened=NULL, points=points+?, correct=correct+? WHERE player=? AND day=? AND turn=? AND opened=?`,
      JSON.stringify(answer), points, Number(correct), player, day, i, current.openedAt).run();
    return state(player, day);
  }
  async function profile(uid, input) {
    const player = playerKey(uid);
    if (input.action === 'get') {
      const row = await sql('SELECT name FROM usernames WHERE player=?',player).first();
      return {name:row?.name ?? null};
    }
    requireInput(input.action === 'set');
    const name = core.username(input.name);
    requireInput(name !== null);
    const key = name.toLocaleLowerCase('tr');
    const saved = await sql(`INSERT INTO usernames(player,name,name_key)
      SELECT ?,?,? WHERE NOT EXISTS (SELECT 1 FROM usernames WHERE name_key=? AND player<>?)
      ON CONFLICT(player) DO UPDATE SET name=excluded.name,name_key=excluded.name_key RETURNING name`,
      player,name,key,key,player).first();
    if (!saved) throw new LeagueError('ALREADY_EXISTS','Bu kullanıcı adı alınmış.');
    return saved;
  }
  async function board(uid, input) {
    requireInput(['day','week','month'].includes(input.period));
    const periodKey = periods(dayKey(now()))[input.period], player = playerKey(uid);
    if (input.periodKey && input.periodKey !== periodKey) throw new LeagueError('FAILED_PRECONDITION','Sıralamayı yenile.');
    let filter = '', args = [periodKey];
    if (input.after != null) {
      const {id} = input.after;
      const points = nonnegativeInteger(input.after.points);
      requireInput(typeof id === 'string' && /^[a-f0-9]{64}$/.test(id));
      filter = ' AND (points,player)<(?,?)'; args.push(points,id);
    }
    const select = 'SELECT player AS id, name, points, correct, plays FROM scores LEFT JOIN usernames USING(player) WHERE period=?';
    const {results} = await sql(select+filter+' ORDER BY points DESC,player DESC LIMIT ?', ...args, PAGE_SIZE+1).all();
    const own = await sql(select+' AND player=?',periodKey,player).first();
    const row = r => ({...r, name:r.name ?? alias(r.id), me:r.id === player});
    const rows = results.slice(0,PAGE_SIZE).map(row), last = rows.at(-1);
    return {periodKey,rows,mine:own && row(own),after:results.length>PAGE_SIZE ? {id:last.id,points:last.points} : null};
  }
  return {daily,board,profile};
}
