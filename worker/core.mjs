import { randomInt, createHash } from 'node:crypto';
import catalog from './stations.json' with { type: 'json' };

export const ROUNDS = 5;
export const PAGE_SIZE = 30;
export const CACHE_TTL_MS = 10 * 60 * 1000;
const ZONE = 'Europe/Istanbul';
const MIRRORS = ['de1', 'de2', 'nl1', 'at1', 'fi1'];
const SUPPORTED_CODECS = new Set(['MP3', 'AAC', 'AAC+', 'OGG', 'OPUS']);

const clock = new Intl.DateTimeFormat('sv-SE', {
  timeZone: ZONE,
  year: 'numeric',
  month: '2-digit',
  day: '2-digit',
});

const RESERVED_EXACT = new Set([
  'admin',
  'administrator',
  'moderator',
  'moderatör',
  'mod',
  'destek',
  'support',
  'sistem',
  'system',
  'official',
  'resmi',
  'radyoavcisi',
  'radyo_avcisi',
  'radyoavcısı',
  'radioavcisi',
  'radio_avcisi',
  'zonara',
  'yetkili',
  'kurucu',
  'root',
  'owner',
  'staff',
  'helpdesk',
]);

const BLOCKED_ROOTS = [
  'siktir',
  'sikik',
  'orospu',
  'pezevenk',
  'yarrak',
  'amcik',
  'amcık',
  'kahpe',
  'kaltak',
  'fuck',
  'shit',
  'bitch',
  'asshole',
  'cunt',
  'nigger',
  'faggot',
];

const BLOCKED_TOKENS = new Set(['amk', 'aq', 'oc', 'oç', 'sg', 'pic', 'piç', 'got', 'göt']);

export function dayKey(ms) {
  return clock.format(new Date(ms));
}

export function offsetDay(key, days) {
  const date = new Date(key + 'T12:00:00Z');
  date.setUTCDate(date.getUTCDate() + days);
  return date.toISOString().slice(0, 10);
}

export function periods(day) {
  const dow = new Date(day + 'T12:00:00Z').getUTCDay();
  return {
    day: 'd-' + day,
    week: 'w-' + offsetDay(day, -((dow + 6) % 7)),
    month: 'm-' + day.slice(0, 7),
  };
}

export function shuffle(values) {
  const copy = [...values];
  for (let i = copy.length - 1; i > 0; i--) {
    const j = randomInt(i + 1);
    [copy[i], copy[j]] = [copy[j], copy[i]];
  }
  return copy;
}

export function makeChallenge() {
  const codes = Object.keys(catalog);
  const regions = [...new Set(codes.map((c) => catalog[c].region))];
  const targets = shuffle(regions)
    .slice(0, ROUNDS)
    .map((region) => shuffle(codes.filter((c) => catalog[c].region === region))[0]);

  return targets.map((country) => {
    const region = catalog[country].region;
    const sameRegion = shuffle(codes.filter((c) => c !== country && catalog[c].region === region));
    const otherRegions = shuffle(codes.filter((c) => catalog[c].region !== region));
    const sameCount = sameRegion.length > 0 ? Math.min(sameRegion.length, randomInt(2) + 1) : 0;
    const distractors = [
      ...sameRegion.slice(0, sameCount),
      ...otherRegions.slice(0, 3 - sameCount),
    ];
    return {
      country,
      choices: shuffle([country, ...distractors]),
    };
  });
}

export function score(correct, elapsedMs) {
  // Connection allowance is identical for all players. Elapsed time comes from the server.
  const used = Math.max(0, Math.min(20000, elapsedMs - 4000));
  return correct ? 600 + Math.round(400 * (1 - used / 20000)) : 0;
}

export const playerKey = (uid) => createHash('sha256').update(uid).digest('hex');
export const alias = (key) => 'Avcı ' + key.slice(0, 6).toUpperCase();

export function view(day, session, profile) {
  const answers = session?.answers || [];
  const started = session?.openedAt ?? null;
  const activeStreak = [day, offsetDay(day, -1)].includes(profile?.lastDay)
    ? profile.streak
    : 0;
  return {
    day,
    stage:
      answers.length === ROUNDS
        ? 'done'
        : started !== null
          ? 'live'
          : session
            ? 'ready'
            : 'idle',
    index: answers.length,
    total: answers.reduce((a, b) => a + b.points, 0),
    correct: answers.filter((a) => a.correct).length,
    streak: activeStreak,
    history: answers,
    openedAt: started,
  };
}

function normalizeStationRow(row) {
  const tags = String(row.tags || '')
    .split(',')
    .map((t) => t.trim())
    .filter(Boolean)
    .slice(0, 5);
  return {
    url: String(row.url_resolved || '').trim(),
    name: String(row.name || '').trim(),
    language: String(row.language || '').trim(),
    state: String(row.state || '').trim(),
    tags,
  };
}

export async function directoryFeeds(code) {
  const entry = catalog[code];
  const defaults = entry?.urls ?? [];
  const defaultStations = defaults.map((url) => ({
    url,
    name: '',
    language: '',
    state: '',
    tags: [],
  }));

  for (const host of shuffle(MIRRORS).slice(0, 3)) {
    try {
      const url = new URL(
        `https://${host}.api.radio-browser.info/json/stations/bycountrycodeexact/${code}`,
      );
      url.search = new URLSearchParams({
        hidebroken: 'true',
        order: 'clickcount',
        reverse: 'true',
        limit: '30',
      });
      const res = await fetch(url, {
        headers: { 'User-Agent': 'RadyoAvcisi/2.2' },
        signal: AbortSignal.timeout(2200),
      });
      if (!res.ok) continue;
      const rows = await res.json();
      if (!Array.isArray(rows)) continue;

      const seen = new Set();
      const valid = [];
      for (const r of rows) {
        const resolved = String(r?.url_resolved || '').trim();
        const codec = String(r?.codec || '').trim().toUpperCase();
        if (
          r?.countrycode !== code ||
          Number(r?.lastcheckok) !== 1 ||
          !SUPPORTED_CODECS.has(codec) ||
          !/^https:\/\//i.test(resolved) ||
          /\.(m3u8?|pls|asx|xspf)([?#]|$)/i.test(resolved)
        ) {
          continue;
        }
        if (seen.has(resolved)) continue;
        seen.add(resolved);
        valid.push(normalizeStationRow(r));
      }

      if (valid.length > 0) {
        const picked = [valid[0], ...shuffle(valid.slice(1)).slice(0, 4)];
        const pickedUrls = new Set(picked.map((s) => s.url));
        const stations = [
          ...picked,
          ...defaultStations.filter((s) => !pickedUrls.has(s.url)),
        ];
        return {
          urls: stations.map((s) => s.url),
          stations,
        };
      }
    } catch {
      /* Try the next official directory mirror, then the curated fallback streams. */
    }
  }
  return { urls: defaults, stations: defaultStations };
}

export function username(value) {
  if (typeof value !== 'string') return null;
  const name = value.trim().normalize('NFC');
  if (!/^[A-Za-zÇĞİÖŞÜçğıöşü0-9_]{3,20}$/u.test(name)) return null;

  const candidates = new Set([name.toLocaleLowerCase('tr'), name.toLowerCase()]);
  for (const lower of candidates) {
    const plain = lower.replace(/_/g, '');
    if (RESERVED_EXACT.has(lower) || RESERVED_EXACT.has(plain)) return null;
    if (lower.startsWith('admin_') || lower.startsWith('mod_') || lower.startsWith('destek_')) {
      return null;
    }
    if (BLOCKED_ROOTS.some((root) => lower.includes(root))) return null;

    const tokens = lower.split('_').filter(Boolean);
    if (tokens.some((t) => BLOCKED_TOKENS.has(t))) return null;
  }

  return name;
}

export function catalogSize() {
  return Object.keys(catalog).length;
}
