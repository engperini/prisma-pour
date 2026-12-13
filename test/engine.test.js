import test from 'node:test';
import assert from 'node:assert/strict';
import { CAPACITY, LEVELS, PALETTE, copy, move, solved, solve, validBoard, countRun } from '../docs/engine.js';

test('all shipped levels are well-formed and solvable', () => {
  for (const [i, b] of LEVELS.entries()) {
    assert.ok(validBoard(b), `level ${i+1} invalid`);
    assert.ok(!solved(b), `level ${i+1} already solved`);
    assert.ok(solve(b), `level ${i+1} has no accessible solution`);
  }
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
