import test from 'node:test';
import assert from 'node:assert/strict';
import { createLeaderboardClient } from '../docs/leaderboard.js';

const id='1c9f2a64-21ad-48e2-a4b2-a319bf26d2d1';
function store() { const values=new Map(); return {getItem:k=>values.get(k)??null,setItem:(k,v)=>values.set(k,v)}; }

test('a nickname claim persists an anonymous installation key, reused for session and result', async () => {
  const storage=store(),requests=[];
  const fetchImpl=async (url,options) => { requests.push({url,body:JSON.parse(options.body)}); return {ok:true,json:async()=>({name:'Arthur',sessionId:id,score:1234})}; };
  const api=createLeaderboardClient({baseUrl:'https://example.workers.dev',storage,fetchImpl,uuid:()=>id});
  await api.register('Arthur');
  assert.deepEqual(api.identity(),{name:'Arthur',installId:id});
  const session=await api.start('casual',0);
  await api.finish(session.sessionId,[{type:'move',from:0,to:3}]);
  assert.deepEqual(requests.map(r=>r.url.split('/').at(-1)),['players','start','finish']);
  assert.ok(requests.every(r=>r.body.installId===id));
  assert.equal(requests[1].body.mode,'casual');
  assert.equal(requests[2].body.events[0].type,'move');
});

test('a conflicting nickname is not stored as the player identity', async () => {
  const storage=store();
  const api=createLeaderboardClient({baseUrl:'https://example.workers.dev',storage,uuid:()=>id,fetchImpl:async()=>({ok:false,status:409,json:async()=>({error:'Nickname already reserved'})})});
  await assert.rejects(api.register('Arthur'),/reserved/);
  assert.equal(api.identity(),null);
  assert.equal(storage.getItem('prisma-install-id'),id);
});

test('leaderboards can be read without a player name', async () => {
  const api=createLeaderboardClient({baseUrl:'https://example.workers.dev',storage:store(),fetchImpl:async url=>({ok:true,json:async()=>({day:'2026-12-14',daily:[],allTimeRecord:null,url})})});
  assert.match((await api.read('desafio')).url,/mode=desafio/);
});
