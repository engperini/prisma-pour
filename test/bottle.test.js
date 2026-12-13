import test from 'node:test';
import assert from 'node:assert/strict';
import { PALETTE } from '../docs/logic.js';
import { liquidRuns, bottleSvg, ghostBottleSvg, fillPlan, surfaceY, pourFrame, pourVisualGeometry, tiltAngle, runBoundedAnimation } from '../docs/bottle.js';

test('adjacent equal colors render as one continuous liquid region', () => {
  assert.deepEqual(liquidRuns([0,0,1,1,1,0]), [
    { color: 0, start: 0, count: 2 },
    { color: 1, start: 2, count: 3 },
    { color: 0, start: 5, count: 1 },
  ]);
  const svg = bottleSvg([0,0,1,1], 2, PALETTE);
  assert.equal((svg.match(/class="liquid-body"/g) || []).length, 2);
  assert.equal((svg.match(/class="liquid-surface"/g) || []).length, 2);
  assert.match(svg, /data-color="1"/);
});

test('ghost bottle has distinct SVG IDs so its liquid stays visible while the source is hidden', () => {
  const live = bottleSvg([0], 1, PALETTE), ghost = ghostBottleSvg([0], 1, PALETTE);
  assert.match(live, /id="clip-1"/);
  assert.match(ghost, /id="clip-ghost-1"/);
  assert.match(ghost, /clip-path="url\(#clip-ghost-1\)"/);
  assert.ok(!ghost.includes('id="clip-1"'));
});

test('external stream starts at the tilted bottle lip, not at a tube above the target', () => {
  const source = { left: 180, top: 280, width: 70, height: 180 };
  const target = { left: 60, top: 500, width: 70, height: 180 };
  const line = pourVisualGeometry(source, target);
  assert.ok(line.startY < target.top && line.startY > target.top - 65);
  assert.ok(line.endY > target.top && line.endY < target.top + 15);
  assert.ok(line.startX < line.endX); // source is to the right, tilted to the left
  assert.ok(line.length < 100);
  assert.ok(line.angle > 0);
});

test('same-column pour tilts inward instead of clipping outside the phone', () => {
  const left = { left: 60, top: 280, width: 70, height: 180 };
  const right = { left: 280, top: 280, width: 70, height: 180 };
  assert.equal(tiltAngle(left, { ...left, top: 500 }, 390), -54);
  assert.equal(tiltAngle(right, { ...right, top: 500 }, 390), 54);
  assert.ok(pourVisualGeometry(left, { ...left, top: 500 }, 390).startX < left.left + left.width/2);
});

test('animation finishes on a timer even when background tabs stop animation frames', async () => {
  let frame, fallback, cancelled = false;
  const frames = [];
  const done = runBoundedAnimation(650, t => frames.push(t), {
    now: () => 0,
    requestFrame: cb => { frame = cb; return 7; },
    cancelFrame: id => { assert.equal(id,7); cancelled = true; },
    setTimer: cb => { fallback = cb; return 8; },
    clearTimer: () => {},
  });
  fallback(); await done;
  assert.deepEqual(frames,[1]);
  assert.ok(cancelled);
  frame(1000); assert.deepEqual(frames,[1]);
});

test('visible animation progresses and finishes without a duplicate final frame', async () => {
  let frame, cleared = false;
  const frames = [];
  const done = runBoundedAnimation(650, t => frames.push(t), {
    now: () => 0,
    requestFrame: cb => { frame = cb; return 1; },
    cancelFrame: () => {},
    setTimer: () => 2,
    clearTimer: () => { cleared = true; },
  });
  frame(325); frame(650); await done;
  assert.deepEqual(frames,[.5,1]);
  assert.ok(cleared);
});

test('neck and shoulders use a single continuous glass silhouette', () => {
  const svg = bottleSvg([], 3, PALETTE);
  assert.equal((svg.match(/class="glass-outline"/g) || []).length, 1);
  assert.match(svg, /class="bottle-rim"/);
  assert.match(svg, /class="liquid-stack"/);
  assert.match(svg, /clip-path="url\(#clip-3\)"/);
  assert.equal((svg.match(/class="liquid-body"/g) || []).length, 0);
});

test('fill plan enters at the mouth and rises by the poured volume', () => {
  const plan = fillPlan(1, 2);
  assert.equal(plan.mouthY, 12);
  assert.equal(plan.startY, surfaceY(1));
  assert.equal(plan.endY, surfaceY(3));
  assert.ok(plan.endY < plan.startY);
  assert.equal(fillPlan(4, 1), null);
  assert.equal(fillPlan(0, 0), null);
});

test('incoming liquid travels down the neck before filling from the surface', () => {
  const plan = fillPlan(1, 2);
  const start = pourFrame(plan, 0);
  const arrival = pourFrame(plan, .22);
  const middle = pourFrame(plan, .62);
  const end = pourFrame(plan, 1);
  assert.equal(start.streamEnd, plan.mouthY);
  assert.equal(start.surface, plan.startY);
  assert.equal(arrival.streamEnd, plan.startY);
  assert.equal(arrival.surface, plan.startY);
  assert.ok(middle.surface < plan.startY && middle.surface > plan.endY);
  assert.equal(middle.streamEnd, middle.surface);
  assert.equal(middle.fillHeight, plan.startY - middle.surface);
  assert.equal(end.surface, plan.endY);
  assert.equal(end.fillHeight, plan.startY - plan.endY);
});
