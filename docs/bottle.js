import { CAPACITY } from './logic.js';

export const BOTTOM_Y = 216;
export const LAYER_HEIGHT = 44;
export const MOUTH_Y = 12;
export const POUR_TIMING = { duration:1300, arrival:.23, departure:.74, streamDelay:310, streamDuration:650, returnDelay:360 };

export function surfaceY(count) { return BOTTOM_Y - count * LAYER_HEIGHT; }

// Liquid is a volume: adjacent equal layers have no internal border or meniscus.
export function liquidRuns(bottle) {
  const runs = [];
  bottle.forEach((color, slot) => {
    const previous = runs.at(-1);
    if (previous?.color === color) previous.count++;
    else runs.push({ color, start: slot, count: 1 });
  });
  return runs;
}

export function fillPlan(before, amount) {
  if (!Number.isInteger(before) || !Number.isInteger(amount) || before < 0 || amount < 1 || before + amount > CAPACITY) return null;
  return { mouthY: MOUTH_Y, startY: surfaceY(before), endY: surfaceY(before + amount) };
}

export function pourFrame(plan, progress) {
  const t = Math.max(0, Math.min(1, progress));
  const travel = Math.min(1, t / .22);
  const rise = Math.max(0, (t - .22) / .78);
  const eased = 1 - Math.pow(1 - rise, 2.4);
  const surface = plan.startY + (plan.endY - plan.startY) * eased;
  return {
    streamEnd: t < .22 ? plan.mouthY + (plan.startY - plan.mouthY) * travel : surface,
    surface,
    fillHeight: plan.startY - surface,
  };
}

export async function settlePour(pour, commit, seal) {
  await pour();
  commit();
  if (seal) await seal();
}

export function runBoundedAnimation(duration, draw, options = {}) {
  const now = options.now || (() => performance.now());
  const requestFrame = options.requestFrame || (cb => requestAnimationFrame(cb));
  const cancelFrame = options.cancelFrame || (id => cancelAnimationFrame(id));
  const setTimer = options.setTimer || ((cb, ms) => setTimeout(cb, ms));
  const clearTimer = options.clearTimer || (id => clearTimeout(id));
  return new Promise(resolve => {
    let finished = false, frameId, timerId;
    const start = now();
    function finish() {
      if (finished) return;
      finished = true;
      if (frameId !== undefined) cancelFrame(frameId);
      clearTimer(timerId);
      draw(1);
      resolve();
    }
    function tick(timestamp) {
      if (finished) return;
      const t = Math.min(1,Math.max(0,(timestamp-start)/duration));
      if (t >= 1) finish();
      else { draw(t); frameId = requestFrame(tick); }
    }
    timerId = setTimer(finish, duration + 180);
    frameId = requestFrame(tick);
  });
}

export function tiltAngle(source, target, viewportWidth = 390) {
  const center = target.left + target.width / 2;
  const roomLeft = center, roomRight = viewportWidth - center;
  // The horizontal body extends away from its mouth; do not clip at the screen edge.
  const needed = source.height * .9;
  if (roomLeft < needed || roomRight < needed) return roomLeft >= roomRight ? 90 : -90;
  return source.left + source.width / 2 <= center ? 90 : -90;
}

export function pourPose(source, target, viewportWidth = 390) {
  const angle = tiltAngle(source, target, viewportWidth);
  const pivotY = 24, lipY = 8 * source.height / 226;
  const center = target.left + target.width / 2;
  const lipXOffset = (pivotY - lipY) * Math.sin(angle * Math.PI / 180);
  const lipTop = target.top - 46;
  return {
    angle,
    dx: center - source.width / 2 - lipXOffset - source.left,
    dy: lipTop - pivotY - source.top,
    lipX: center,
    lipY: lipTop,
  };
}

export function pourVisualGeometry(source, target, viewportWidth = 390) {
  const pose = pourPose(source, target, viewportWidth);
  const endY = target.top + 8 * target.height / 226;
  return { startX: pose.lipX, startY: pose.lipY, endX: pose.lipX, endY, length: endY - pose.lipY, angle: 0 };
}

export function corkLanding(target) {
  return { centerX: target.left + target.width / 2, top: target.top - 5 * target.height / 226 };
}

export function ghostBottleSvg(bottle, index, palette) {
  return bottleSvg(bottle, `ghost-${index}`, palette);
}

export function bottleSvg(bottle, index, palette) {
  const runs = liquidRuns(bottle);
  const liquid = runs.map(({ color, start, count }) => {
    const y = surfaceY(start + count), height = count * LAYER_HEIGHT;
    return `<g class="liquid-run" data-color="${color}"><rect class="liquid-body" x="8" y="${y}" width="70" height="${height}" fill="${palette[color].hex}"/><ellipse class="liquid-surface" cx="43" cy="${y}" rx="32" ry="4" fill="${palette[color].light}" opacity=".58"/></g>`;
  }).join('');
  return `<svg class="bottle-svg" viewBox="0 0 86 226" preserveAspectRatio="none" aria-hidden="true" focusable="false">
    <defs>
      <clipPath id="clip-${index}"><path d="M30 12 H56 V29 C69 34 73 40 73 49 V202 Q73 216 62 216 H24 Q13 216 13 202 V49 C13 40 17 34 30 29 Z"/></clipPath>
      <linearGradient id="glass-${index}" x1="0" x2="1"><stop stop-color="#b0eee6" stop-opacity=".21"/><stop offset=".22" stop-color="#efffff" stop-opacity=".06"/><stop offset=".7" stop-color="#091b23" stop-opacity=".25"/><stop offset="1" stop-color="#c7eff0" stop-opacity=".18"/></linearGradient>
      <linearGradient id="shade-${index}" x1="0" x2="1"><stop stop-color="#05232e" stop-opacity=".30"/><stop offset=".28" stop-color="#fff" stop-opacity=".06"/><stop offset=".75" stop-color="#071d25" stop-opacity=".09"/><stop offset="1" stop-color="#03121b" stop-opacity=".35"/></linearGradient>
    </defs>
    <path class="glass-outline" d="M29 8 Q43 5 57 8 V28 C70 32 77 38 77 49 V203 Q77 221 63 221 H23 Q9 221 9 203 V49 C9 38 16 32 29 28 Z" fill="url(#glass-${index})" stroke="#c2e4e1" stroke-opacity=".72" stroke-width="2.2"/>
    <g class="liquid-stack" clip-path="url(#clip-${index})">${liquid}<rect x="8" y="36" width="70" height="181" fill="url(#shade-${index})" pointer-events="none"/></g>
    <path d="M24 43 C17 47 17 55 17 72 V196" fill="none" stroke="#fff" stroke-opacity=".29" stroke-width="3.5" stroke-linecap="round"/>
    <path d="M64 38 C69 42 70 49 70 64 V195" fill="none" stroke="#e6f9ed" stroke-opacity=".16" stroke-width="2" stroke-linecap="round"/>
    <path d="M29 8 V27 M57 8 V27" fill="none" stroke="#d7f0e7" stroke-opacity=".60" stroke-width="2"/>
    <ellipse class="bottle-rim" cx="43" cy="8" rx="15" ry="5" fill="#233c43" stroke="#d5efe7" stroke-opacity=".8" stroke-width="2"/>
    <ellipse cx="43" cy="8" rx="12" ry="2.5" fill="#102931" opacity=".78"/>
    ${bottle.length === CAPACITY && bottle.every(c => c === bottle[0]) ? `<g class="cork-cap"><path d="M31 -5 Q43 -8 55 -5 L53 8 Q43 12 33 8 Z" fill="#bd895b" stroke="#f3c493" stroke-width="1.5"/><ellipse cx="43" cy="-5" rx="12" ry="3.5" fill="#e5b987"/><path d="M36 -1 V6 M48 -2 V6" stroke="#8c5d3e" stroke-opacity=".5"/></g>` : ''}
  </svg>`;
}
