import { CAPACITY, LEVELS, PALETTE, copy, move, solved, solve, validBoard } from './engine.js';
const $ = id => document.getElementById(id);
const el = { board: $('board'), status: $('status'), moves: $('moves'), level: $('level-display'), progress: $('progress-fill'), win: $('win'), next: $('next'), sound: $('sound'), soundIcon: $('sound-icon'), stream: $('stream') };
let level = 0, board = copy(LEVELS[0]), history = [], moves = 0, selected = null, busy = false, soundOn = true, audio;
try {
  const s = JSON.parse(localStorage.getItem('prisma-pour-save') || 'null');
  if (s && Number.isInteger(s.level) && s.level >= 0 && s.level < LEVELS.length && validBoard(s.board) && JSON.stringify(s.board.flat().sort()) === JSON.stringify(LEVELS[s.level].flat().sort())) {
    level = s.level; board = s.board; moves = Number.isInteger(s.moves) && s.moves >= 0 ? s.moves : 0;
  }
  soundOn = localStorage.getItem('prisma-pour-sound') !== 'off';
} catch { /* Storage may be blocked in privacy mode. */ }
function save() { try { localStorage.setItem('prisma-pour-save', JSON.stringify({ level, board, moves })); } catch {} }
function say(message) { el.status.textContent = message; }
function synth(kind) {
  if (!soundOn) return;
  try {
    audio ||= new (window.AudioContext || window.webkitAudioContext)();
    if (audio.state === 'suspended') audio.resume();
    const now = audio.currentTime;
    const notes = kind === 'win' ? [523,659,784,1047] : kind === 'error' ? [190] : kind === 'select' ? [440] : [510,720];
    notes.forEach((freq,i) => {
      const osc = audio.createOscillator(), gain = audio.createGain();
      osc.type = kind === 'error' ? 'triangle' : 'sine';
      osc.frequency.setValueAtTime(freq, now + i * .08);
      osc.frequency.exponentialRampToValueAtTime(freq * (kind === 'pour' ? .72 : 1.08), now + i * .08 + .18);
      gain.gain.setValueAtTime(.0001, now + i * .08);
      gain.gain.exponentialRampToValueAtTime(kind === 'win' ? .08 : .045, now + i * .08 + .016);
      gain.gain.exponentialRampToValueAtTime(.0001, now + i * .08 + .25);
      osc.connect(gain).connect(audio.destination); osc.start(now + i * .08); osc.stop(now + i * .08 + .27);
    });
  } catch { /* Playing without sound remains possible. */ }
}
function render() {
  el.level.innerHTML = `${String(level + 1).padStart(2,'0')} <span>/ ${String(LEVELS.length).padStart(2,'0')}</span>`;
  el.moves.textContent = String(moves).padStart(2,'0');
  el.progress.style.width = `${((level + 1) / LEVELS.length) * 100}%`;
  el.board.style.setProperty('--columns', board.length);
  el.board.style.setProperty('--mobile-columns', board.length > 6 ? 4 : 3);
  el.board.replaceChildren(...board.map((b, index) => {
    const button = document.createElement('button'); button.type = 'button';
    button.className = 'tube' + (selected === index ? ' is-selected' : '');
    button.dataset.index = index;
    button.setAttribute('aria-label', `Frasco ${index + 1}: ${b.length ? b.map(c => PALETTE[c].name).join(', ') : 'vazio'}${selected === index ? ', selecionado' : ''}`);
    button.setAttribute('aria-pressed', String(selected === index));
    button.title = `Frasco ${index + 1}`;
    const shadow = document.createElement('span'); shadow.className = 'tube-shadow';
    const neck = document.createElement('span'); neck.className = 'neck';
    const rim = document.createElement('span'); rim.className = 'rim';
    const vessel = document.createElement('span'); vessel.className = 'vessel';
    const num = document.createElement('span'); num.className = 'tube-num'; num.textContent = String(index + 1); num.setAttribute('aria-hidden','true');
    b.forEach((color, slot) => {
      const layer = document.createElement('span'); layer.className = 'liquid'; layer.setAttribute('aria-hidden','true');
      layer.style.cssText = `--slot:${slot};--color:${PALETTE[color].hex};--light:${PALETTE[color].light};--dark:color-mix(in srgb, ${PALETTE[color].hex} 65%, #12232c)`;
      vessel.append(layer);
    });
    button.append(shadow,neck,vessel,rim,num);
    button.addEventListener('click', () => choose(index));
    return button;
  }));
  $('undo').disabled = busy || !history.length;
  $('hint').disabled = busy || solved(board);
  $('restart').disabled = busy;
  el.sound.setAttribute('aria-label', soundOn ? 'Desativar som' : 'Ativar som');
  el.soundIcon.textContent = soundOn ? '♫' : '♪̸';
}
function finish() {
  synth('win');
  $('win-copy').textContent = `Desafio ${level + 1} resolvido em ${moves} ${moves === 1 ? 'movimento' : 'movimentos'}.`;
  $('win-title').textContent = level === LEVELS.length - 1 ? 'Você dominou as cores.' : 'Tudo em seu lugar.';
  el.next.textContent = level === LEVELS.length - 1 ? 'Jogar de novo ↻' : 'Próximo desafio →';
  el.win.hidden = false; el.next.focus();
}
function delay(ms) { return new Promise(resolve => setTimeout(resolve, ms)); }
async function animatePour(from, to, color) {
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  const a = el.board.querySelector(`[data-index="${from}"]`), b = el.board.querySelector(`[data-index="${to}"]`);
  if (!a || !b) return;
  const ar = a.getBoundingClientRect(), br = b.getBoundingClientRect();
  const ghost = a.cloneNode(true); ghost.removeAttribute('id'); ghost.style.cssText = `position:fixed;left:${ar.left}px;top:${ar.top}px;width:${ar.width}px;height:${ar.height}px;margin:0;z-index:25;pointer-events:none;transform-origin:50% 24px`;
  document.body.append(ghost); a.style.visibility = 'hidden'; b.classList.add('is-receiving');
  const dx = br.left - ar.left, dy = br.top - ar.top - 65, angle = dx >= 0 ? 55 : -55;
  ghost.animate([{transform:'translate(0,0) rotate(0deg)'},{transform:`translate(${dx}px,${dy}px) rotate(${angle}deg)`,offset:.38},{transform:`translate(${dx}px,${dy}px) rotate(${angle}deg)`,offset:.72},{transform:'translate(0,0) rotate(0deg)'}], {duration:630,easing:'ease-in-out'});
  await delay(215);
  const midX = br.left + br.width / 2, midY = br.top + 34, startY = br.top - 20;
  el.stream.style.cssText = `left:${midX - 3}px;top:${startY}px;height:${Math.max(20,midY-startY)}px;--stream-color:${PALETTE[color].hex}`;
  el.stream.classList.add('active'); synth('pour');
  await delay(245); el.stream.classList.remove('active');
  await delay(170); ghost.remove(); a.style.visibility = ''; b.classList.remove('is-receiving');
}
async function choose(index) {
  if (busy || !el.win.hidden) return;
  if (selected === null) {
    if (!board[index].length) { say('Escolha primeiro um frasco com líquido.'); synth('error'); return; }
    selected = index; render(); synth('select'); say(`Frasco ${index + 1} selecionado. Escolha o destino.`); return;
  }
  if (selected === index) { selected = null; render(); say('Seleção cancelada.'); return; }
  const result = move(board, selected, index);
  if (!result) {
    if (board[index].length) { selected = index; render(); synth('select'); say('Esse destino não combina. Outro frasco selecionado.'); }
    else { say('Não é possível despejar aí.'); synth('error'); }
    return;
  }
  busy = true; render();
  await animatePour(selected, index, result.color);
  history.push(copy(board)); board = result.board; selected = null; moves++; busy = false; save(); render();
  if (solved(board)) { say('Desafio resolvido!'); finish(); }
  else say(`${result.amount} ${result.amount === 1 ? 'camada transferida' : 'camadas transferidas'}. Continue!`);
}
function restart() { if (busy) return; board = copy(LEVELS[level]); history = []; moves = 0; selected = null; el.win.hidden = true; save(); render(); say('Nível reiniciado.'); }
$('undo').addEventListener('click', () => { if (busy || !history.length) return; board = history.pop(); moves = Math.max(0,moves - 1); selected = null; save(); render(); say('Último movimento desfeito.'); });
$('restart').addEventListener('click', restart);
$('hint').addEventListener('click', () => {
  if (busy || solved(board)) return;
  say('Procurando um caminho…');
  setTimeout(() => {
    const hint = solve(board);
    if (!hint) { say('Não achei um caminho rápido. Desfaça ou reinicie.'); return; }
    const [a,b] = hint[0]; selected = a; render();
    [a,b].forEach(i => el.board.querySelector(`[data-index="${i}"]`)?.classList.add('is-hint'));
    say(`Dica: despeje do frasco ${a + 1} no ${b + 1}.`); synth('select');
  },20);
});
el.sound.addEventListener('click', () => { soundOn = !soundOn; try { localStorage.setItem('prisma-pour-sound',soundOn ? 'on':'off'); } catch {} render(); if (soundOn) synth('select'); });
el.next.addEventListener('click', () => { level = (level + 1) % LEVELS.length; board = copy(LEVELS[level]); history = []; moves = 0; selected = null; el.win.hidden = true; save(); render(); say('Novo desafio. Boa sorte!'); el.board.querySelector('button')?.focus(); });
document.addEventListener('keydown', e => { if (e.target instanceof HTMLElement && ['INPUT','TEXTAREA'].includes(e.target.tagName)) return; const k = e.key.toLowerCase(); if (k === 'z') $('undo').click(); else if (k === 'h') $('hint').click(); else if (k === 'r') $('restart').click(); else if (k === 'escape' && selected !== null) { selected = null; render(); say('Seleção cancelada.'); } else if (/^[1-7]$/.test(k) && !e.repeat && Number(k) <= board.length) choose(Number(k)-1); });
render(); if (solved(board)) finish();
window.__prisma = { snapshot: () => ({ level, board: copy(board), moves, selected, busy }) };
