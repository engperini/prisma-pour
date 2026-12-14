import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, statSync } from 'node:fs';

test('the public interface offers explicit casual and growing-challenge controls', () => {
  const html = readFileSync(new URL('../docs/index.html', import.meta.url),'utf8');
  const app = readFileSync(new URL('../docs/app.js', import.meta.url),'utf8');
  for (const mode of ['casual','desafio']) {
    assert.match(html,new RegExp(`id="mode-${mode}"`));
    assert.match(app,new RegExp(`mode-${mode}`));
  }
  assert.match(app,/loadProgress/);
});

test('a completed pour triggers the falling cork and a separate fill sound', () => {
  const app = readFileSync(new URL('../docs/app.js', import.meta.url),'utf8');
  assert.match(app,/animateCork\(/);
  assert.match(app,/synth\('seal'\)/);
});

test('the game commits the moved liquid before animating the cork', () => {
  const app = readFileSync(new URL('../docs/app.js', import.meta.url),'utf8');
  assert.match(app,/await settlePour\(/);
});

test('the page displays a live time and score rather than only moves', () => {
  const html=readFileSync(new URL('../docs/index.html',import.meta.url),'utf8');
  const app=readFileSync(new URL('../docs/app.js',import.meta.url),'utf8');
  assert.match(html,/id="elapsed"/);
  assert.match(html,/id="points"/);
  assert.match(app,/scoreLevel\(/);
  assert.match(app,/saveRun\(/);
});

test('both modes expose a named daily ranking and all-time record', () => {
  const html=readFileSync(new URL('../docs/index.html',import.meta.url),'utf8');
  const app=readFileSync(new URL('../docs/app.js',import.meta.url),'utf8');
  for (const id of ['player-name','player-form','ranking-daily','ranking-record']) assert.match(html,new RegExp(`id="${id}"`));
  assert.match(app,/createLeaderboardClient/);
  assert.match(app,/loadLeaderboard\(/);
});

test('players can find and choose each ranking without switching the game', () => {
  const html=readFileSync(new URL('../docs/index.html',import.meta.url),'utf8');
  assert.match(html,/href="#ranking"/);
  assert.match(html,/<section class="ranking" id="ranking"/);
  assert.match(html,/id="ranking-casual"/);
  assert.match(html,/id="ranking-desafio"/);
  assert.match(html,/<h4>Recorde<\/h4>/);
  assert.match(html,/<details class="rank-note"/);
});

test('the game mode hint stays short and player-facing', () => {
  const app=readFileSync(new URL('../docs/app.js',import.meta.url),'utf8');
  assert.match(app,/Fases cada vez mais difíceis\./);
  assert.doesNotMatch(app,/blocos a unir/);
  assert.doesNotMatch(app,/Desafio crescente: cores e blocos/);
});

test('an empty ranking has no numbered placeholder', () => {
  const app=readFileSync(new URL('../docs/app.js',import.meta.url),'utf8');
  assert.match(app,/classList\.toggle\('is-empty',!data\.daily\.length\)/);
});

test('published origin points to the verified HTTPS D1 Worker', async () => {
  const previous = globalThis.location;
  try {
    globalThis.location = {hostname:'engperini.github.io'};
    const {LEADERBOARD_API} = await import(`../docs/config.js?verified=${Date.now()}`);
    assert.equal(LEADERBOARD_API,'https://prisma-pour-leaderboard.engperini-prisma-pour.workers.dev');
  } finally { if (previous === undefined) delete globalThis.location; else globalThis.location = previous; }
});

test('the published game imports its nonempty logic module at a fresh path', () => {
  const app = readFileSync(new URL('../docs/app.js', import.meta.url), 'utf8');
  const bottle = readFileSync(new URL('../docs/bottle.js', import.meta.url), 'utf8');
  const logic = new URL('../docs/logic.js', import.meta.url);
  assert.match(app, /from '\.\/logic\.js'/);
  assert.match(bottle, /from '\.\/logic\.js'/);
  assert.ok(statSync(logic).size > 1000);
});
