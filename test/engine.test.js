import test from 'node:test';
import assert from 'node:assert/strict';
import { CAPACITY, LEVELS, CHALLENGE_LEVELS, difficulty, PALETTE, copy, move, solved, solve, validBoard, countRun } from '../docs/logic.js';

test('all shipped levels are well-formed and solvable', () => {
  for (const [i, b] of LEVELS.entries()) {
    assert.ok(validBoard(b), `level ${i+1} invalid`);
    assert.ok(!solved(b), `level ${i+1} already solved`);
    assert.ok(solve(b), `level ${i+1} has no accessible solution`);
  }
});
test('challenge sequence grows in measured fragmentation and colors, with playable solutions', () => {
  assert.ok(CHALLENGE_LEVELS.length >= 8);
  assert.equal(difficulty(CHALLENGE_LEVELS[0]).colors,3);
  assert.equal(difficulty(CHALLENGE_LEVELS.at(-1)).colors,7);
  for (let index=0;index<CHALLENGE_LEVELS.length;index++) {
    assert.equal(CHALLENGE_LEVELS[index].filter(tube => !tube.length).length,index<4?2:1);
  }
  let last = -1;
  for(const [index,board] of CHALLENGE_LEVELS.entries()) {
    assert.ok(validBoard(board),`challenge ${index+1} malformed`);
    const metric = difficulty(board);
    assert.ok(metric.fragments > last,`challenge ${index+1} is not harder to sort`);
    last = metric.fragments;
    const path = solve(board);
    assert.ok(path?.length,`challenge ${index+1} has no route`);
    let next = board;
    for (const [from,to] of path) {
      const moved = move(next,from,to);
      assert.ok(moved,`challenge ${index+1} route invalid`);
      next = moved.board;
    }
    assert.ok(solved(next),`challenge ${index+1} route does not complete`);
  }
});

test('palette supports seven distinct colors for the advanced rack', () => {
  assert.ok(PALETTE.length >= 7);
  assert.equal(new Set(PALETTE.map(c => c.hex)).size,PALETTE.length);
});

test('advanced seven-color board returns a playable route, not a missing hint', () => {
  const start = [[6,2,6,3],[1,5,2,6],[5,6,3,3],[1,5,0,2],[0,4,5,1],[1,4,3,0],[2,4,4,0],[],[]];
  assert.ok(validBoard(start));
  const path = solve(start);
  assert.ok(path?.length >= 19);
  let board = start;
  for (const [from,to] of path) {
    const result = move(board,from,to);
    assert.ok(result,`illegal move ${from}->${to}`);
    board = result.board;
  }
  assert.ok(solved(board));
});

test('pour transfers contiguous top colors, limited by capacity', () => {
  const b = [[0,1,1],[1,1,1],[]]; const r = move(b,0,1);
  assert.deepEqual(r.board, [[0,1],[1,1,1,1],[]]);
  assert.equal(r.amount,1); assert.deepEqual(b,[[0,1,1],[1,1,1],[]]);
  assert.equal(countRun([1,0,0,0]),3);
});
test('invalid pours never mutate state', () => {
  const b = [[0,1],[0],[],[2,2,2,2]]; const snapshot = copy(b);
  assert.equal(move(b,0,1),null);
  assert.equal(move(b,3,3),null);
  assert.equal(move(b,-1,0),null);
  assert.equal(move(b,3,0),null);
  assert.deepEqual(b,snapshot);
});
test('completion requires full monochrome tubes', () => {
  assert.ok(solved([[0,0,0,0],[],[1,1,1,1]]));
  assert.ok(!solved([[0,0],[1,1],[]]));
  assert.ok(!solved([[0,1,0,0],[]]));
});
test('all colors are named and levels fit the palette', () => {
  assert.equal(CAPACITY,4);
  for (const b of LEVELS) for (const tube of b) for (const color of tube) assert.ok(PALETTE[color]?.name);
});
