import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, statSync } from 'node:fs';

test('the published game imports its nonempty logic module at a fresh path', () => {
  const app = readFileSync(new URL('../docs/app.js', import.meta.url), 'utf8');
  const bottle = readFileSync(new URL('../docs/bottle.js', import.meta.url), 'utf8');
  const logic = new URL('../docs/logic.js', import.meta.url);
  assert.match(app, /from '\.\/logic\.js'/);
  assert.match(bottle, /from '\.\/logic\.js'/);
  assert.ok(statSync(logic).size > 1000);
});
