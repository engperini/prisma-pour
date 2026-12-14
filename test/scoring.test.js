import test from 'node:test';
import assert from 'node:assert/strict';
import { scoreLevel } from '../docs/scoring.js';

test('faster and fewer pours yield higher level scores', () => {
  const input = {mode:'casual',level:0,elapsedMs:10000,pours:10,undos:0,hints:0};
  const fast = scoreLevel(input);
  assert.ok(fast > scoreLevel({...input,elapsedMs:30000}));
  assert.ok(fast > scoreLevel({...input,pours:12}));
});

test('undo and hint reduce score even when undo restores the move counter', () => {
  const input = {mode:'desafio',level:0,elapsedMs:10000,pours:10,undos:0,hints:0};
  const clean = scoreLevel(input);
  assert.equal(clean - scoreLevel({...input,undos:1}),100);
  assert.equal(clean - scoreLevel({...input,hints:1}),80);
});

test('scores are nonnegative and cannot use invalid mode or level', () => {
  assert.ok(scoreLevel({mode:'desafio',level:7,elapsedMs:10000,pours:25,undos:0,hints:0}) > 0);
  assert.equal(scoreLevel({mode:'casual',level:0,elapsedMs:9999999,pours:999,undos:99,hints:99}),0);
  assert.throws(() => scoreLevel({mode:'unknown',level:0,elapsedMs:1,pours:0,undos:0,hints:0}));
  assert.throws(() => scoreLevel({mode:'casual',level:50,elapsedMs:1,pours:0,undos:0,hints:0}));
});
