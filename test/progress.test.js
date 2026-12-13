import test from 'node:test';
import assert from 'node:assert/strict';
import { loadProgress, saveProgress, pickMode } from '../docs/progress.js';
import { LEVELS, CHALLENGE_LEVELS } from '../docs/logic.js';

function storage() { const m = new Map(); return { getItem:k => m.get(k) ?? null, setItem:(k,v) => m.set(k,v) }; }

test('modes keep separate boards, levels and counters when switched', () => {
  const store = storage();
  const casual = {level:2,board:LEVELS[2],moves:4};
  const hard = {level:6,board:CHALLENGE_LEVELS[6],moves:3};
  saveProgress(store,'casual',casual); saveProgress(store,'desafio',hard);
  assert.deepEqual(loadProgress(store,'casual'),casual);
  assert.deepEqual(loadProgress(store,'desafio'),hard);
  assert.equal(loadProgress(store,'desafio').board.length,8);
});

test('old casual save is accepted but a corrupted challenge save is not', () => {
  const store = storage();
  store.setItem('prisma-pour-save',JSON.stringify({level:1,board:LEVELS[1],moves:8}));
  store.setItem('prisma-pour-save-desafio',JSON.stringify({level:7,board:LEVELS[1],moves:99}));
  assert.equal(loadProgress(store,'casual').moves,8);
  assert.deepEqual(loadProgress(store,'desafio'),{level:0,board:CHALLENGE_LEVELS[0],moves:0});
});

test('invalid or missing preferred mode defaults to casual', () => {
  const store = storage();
  assert.equal(pickMode(store),'casual');
  store.setItem('prisma-pour-mode','desafio');
  assert.equal(pickMode(store),'desafio');
  store.setItem('prisma-pour-mode','unsupported');
  assert.equal(pickMode(store),'casual');
});
