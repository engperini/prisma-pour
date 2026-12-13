export const CAPACITY = 4;
export const PALETTE = [
  { name: 'Coral', hex: '#ff786b', light: '#ffc1a1' },
  { name: 'Ciano', hex: '#39cddd', light: '#a6f5ec' },
  { name: 'Limão', hex: '#f7d462', light: '#fff1b1' },
  { name: 'Violeta', hex: '#a487f4', light: '#dac7ff' },
  { name: 'Menta', hex: '#65d4a2', light: '#c4f6cf' },
];

// Entries are bottom-to-top; null slots are represented by absence.
export const LEVELS = [
  [[0,1,2,0],[2,0,1,2],[1,2,0,1],[],[]],
  [[0,1,2,3],[2,3,0,1],[1,0,3,2],[3,2,1,0],[],[]],
  [[2,0,3,1],[0,3,1,2],[3,1,2,0],[1,2,0,3],[],[]],
  [[0,1,3,2],[1,2,0,3],[2,3,1,0],[3,0,2,1],[],[]],
  [[4,1,2,0],[1,2,3,4],[2,3,4,1],[3,4,0,2],[0,0,1,3],[],[]],
];

export function copy(board) { return board.map(b => [...b]); }
export function top(bottle) { return bottle[bottle.length - 1]; }
export function countRun(bottle) {
  if (!bottle.length) return 0;
  let n = 1;
  while (n < bottle.length && bottle[bottle.length - 1 - n] === top(bottle)) n++;
  return n;
}
export function move(board, from, to) {
  if (!Number.isInteger(from) || !Number.isInteger(to) || from === to || !board[from] || !board[to]) return null;
  const src = board[from], dst = board[to];
  if (!src.length || dst.length === CAPACITY || (dst.length && top(dst) !== top(src))) return null;
  const amount = Math.min(countRun(src), CAPACITY - dst.length);
  if (amount < 1) return null;
  const next = copy(board);
  next[to].push(...next[from].splice(-amount));
  return { board: next, amount, color: top(src) };
}
export function solved(board) {
  return board.every(b => !b.length || (b.length === CAPACITY && b.every(c => c === b[0])));
}
export function validBoard(board) {
  if (!Array.isArray(board) || board.length < 3) return false;
  const counts = new Map();
  for (const b of board) {
    if (!Array.isArray(b) || b.length > CAPACITY || b.some(c => !Number.isInteger(c) || c < 0 || c >= PALETTE.length)) return false;
    for (const c of b) counts.set(c, (counts.get(c) || 0) + 1);
  }
  return [...counts.values()].every(n => n === CAPACITY) && counts.size > 0;
}
const key = b => b.map(v => v.join('')).join('|');
// Breadth-first search for an actionable hint. The cap protects slow devices.
export function solve(board, maxStates = 140000) {
  if (!validBoard(board)) return null;
  if (solved(board)) return [];
  const queue = [{ board, first: null }], seen = new Set([key(board)]);
  for (let i = 0; i < queue.length && seen.size < maxStates; i++) {
    const { board: state, first } = queue[i];
    for (let from = 0; from < state.length; from++) {
      const src = state[from];
      if (!src.length) continue;
      for (let to = 0; to < state.length; to++) {
        const dst = state[to];
        if (from === to || (!dst.length && src.length === CAPACITY && countRun(src) === CAPACITY)) continue;
        // Empty tubes are interchangeable; exploring just the first is sufficient.
        if (!dst.length && state.findIndex(b => !b.length) !== to) continue;
        const result = move(state, from, to);
        if (!result) continue;
        const step = first || [from, to];
        if (solved(result.board)) return [step];
        const k = key(result.board);
        if (!seen.has(k)) { seen.add(k); queue.push({ board: result.board, first: step }); }
      }
    }
  }
  return null;
}
