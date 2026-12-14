import test from 'node:test';
import assert from 'node:assert/strict';
import { PALETTE } from '../docs/logic.js';
import { liquidRuns, bottleSvg, ghostBottleSvg, fillPlan, surfaceY, pourFrame, pourVisualGeometry, pourPose, corkLanding, tiltAngle, runBoundedAnimation, POUR_TIMING } from '../docs/bottle.js';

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

test('horizontal pour aligns the rotated mouth with the upright receiving mouth', () => {
  const source = { left: 180, top: 280, width: 70, height: 180 };
  const target = { left: 60, top: 500, width: 70, height: 180 };
  const pose = pourPose(source,target,390);
  const line = pourVisualGeometry(source,target,390);
  assert.equal(pose.angle,-90);
  assert.equal(line.startX,line.endX);
  assert.equal(line.endX,target.left+target.width/2);
  assert.equal(line.startY,target.top-46);
  assert.ok(line.endY > target.top);
  const lipY = 8*source.height/226;
  const radians = pose.angle*Math.PI/180;
  const mouthX = source.left+pose.dx+source.width/2-(lipY-24)*Math.sin(radians);
  const mouthY = source.top+pose.dy+24+(lipY-24)*Math.cos(radians);
  assert.ok(Math.abs(mouthX-line.startX)<.01);
  assert.ok(Math.abs(mouthY-line.startY)<.01);
  assert.equal(line.angle,0);
});

test('every target column orients a 90-degree pour inward', () => {
  const source = { left: 60, top: 260, width: 70, height: 180 };
  for (const x of [60,170,280]) {
    const target = { left:x, top:480, width:70, height:180 };
    const pose = pourPose(source,target,390);
    const line = pourVisualGeometry(source,target,390);
    assert.equal(Math.abs(pose.angle),90);
    assert.equal(line.startX,x+35);
    assert.equal(line.endX,x+35);
  }
  assert.equal(tiltAngle(source,{left:60,top:480,width:70,height:180},390),-90);
  assert.equal(tiltAngle(source,{left:280,top:480,width:70,height:180},390),90);
});

test('stream begins after the bottle is horizontal and ends before it returns', () => {
  const {duration,arrival,departure,streamDelay,streamDuration,returnDelay}=POUR_TIMING;
  assert.ok(duration*arrival <= streamDelay);
  assert.ok(streamDelay+streamDuration <= duration*departure);
  assert.ok(streamDelay+streamDuration+returnDelay >= duration);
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

test('source liquid is committed before the cork falls on a newly filled target', async () => {
  const { settlePour } = await import('../docs/bottle.js');
  assert.equal(typeof settlePour, 'function');
  let source = [2], target = [2,2,2];
  const steps = [];
  await settlePour(
    async () => { steps.push('pour'); },
    () => { source = []; target = [2,2,2,2]; steps.push('commit'); },
    async () => {
      assert.deepEqual(source, []);
      assert.deepEqual(target, [2,2,2,2]);
      steps.push('cork');
    },
  );
  assert.deepEqual(steps, ['pour','commit','cork']);
});

test('a completed monochrome bottle is sealed with a cork, but mixed bottles are not', () => {
  assert.match(bottleSvg([1,1,1,1],0,PALETTE),/class="cork-cap"/);
  assert.doesNotMatch(bottleSvg([1,1,0,1],0,PALETTE),/class="cork-cap"/);
  assert.doesNotMatch(bottleSvg([1,1,1],0,PALETTE),/class="cork-cap"/);
});

test('falling cork lands centered over the receiving mouth', () => {
  const target = {left:60,top:500,width:70,height:180};
  const landing = corkLanding(target);
  assert.equal(landing.centerX,95);
  assert.equal(landing.top,500 - 5*180/226);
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
