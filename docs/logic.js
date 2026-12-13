export const CAPACITY = 4;
export const PALETTE = [
  { name: 'Coral', hex: '#ff786b', light: '#ffc1a1' },
  { name: 'Ciano', hex: '#39cddd', light: '#a6f5ec' },
  { name: 'Limão', hex: '#f7d462', light: '#fff1b1' },
  { name: 'Violeta', hex: '#a487f4', light: '#dac7ff' },
  { name: 'Menta', hex: '#65d4a2', light: '#c4f6cf' },
  { name: 'Laranja', hex: '#ffae59', light: '#ffe0ac' },
  { name: 'Rosa', hex: '#f47ec6', light: '#ffd0eb' },
];

// Entries are bottom-to-top; null slots are represented by absence.
export const LEVELS = [
  [[0,1,2,0],[2,0,1,2],[1,2,0,1],[],[]],
  [[0,1,2,3],[2,3,0,1],[1,0,3,2],[3,2,1,0],[],[]],
  [[2,0,3,1],[0,3,1,2],[3,1,2,0],[1,2,0,3],[],[]],
  [[0,1,3,2],[1,2,0,3],[2,3,1,0],[3,0,2,1],[],[]],
  [[4,1,2,0],[1,2,3,4],[2,3,4,1],[3,4,0,2],[0,0,1,3],[],[]],
];

export const CHALLENGE_LEVELS = [
  [[0,1,0,2],[0,1,2,2],[1,1,2,0],[],[]],
  [[2,0,3,2],[2,3,0,0],[1,1,3,1],[2,3,1,0],[],[]],
  [[0,3,4,0],[1,4,0,3],[4,1,2,2],[3,3,4,1],[2,2,1,0],[],[]],
  [[4,2,0,1],[3,0,3,2],[4,3,2,1],[0,2,1,3],[4,1,4,0],[],[]],
  [[4,1,4,5],[5,0,2,5],[3,3,5,0],[4,2,1,3],[4,2,0,1],[1,2,3,0],[]],
  [[3,5,2,5],[5,0,1,3],[1,4,0,4],[3,1,5,1],[2,0,3,2],[4,2,4,0],[]],
  [[4,6,6,5],[1,6,1,0],[3,2,3,5],[4,2,2,5],[0,3,5,3],[4,1,4,6],[0,2,1,0],[]],
  [[5,3,5,4],[0,0,6,5],[4,1,2,1],[2,6,1,3],[1,2,4,3],[6,0,2,0],[5,3,4,6],[]],
];

export function difficulty(board) {
  const colors = new Set(board.flat()).size;
  return { colors, fragments: runs(board) - colors };
}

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
const key = b => b.map(v => v.join('')).sort().join('|');
const runs = b => b.reduce((total,tube) => total + tube.reduce((n,color,i) => n + (i === 0 || color !== tube[i-1] ? 1 : 0),0),0);
// Weighted best-first search prioritizes merging color runs; hints remain fast on wide racks.
export function solve(board, maxStates = 140000) {
  if (!validBoard(board)) return null;
  if (solved(board)) return [];
  const colors = new Set(board.flat()).size;
  const heap = [], seen = new Map([[key(board),0]]);
  function push(item) {
    let i = heap.length; heap.push(item);
    while (i) {
      const parent = (i - 1) >> 1;
      if (heap[parent].priority <= item.priority) break;
      heap[i] = heap[parent]; i = parent;
    }
    heap[i] = item;
  }
  function pop() {
    const first = heap[0], last = heap.pop();
    if (heap.length) {
      let i = 0;
      while (i * 2 + 1 < heap.length) {
        let child = i * 2 + 1;
        if (child + 1 < heap.length && heap[child + 1].priority < heap[child].priority) child++;
        if (heap[child].priority >= last.priority) break;
        heap[i] = heap[child]; i = child;
      }
      heap[i] = last;
    }
    return first;
  }
  push({ state: board, moves: [], cost: 0, priority: 2 * (runs(board) - colors) });
  while (heap.length && seen.size < maxStates) {
    const { state, moves, cost } = pop();
    if (seen.get(key(state)) < cost) continue;
    for (let from = 0; from < state.length; from++) {
      const source = state[from];
      if (!source.length) continue;
      for (let to = 0; to < state.length; to++) {
        const target = state[to];
        if (from === to || (!target.length && source.length === CAPACITY && countRun(source) === CAPACITY)) continue;
        if (!target.length && state.findIndex(tube => !tube.length) !== to) continue;
        const result = move(state, from, to);
        if (!result) continue;
        const next = result.board, route = [...moves,[from,to]];
        if (solved(next)) return route;
        const canonical = key(next), nextCost = cost + 1;
        if ((seen.get(canonical) ?? Infinity) <= nextCost) continue;
        seen.set(canonical,nextCost);
        push({ state:next, moves:route, cost:nextCost, priority:nextCost + 2 * (runs(next) - colors) });
      }
    }
  }
  return null;
}
