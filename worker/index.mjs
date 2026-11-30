import { createRemoteJWKSet, jwtVerify } from 'jose';
import privacy from './privacy.html';
import { league, LeagueError } from './league.mjs';
const keys = createRemoteJWKSet(new URL('https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com'));
async function authenticate(request, project) {
  const token = request.headers.get('Authorization')?.match(/^Bearer (\S+)$/i)?.[1];
  if (token) {
    try {
      const {payload} = await jwtVerify(token, keys, {
        algorithms:['RS256'], audience:project, issuer:'https://securetoken.google.com/'+project,
        requiredClaims:['exp','iat','auth_time','sub']
      });
      const now = Math.floor(Date.now()/1000);
      if (typeof payload.sub === 'string' && payload.sub.length > 0 && payload.sub.length <= 128 &&
          payload.iat <= now && Number.isInteger(payload.auth_time) && payload.auth_time <= now &&
          payload.firebase?.sign_in_provider === 'google.com') return payload.sub;
    } catch (e) {
      if (!e.code?.startsWith('ERR_J') || e.code === 'ERR_JWKS_TIMEOUT') throw e;
    }
  }
  throw new LeagueError('UNAUTHENTICATED','Google hesabınla yeniden giriş yap.');
}
const status = {ALREADY_EXISTS:409, INVALID_ARGUMENT:400, UNAUTHENTICATED:401, NOT_FOUND:404, FAILED_PRECONDITION:400, UNAVAILABLE:503};
export default {
  async fetch(request, env) {
    try {
      const path = new URL(request.url).pathname;
      if ((request.method === 'GET' || request.method === 'HEAD') && path === '/gizlilik') {
        return new Response(request.method === 'HEAD' ? null : privacy, {
          headers: {'Content-Type':'text/html; charset=utf-8','Cache-Control':'public, max-age=300'}
        });
      }
      if (request.method !== 'POST' || !['/radioDaily','/radioBoard','/radioProfile'].includes(path)) throw new LeagueError('NOT_FOUND','Geçersiz yol.');
      const uid = await authenticate(request, env.FIREBASE_PROJECT_ID);
      const body = await request.json().catch(() => null);
      if (!body?.data || typeof body.data !== 'object' || Array.isArray(body.data)) throw new LeagueError('INVALID_ARGUMENT','Geçersiz istek.');
      const api = league(env.DB);
      const handler = {'/radioDaily':api.daily, '/radioBoard':api.board, '/radioProfile':api.profile}[path];
      const data = await handler(uid,body.data);
      return Response.json({data},{headers:{'Cache-Control':'no-store'}});
    } catch (error) {
      const code = error instanceof LeagueError ? error.code : 'UNAVAILABLE';
      if (!(error instanceof LeagueError)) console.error('League unavailable', error.name);
      return Response.json({error:{status:code,message:error instanceof LeagueError ? error.message : 'Servise ulaşılamadı.'}}, {status:status[code]});
    }
  }
};
