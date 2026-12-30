import { createRemoteJWKSet, jwtVerify } from 'jose';
import { league, LeagueError } from './league.mjs';

const ALLOWED_PROVIDERS = new Set(['google.com', 'password']);
const STATUS_MAP = {
  ALREADY_EXISTS: 409,
  INVALID_ARGUMENT: 400,
  UNAUTHENTICATED: 401,
  NOT_FOUND: 404,
  FAILED_PRECONDITION: 400,
  RESOURCE_EXHAUSTED: 429,
  UNAVAILABLE: 503,
};

const defaultKeys = createRemoteJWKSet(
  new URL('https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com'),
);

export function createRateLimiter() {
  const buckets = new Map();
  return function check(key, limit, windowMs, now = Date.now()) {
    if (buckets.size > 5000) {
      for (const [k, entry] of buckets) {
        if (now - entry.start >= entry.windowMs) buckets.delete(k);
      }
    }
    const existing = buckets.get(key);
    if (!existing || now - existing.start >= windowMs) {
      buckets.set(key, { count: 1, start: now, windowMs });
      return true;
    }
    if (existing.count >= limit) return false;
    existing.count += 1;
    return true;
  };
}

export function createWorker({
  privacyHtml,
  termsHtml,
  deleteAccountHtml,
  verifyToken,
  now = Date.now,
  feeds,
  rateLimiter = createRateLimiter(),
}) {
  async function authenticate(request, project, { required = true } = {}) {
    const token = request.headers.get('Authorization')?.match(/^Bearer (\S+)$/i)?.[1];
    if (!token) {
      if (!required) return null;
      throw new LeagueError('UNAUTHENTICATED', 'Google hesabınla yeniden giriş yap.');
    }
    if (verifyToken) {
      const uid = await verifyToken(token, project);
      if (uid) return uid;
      if (!required) return null;
      throw new LeagueError('UNAUTHENTICATED', 'Google hesabınla yeniden giriş yap.');
    }
    try {
      const { payload } = await jwtVerify(token, defaultKeys, {
        algorithms: ['RS256'],
        audience: project,
        issuer: 'https://securetoken.google.com/' + project,
        requiredClaims: ['exp', 'iat', 'auth_time', 'sub'],
        clockTolerance: 30,
      });
      const currentSec = Math.floor(now() / 1000);
      if (
        typeof payload.sub === 'string' &&
        payload.sub.length > 0 &&
        payload.sub.length <= 128 &&
        payload.iat <= currentSec + 30 &&
        Number.isInteger(payload.auth_time) &&
        payload.auth_time <= currentSec + 30 &&
        ALLOWED_PROVIDERS.has(payload.firebase?.sign_in_provider)
      ) {
        return payload.sub;
      }
    } catch (e) {
      if (!e.code?.startsWith('ERR_J') || e.code === 'ERR_JWKS_TIMEOUT') throw e;
    }
    if (!required) return null;
    throw new LeagueError('UNAUTHENTICATED', 'Google hesabınla yeniden giriş yap.');
  }

  function htmlResponse(request, html) {
    return new Response(request.method === 'HEAD' ? null : html, {
      headers: {
        'Content-Type': 'text/html; charset=utf-8',
        'Cache-Control': 'public, max-age=300',
      },
    });
  }

  return {
    async fetch(request, env) {
      try {
        const path = new URL(request.url).pathname;
        if (request.method === 'GET' || request.method === 'HEAD') {
          if (path === '/gizlilik') return htmlResponse(request, privacyHtml);
          if (path === '/kullanim-kosullari') return htmlResponse(request, termsHtml);
          if (path === '/hesap-sil') return htmlResponse(request, deleteAccountHtml);
        }

        const routes = new Set([
          '/radioDaily',
          '/radioBoard',
          '/radioProfile',
          '/radioAccount',
          '/radioFeedback',
          '/radioFavorites',
          '/radioPassport',
          '/radioTracks',
        ]);
        if (request.method !== 'POST' || !routes.has(path)) {
          throw new LeagueError('NOT_FOUND', 'Geçersiz yol.');
        }

        const isFeedback = path === '/radioFeedback';
        const ip = request.headers.get('CF-Connecting-IP') || 'local';
        const uid = await authenticate(request, env.FIREBASE_PROJECT_ID, { required: !isFeedback });

        const limitKey = `${isFeedback ? 'fb' : 'api'}:${uid || ip}`;
        const allowed = isFeedback
          ? rateLimiter(limitKey, 10, 60 * 60 * 1000, now())
          : rateLimiter(limitKey, 60, 60 * 1000, now());
        if (!allowed) {
          throw new LeagueError(
            'RESOURCE_EXHAUSTED',
            'Çok fazla istek gönderildi. Lütfen biraz bekle.',
          );
        }

        const rawBody = await request.json().catch(() => null);
        // Support both Firebase Callable envelope ({ data: ... }) and plain JSON bodies.
        const payload =
          rawBody && typeof rawBody === 'object' && !Array.isArray(rawBody)
            ? rawBody.data && typeof rawBody.data === 'object' && !Array.isArray(rawBody.data)
              ? rawBody.data
              : rawBody
            : null;
        if (!payload) throw new LeagueError('INVALID_ARGUMENT', 'Geçersiz istek.');

        const api = league(env.DB, { now, feeds });
        const handlers = {
          '/radioDaily': () => api.daily(uid, payload),
          '/radioBoard': () => api.board(uid, payload),
          '/radioProfile': () => api.profile(uid, payload),
          '/radioAccount': () => api.account(uid, payload),
          '/radioFeedback': () => api.feedback(uid, payload),
          '/radioFavorites': () => api.favorites(uid, payload),
          '/radioPassport': () => api.passport(uid, payload),
          '/radioTracks': () => api.tracks(uid, payload),
        };
        const data = await handlers[path]();
        return Response.json({ data }, { headers: { 'Cache-Control': 'no-store' } });
      } catch (error) {
        const code = error instanceof LeagueError ? error.code : 'UNAVAILABLE';
        if (!(error instanceof LeagueError)) console.error('League unavailable', error?.name);
        return Response.json(
          {
            error: {
              status: code,
              message: error instanceof LeagueError ? error.message : 'Servise ulaşılamadı.',
            },
          },
          { status: STATUS_MAP[code] ?? 503 },
        );
      }
    },
  };
}
