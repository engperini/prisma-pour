import { LEVELS, CHALLENGE_LEVELS, copy, move, solved, validBoard } from '../../docs/logic.js';

const modes = { casual: LEVELS, desafio: CHALLENGE_LEVELS };
const MAX_SESSION_MS = 2 * 60 * 60 * 1000;
const MAX_BODY_BYTES = 32768;
const nickname = /^[\p{L}\p{N}][\p{L}\p{M}\p{N} _-]{1,23}$/u;
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const isObject = value => value !== null && typeof value === 'object' && !Array.isArray(value);
const issue = (status, message) => { const error = new Error(message); error.status = status; throw error; };
const response = (body, status = 200, headers = {}) => new Response(JSON.stringify(body), {
  status, headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store', ...headers },
});

async function parseBody(request) {
  if (!request.headers.get('content-type')?.toLowerCase().startsWith('application/json')) issue(415, 'Expected JSON');
  if (Number(request.headers.get('content-length')) > MAX_BODY_BYTES) issue(413, 'Body too large');
  const reader = request.body?.getReader();
  if (!reader) issue(400, 'Missing JSON body');
  const decoder = new TextDecoder();
  let text = '', size = 0;
  while (true) {
    const { value, done } = await reader.read();
    if (done) break;
    size += value.byteLength;
    if (size > MAX_BODY_BYTES) {
      void reader.cancel().catch(() => {});
      issue(413, 'Body too large');
    }
    text += decoder.decode(value, { stream: true });
  }
  text += decoder.decode();
  try { const value = JSON.parse(text); if (isObject(value)) return value; } catch { /* malformed */ }
  issue(400, 'Invalid JSON object');
}

function identity(data) {
  if (typeof data.name !== 'string' || data.name.length > 24 || !nickname.test(data.name) || data.name !== data.name.trim()) issue(400, 'Invalid nickname (2–24 letters, digits, spaces, _ or -)');
  if (typeof data.installId !== 'string' || !uuid.test(data.installId)) issue(400, 'Invalid installId UUID');
  return { name: data.name, key: data.name.normalize('NFKC').toLocaleLowerCase('pt-BR'), installId: data.installId.toLowerCase() };
}
async function digest(value) {
  const bytes = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(value));
  return Array.from(new Uint8Array(bytes), byte => byte.toString(16).padStart(2, '0')).join('');
}
async function owner(db, data) {
  const person = identity(data);
  const player = await db.prepare('SELECT id, install_hash FROM players WHERE name_key = ?').bind(person.key).first();
  if (!player) issue(404, 'Player not registered');
  if (player.install_hash !== await digest(person.installId)) issue(403, 'Nickname belongs to another installation');
  return player;
}
function levelData(data) {
  const levels = modes[data.mode];
  if (!levels || !Number.isInteger(data.level) || data.level < 0 || data.level >= levels.length) issue(400, 'Invalid mode or level');
  return levels[data.level];
}
function replay(initial, events) {
  if (!Array.isArray(events) || events.length > 500) issue(400, 'Invalid event count');
  let board = copy(initial), pours = 0, undos = 0, hints = 0;
  const history = [];
  for (const event of events) {
    if (!isObject(event)) issue(400, 'Invalid event');
    if (event.type === 'move' && Object.keys(event).sort().join(',') === 'from,to,type') {
      const next = move(board, event.from, event.to);
      if (!next) issue(422, 'Illegal move');
      history.push(board); board = next.board; pours++;
    } else if (event.type === 'undo' && Object.keys(event).length === 1) {
      if (!history.length) issue(422, 'Nothing to undo');
      board = history.pop(); undos++;
    } else if (event.type === 'hint' && Object.keys(event).length === 1) {
      if (solved(board)) issue(422, 'Hint after solution');
      hints++;
    } else issue(400, 'Invalid event');
    if (solved(board) && event !== events.at(-1)) issue(422, 'Events after solution');
  }
  if (!pours || !solved(board)) issue(422, 'Level not solved');
  return { pours, undos, hints };
}

export function createWorker({ now = () => Date.now(), scoreLevel = async input => (await import('../../docs/scoring.js')).scoreLevel(input) } = {}) {
  return {
    async fetch(request, env) {
      const origin = request.headers.get('Origin');
      const cors = origin === 'https://engperini.github.io' || /^http:\/\/(?:localhost|127\.0\.0\.1)(?::\d{1,5})?$/.test(origin || '')
        ? { 'Access-Control-Allow-Origin': origin, Vary: 'Origin' } : { Vary: 'Origin' };
      const { pathname, searchParams } = new URL(request.url);
      const methods = pathname === '/v1/leaderboard' ? 'GET, OPTIONS'
        : ['/v1/players', '/v1/start', '/v1/finish'].includes(pathname) ? 'POST, OPTIONS' : null;
      if (!methods) return response({ error: 'Not found' }, 404, cors);
      if (request.method === 'OPTIONS') {
        if (!origin || !('Access-Control-Allow-Origin' in cors) || !methods.includes(request.headers.get('Access-Control-Request-Method') || '')) return response({ error: 'Forbidden origin or method' }, 403, cors);
        return new Response(null, { status: 204, headers: { ...cors, 'Access-Control-Allow-Methods': methods, 'Access-Control-Allow-Headers': 'Content-Type', 'Access-Control-Max-Age': '600' } });
      }
      if (!methods.split(', ').includes(request.method)) return response({ error: 'Method not allowed' }, 405, { ...cors, Allow: methods });
      try {
        const db = env.DB;
        if (!db) issue(503, 'Database not configured');
        if (pathname === '/v1/players') {
          const person = identity(await parseBody(request));
          const hash = await digest(person.installId);
          const existing = await db.prepare('SELECT id, install_hash FROM players WHERE name_key = ?').bind(person.key).first();
          if (existing) {
            if (existing.install_hash !== hash) issue(409, 'Nickname already reserved');
            return response({ name: person.name }, 200, cors);
          }
          const claimed = await db.prepare('SELECT id FROM players WHERE install_hash = ?').bind(hash).first();
          if (claimed) issue(409, 'Installation already has a nickname');
          try {
            await db.prepare('INSERT INTO players(name, name_key, install_hash, created_at) VALUES (?, ?, ?, ?)')
              .bind(person.name, person.key, hash, now()).run();
          } catch (error) {
            if (/UNIQUE constraint failed/i.test(String(error))) issue(409, 'Nickname or installation already reserved');
            throw error;
          }
          return response({ name: person.name }, 201, cors);
        }
        if (pathname === '/v1/start') {
          const data = await parseBody(request);
          const player = await owner(db, data); levelData(data);
          const started = now();
          const active = await db.prepare('SELECT COUNT(*) AS total FROM sessions WHERE player_id = ? AND finished_at IS NULL AND started_at > ?')
            .bind(player.id, started - MAX_SESSION_MS).first();
          if (active.total >= 10) issue(429, 'Too many active sessions');
          const id = crypto.randomUUID();
          await db.prepare('INSERT INTO sessions(id, player_id, mode, level, started_at) VALUES (?, ?, ?, ?, ?)')
            .bind(id, player.id, data.mode, data.level, started).run();
          return response({ sessionId: id, startAt: new Date(started).toISOString() }, 201, cors);
        }
        if (pathname === '/v1/finish') {
          const data = await parseBody(request);
          const player = await owner(db, data);
          if (typeof data.sessionId !== 'string' || !uuid.test(data.sessionId)) issue(400, 'Invalid sessionId');
          const session = await db.prepare('SELECT player_id, mode, level, started_at, finished_at FROM sessions WHERE id = ?').bind(data.sessionId).first();
          if (!session || session.player_id !== player.id) issue(403, 'Session not owned by player');
          if (session.finished_at !== null) issue(409, 'Session already finished');
          if (!Array.isArray(data.events) || data.events.length > 500) issue(400, 'Invalid event count');
          const finished = now(), elapsedMs = finished - session.started_at;
          if (!Number.isSafeInteger(elapsedMs) || elapsedMs < 0 || elapsedMs > MAX_SESSION_MS) issue(422, 'Session expired');
          const initial = modes[session.mode]?.[session.level];
          if (!initial || !validBoard(initial)) issue(500, 'Invalid server level');
          const counts = replay(initial, data.events);
          // Minimum plausible elapsed time; prevents instant scripted scores, not determined adversaries.
          if (elapsedMs < Math.max(1000, counts.pours * 250)) issue(422, 'Run too fast');
          const score = await scoreLevel({ mode: session.mode, level: session.level, elapsedMs, ...counts });
          if (!Number.isSafeInteger(score) || score < 0) issue(500, 'Invalid score');
          const day = new Date(finished).toISOString().slice(0, 10);
          const claim = crypto.randomUUID();
          const [update] = await db.batch([
            db.prepare('UPDATE sessions SET finished_at = ?, claim_id = ? WHERE id = ? AND finished_at IS NULL')
              .bind(finished, claim, data.sessionId),
            db.prepare(`INSERT INTO scores(player_id, mode, level, day, score, elapsed_ms, pours, undos, hints, updated_at)
              SELECT player_id, mode, level, ?, ?, ?, ?, ?, ?, ? FROM sessions WHERE id = ? AND claim_id = ?
              ON CONFLICT(player_id, mode, level, day) DO UPDATE SET
                score = excluded.score, elapsed_ms = excluded.elapsed_ms, pours = excluded.pours,
                undos = excluded.undos, hints = excluded.hints, updated_at = excluded.updated_at
              WHERE excluded.score > scores.score`)
              .bind(day, score, elapsedMs, counts.pours, counts.undos, counts.hints, finished, data.sessionId, claim),
          ]);
          if (update.meta.changes !== 1) issue(409, 'Session already finished');
          return response({ score, elapsedMs, ...counts, day }, 200, cors);
        }
        const mode = searchParams.get('mode');
        if (!modes[mode]) issue(400, 'Invalid mode');
        const day = new Date(now()).toISOString().slice(0, 10);
        const daily = await db.prepare(`SELECT p.name AS name, SUM(s.score) AS score FROM scores s
          JOIN players p ON p.id = s.player_id WHERE s.mode = ? AND s.day = ?
          GROUP BY s.player_id ORDER BY score DESC, p.name_key ASC LIMIT 10`).bind(mode, day).all();
        const record = await db.prepare(`SELECT p.name AS name, s.day AS day, SUM(s.score) AS score
          FROM scores s JOIN players p ON p.id = s.player_id WHERE s.mode = ?
          GROUP BY s.player_id, s.day ORDER BY score DESC, s.day ASC, p.name_key ASC LIMIT 1`).bind(mode).first();
        return response({ day, daily: daily.results, allTimeRecord: record }, 200, cors);
      } catch (error) {
        if (!error.status) console.error('Leaderboard backend error', error);
        return response({ error: error.status ? error.message : 'Internal server error' }, error.status || 500, cors);
      }
    },
  };
}
export default createWorker();
