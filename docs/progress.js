import { CHALLENGE_LEVELS, LEVELS, copy, validBoard } from './logic.js';

export function pickMode(storage) {
  try { return storage.getItem('prisma-pour-mode') === 'desafio' ? 'desafio' : 'casual'; }
  catch { return 'casual'; }
}

export function modeLevels(mode) { return mode === 'desafio' ? CHALLENGE_LEVELS : LEVELS; }

export function loadProgress(storage,mode) {
  const levels = modeLevels(mode);
  const fresh = { level:0, board:copy(levels[0]), moves:0 };
  try {
    const raw = storage.getItem(`prisma-pour-save-${mode}`) ||
      (mode === 'casual' && storage.getItem('prisma-pour-save'));
    const saved = JSON.parse(raw || 'null');
    if (!saved || !Number.isInteger(saved.level) || saved.level < 0 || saved.level >= levels.length ||
        !validBoard(saved.board) || saved.board.length !== levels[saved.level].length ||
        JSON.stringify(saved.board.flat().sort()) !== JSON.stringify(levels[saved.level].flat().sort())) return fresh;
    return { level:saved.level, board:copy(saved.board), moves:Number.isInteger(saved.moves) && saved.moves >= 0 ? saved.moves : 0 };
  } catch { return fresh; }
}

export function saveProgress(storage,mode,{level,board,moves}) {
  try { storage.setItem(`prisma-pour-save-${mode}`,JSON.stringify({level,board,moves})); }
  catch { /* Browsers can block local storage. */ }
}
