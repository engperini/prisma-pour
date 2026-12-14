import test from 'node:test';
import assert from 'node:assert/strict';
import { replayEvents, loadRun, saveRun, newRun } from '../docs/run.js';
import { LEVELS } from '../docs/logic.js';

function storage() { const map=new Map(); return {getItem:k=>map.get(k)??null,setItem:(k,v)=>map.set(k,v)}; }

test('a new level starts a fresh eligible score with no inherited undo penalty', () => {
  assert.deepEqual(newRun(1),{level:1,startedAt:0,endedAt:0,events:[],sessionId:null,eligible:true});
});

test('replay counts every pour and undo while restoring the board', () => {
  const events=[{type:'move',from:0,to:3},{type:'undo'},{type:'hint'}];
  const state=replayEvents(LEVELS[0],events);
  assert.deepEqual(state.board,LEVELS[0]);
  assert.equal(state.pours,1);
  assert.equal(state.undos,1);
  assert.equal(state.hints,1);
  assert.equal(replayEvents(LEVELS[0],[{type:'undo'}]),null);
});

test('a saved run resumes only if its events reproduce the saved board', () => {
  const store=storage(), after=replayEvents(LEVELS[0],[{type:'move',from:0,to:3}]).board;
  const run={level:0,startedAt:12345678,endedAt:12350000,events:[{type:'move',from:0,to:3}],sessionId:'session123',eligible:true};
  saveRun(store,'casual',run);
  assert.deepEqual(loadRun(store,'casual',0,after),run);
  assert.equal(loadRun(store,'casual',0,LEVELS[0]).eligible,false);
});

test('old midgame saves cannot fabricate a score without a replay', () => {
  const store=storage(), after=replayEvents(LEVELS[0],[{type:'move',from:0,to:3}]).board;
  assert.equal(loadRun(store,'casual',0,after).eligible,false);
  assert.equal(loadRun(store,'casual',0,LEVELS[0]).eligible,true);
});
