import { CHALLENGE_LEVELS, LEVELS, difficulty } from './logic.js';

// Same deterministic formula is used by the browser preview and the server.
export function scoreLevel({mode,level,elapsedMs,pours,undos,hints}) {
  const levels = mode === 'casual' ? LEVELS : mode === 'desafio' ? CHALLENGE_LEVELS : null;
  if (!levels || !Number.isInteger(level) || level < 0 || level >= levels.length ||
      ![elapsedMs,pours,undos,hints].every(n => Number.isSafeInteger(n) && n >= 0)) {
    throw new RangeError('Invalid scoring input');
  }
  const { fragments } = difficulty(levels[level]);
  const base = 1000 + fragments * 100;
  const penalty = Math.max(0,pours - fragments) * 25 + Math.floor(elapsedMs / 1000) * 3 + undos * 100 + hints * 80;
  return Math.max(0,base - penalty);
}
