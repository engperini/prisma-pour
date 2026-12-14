import { CAPACITY, PALETTE, copy, move, solved, solve } from './logic.js';
import { modeLevels, loadProgress, saveProgress, pickMode } from './progress.js';
import { replayEvents, loadRun, saveRun, newRun } from './run.js';
import { scoreLevel } from './scoring.js';
import { createLeaderboardClient } from './leaderboard.js';
import { LEADERBOARD_API } from './config.js';
import { bottleSvg, ghostBottleSvg, fillPlan, pourFrame, pourVisualGeometry, pourPose, corkLanding, runBoundedAnimation, settlePour, POUR_TIMING, LAYER_HEIGHT } from './bottle.js';
const $ = id => document.getElementById(id);
const el = { board: $('board'), status: $('status'), moves: $('moves'), level: $('level-display'), progress: $('progress-fill'), win: $('win'), next: $('next'), sound: $('sound'), soundIcon: $('sound-icon'), stream: $('stream') };
let mode = pickMode(localStorage);
let { level, board, moves } = loadProgress(localStorage,mode);
let run = loadRun(localStorage,mode,level,board);
const leaderboard = createLeaderboardClient({baseUrl:LEADERBOARD_API,storage:localStorage});
let pendingStart = null, leaderboardSeq = 0, rankingMode = mode;
let history = [], selected = null, busy = false, soundOn = true, audio;
try { soundOn = localStorage.getItem('prisma-pour-sound') !== 'off'; }
catch { /* Storage may be blocked in privacy mode. */ }
function save() { saveProgress(localStorage,mode,{level,board,moves}); saveRun(localStorage,mode,run); }
function currentScore(now = Date.now()) {
  if (!run.eligible) return null;
  const stats = replayEvents(modeLevels(mode)[level],run.events);
  if (!stats) return null;
  const elapsedMs = run.startedAt ? Math.max(0,(run.endedAt || now) - run.startedAt) : 0;
  return { elapsedMs, ...stats, points:scoreLevel({mode,level,elapsedMs,pours:stats.pours,undos:stats.undos,hints:stats.hints}) };
}
function refreshScore() {
  const stats = currentScore();
  const seconds = Math.floor((stats?.elapsedMs || 0) / 1000);
  $('elapsed').textContent = `${String(Math.floor(seconds / 60)).padStart(2,'0')}:${String(seconds % 60).padStart(2,'0')}`;
  $('points').textContent = stats ? String(stats.points) : '—';
  $('points').title = run.eligible ? 'Pontos estimados desta fase' : 'Reinicie esta fase antiga para ativar a pontuação';
}
function startRun() {
  if (!run.startedAt && run.eligible) {
    run.startedAt = Date.now(); saveRun(localStorage,mode,run);
    if (LEADERBOARD_API && leaderboard.identity()) {
      const targetRun = run, targetMode = mode;
      const promise = leaderboard.start(targetMode,level).then(data => {
        targetRun.sessionId = data.sessionId;
        if (run === targetRun) saveRun(localStorage,targetMode,targetRun);
      }).catch(() => {
        if (run === targetRun) $('ranking-status').textContent = 'Não foi possível iniciar a sessão do ranking. Pontos locais continuam.';
      });
      pendingStart = {run:targetRun,promise};
    }
  }
  refreshScore();
}
function recordEvent(event) {
  if (!run.eligible) return;
  if (run.events.length >= 299) { run.eligible = false; return; }
  run.events.push(event);
}
function say(message) { el.status.textContent = message; }
function updatePlayerUI() {
  const player = leaderboard.identity();
  $('player-form').hidden = !LEADERBOARD_API || Boolean(player);
  $('ranking-refresh').hidden = !LEADERBOARD_API;
  document.querySelector('.rank-note').hidden = !LEADERBOARD_API;
  $('player-status').textContent = !LEADERBOARD_API
    ? 'Ranking indisponível agora. Seus pontos continuam no jogo.'
    : player ? `Jogando como ${player.name}`
      : 'Escolha um nome para participar.';
}
async function loadLeaderboard() {
  const selectedMode = rankingMode, seq = ++leaderboardSeq;
  for (const option of ['casual','desafio']) {
    $(`ranking-${option}`).setAttribute('aria-pressed',String(selectedMode === option));
  }
  $('ranking-day').textContent = '';
  const waiting = document.createElement('li');
  waiting.textContent = LEADERBOARD_API ? 'Carregando placar…' : 'Ranking indisponível até conectar o servidor.';
  $('ranking-daily').classList.remove('is-empty');
  $('ranking-daily').replaceChildren(waiting);
  $('ranking-record').textContent = LEADERBOARD_API ? 'Carregando recorde…' : 'Recorde indisponível até conectar o servidor.';
  if (!LEADERBOARD_API) { $('ranking-status').textContent = 'Servidor do ranking não conectado.'; return; }
  $('ranking-status').textContent = 'Carregando placar…';
  try {
    const data = await leaderboard.read(selectedMode);
    if (seq !== leaderboardSeq || selectedMode !== rankingMode) return;
    $('ranking-day').textContent = new Date(`${data.day}T00:00:00Z`).toLocaleDateString('pt-BR',{timeZone:'UTC'});
    const items = data.daily.length ? data.daily.map(entry => {
      const li = document.createElement('li'), points = document.createElement('span');
      li.textContent = `${entry.name} `; points.textContent = String(entry.score);
      li.append(points); return li;
    }) : [Object.assign(document.createElement('li'),{textContent:'Ninguém pontuou hoje.'})];
    $('ranking-daily').classList.toggle('is-empty',!data.daily.length);
    $('ranking-daily').replaceChildren(...items);
    $('ranking-record').textContent = data.allTimeRecord
      ? `${data.allTimeRecord.name} · ${data.allTimeRecord.score} pontos · ${new Date(`${data.allTimeRecord.day}T00:00:00Z`).toLocaleDateString('pt-BR',{timeZone:'UTC'})}`
      : 'Ainda não há recorde.';
    $('ranking-status').textContent = '';
  } catch {
    if (seq === leaderboardSeq) {
      waiting.textContent = 'Ranking temporariamente indisponível.';
      $('ranking-record').textContent = 'Não foi possível consultar o recorde.';
      $('ranking-status').textContent = 'Ranking indisponível agora. Tente atualizar.';
    }
  }
}
function synth(kind) {
  if (!soundOn) return;
  try {
    audio ||= new (window.AudioContext || window.webkitAudioContext)();
    if (audio.state === 'suspended') audio.resume();
    const now = audio.currentTime;
    const notes = kind === 'win' ? [523,659,784,1047] : kind === 'seal' ? [587,740,988] : kind === 'error' ? [190] : kind === 'select' ? [440] : [510,720];
    notes.forEach((freq,i) => {
      const osc = audio.createOscillator(), gain = audio.createGain();
      osc.type = kind === 'error' ? 'triangle' : 'sine';
      osc.frequency.setValueAtTime(freq, now + i * .08);
      osc.frequency.exponentialRampToValueAtTime(freq * (kind === 'pour' ? .72 : 1.08), now + i * .08 + .18);
      gain.gain.setValueAtTime(.0001, now + i * .08);
      gain.gain.exponentialRampToValueAtTime(kind === 'win' ? .08 : kind === 'seal' ? .065 : .045, now + i * .08 + .016);
      gain.gain.exponentialRampToValueAtTime(.0001, now + i * .08 + .25);
      osc.connect(gain).connect(audio.destination); osc.start(now + i * .08); osc.stop(now + i * .08 + .27);
    });
  } catch { /* Playing without sound remains possible. */ }
}
function render() {
  const levels = modeLevels(mode);
  el.level.innerHTML = `${String(level + 1).padStart(2,'0')} <span>/ ${String(levels.length).padStart(2,'0')}</span>`;
  el.moves.textContent = String(moves).padStart(2,'0');
  el.progress.style.width = `${((level + 1) / levels.length) * 100}%`;
  for (const option of ['casual','desafio']) {
    const button = $(`mode-${option}`);
    button.setAttribute('aria-pressed',String(mode === option));
    button.classList.toggle('is-active',mode === option);
    button.disabled = busy;
  }
  $('mode-note').textContent = mode === 'desafio'
    ? 'Fases cada vez mais difíceis.'
    : 'Jogue no seu ritmo.';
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
    const num = document.createElement('span'); num.className = 'tube-num'; num.textContent = String(index + 1); num.setAttribute('aria-hidden','true');
    button.innerHTML = bottleSvg(b, index, PALETTE);
    button.append(shadow, num);
    button.addEventListener('click', () => choose(index));
    return button;
  }));
  $('undo').disabled = busy || !history.length;
  $('hint').disabled = busy || solved(board);
  $('restart').disabled = busy;
  el.sound.setAttribute('aria-label', soundOn ? 'Desativar som' : 'Ativar som');
  el.soundIcon.textContent = soundOn ? '♫' : '♪̸';
  refreshScore();
}
async function submitScore(targetRun,targetMode) {
  if (!LEADERBOARD_API || !leaderboard.identity() || !targetRun.eligible) return;
  if (pendingStart?.run === targetRun) await pendingStart.promise;
  if (!targetRun.sessionId) {
    if (run === targetRun) $('win-copy').textContent += ' · Não enviado: sessão indisponível.';
    return;
  }
  try {
    const result = await leaderboard.finish(targetRun.sessionId,targetRun.events);
    if (run === targetRun && mode === targetMode) {
      $('win-copy').textContent = `${result.score} pontos no ranking · ${result.pours} despejos · ${Math.floor(result.elapsedMs / 1000)} s.`;
      void loadLeaderboard();
    }
  } catch (error) {
    if (run === targetRun) $('win-copy').textContent += ` · Não enviado: ${error.message}`;
  }
}
function finish() {
  const newlySolved = run.eligible && !run.endedAt;
  if (newlySolved) { run.endedAt = Date.now(); save(); refreshScore(); }
  synth('win');
  const score = currentScore();
  $('win-copy').textContent = score
    ? `Desafio ${level + 1} resolvido em ${moves} movimentos · ${score.points} pontos locais.`
    : 'Fase concluída. Reinicie para pontuar em uma nova partida.';
  $('win-title').textContent = level === modeLevels(mode).length - 1 ? 'Você dominou as cores.' : 'Tudo em seu lugar.';
  el.next.textContent = level === modeLevels(mode).length - 1 ? 'Jogar de novo ↻' : 'Próximo desafio →';
  el.win.hidden = false; el.next.focus();
  if (newlySolved) {
    if (!leaderboard.identity() && LEADERBOARD_API) $('win-copy').textContent += ' · Salve um nome antes da próxima partida para concorrer.';
    else if (leaderboard.identity() && !run.sessionId && pendingStart?.run !== run) $('win-copy').textContent += ' · Salve o nome antes de começar e reinicie para concorrer.';
    else void submitScore(run,mode);
  }
}
function delay(ms) { return new Promise(resolve => setTimeout(resolve, ms)); }
async function animatePour(from, to, color, amount) {
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  const a = el.board.querySelector(`[data-index="${from}"]`), b = el.board.querySelector(`[data-index="${to}"]`);
  if (!a || !b) return;
  const plan = fillPlan(board[to].length, amount);
  const ar = a.getBoundingClientRect(), br = b.getBoundingClientRect();
  const ghost = a.cloneNode(true);
  ghost.querySelector('.bottle-svg').outerHTML = ghostBottleSvg(board[from], from, PALETTE);
  ghost.style.cssText = `position:fixed;left:${ar.left}px;top:${ar.top}px;width:${ar.width}px;height:${ar.height}px;margin:0;z-index:25;pointer-events:none;transform-origin:50% 24px`;
  document.body.append(ghost); a.style.visibility = 'hidden'; b.classList.add('is-receiving');
  const pose = pourPose(ar, br, innerWidth);
  ghost.animate([{transform:'translate(0,0) rotate(0deg)'},{transform:`translate(${pose.dx}px,${pose.dy}px) rotate(${pose.angle}deg)`,offset:POUR_TIMING.arrival},{transform:`translate(${pose.dx}px,${pose.dy}px) rotate(${pose.angle}deg)`,offset:POUR_TIMING.departure},{transform:'translate(0,0) rotate(0deg)'}], {duration:POUR_TIMING.duration,easing:'ease-in-out'});
  await delay(POUR_TIMING.streamDelay);
  const svg = b.querySelector('svg'), stack = svg.querySelector('.liquid-stack');
  const ns = 'http://www.w3.org/2000/svg';
  const incoming = document.createElementNS(ns,'rect');
  incoming.setAttribute('x','8'); incoming.setAttribute('width','70'); incoming.setAttribute('y',String(plan.startY)); incoming.setAttribute('height','0'); incoming.setAttribute('fill',PALETTE[color].hex);
  incoming.setAttribute('class','incoming-fill');
  const meniscus = document.createElementNS(ns,'ellipse');
  meniscus.setAttribute('cx','43'); meniscus.setAttribute('cy',String(plan.startY)); meniscus.setAttribute('rx','32'); meniscus.setAttribute('ry','4'); meniscus.setAttribute('fill',PALETTE[color].light);
  meniscus.setAttribute('class','incoming-surface'); meniscus.style.opacity = '0';
  const inside = document.createElementNS(ns,'path');
  inside.setAttribute('class','inside-stream'); inside.setAttribute('stroke',PALETTE[color].light);
  inside.setAttribute('d',`M43 ${plan.mouthY} V${plan.mouthY}`);
  const shade = stack.querySelector('rect[pointer-events="none"]');
  stack.insertBefore(incoming,shade); stack.insertBefore(meniscus,shade); stack.append(inside);
  const oldSurface = b.querySelector('.liquid-run:last-of-type .liquid-surface');
  if (board[to].at(-1) === color && oldSurface) oldSurface.style.opacity = '0';
  const sourceBody = ghost.querySelector('.liquid-run:last-of-type .liquid-body');
  const sourceSurface = ghost.querySelector('.liquid-run:last-of-type .liquid-surface');
  const sourceY = Number(sourceBody?.getAttribute('y')), sourceHeight = Number(sourceBody?.getAttribute('height'));
  const line = pourVisualGeometry(ar, br, innerWidth);
  el.stream.style.cssText = `left:${line.startX - 3}px;top:${line.startY}px;height:${line.length}px;transform:rotate(${-line.angle}deg);--stream-color:${PALETTE[color].hex}`;
  el.stream.classList.add('active'); synth('pour');
  await runBoundedAnimation(POUR_TIMING.streamDuration, t => {
    const state = pourFrame(plan,t);
    incoming.setAttribute('y',String(state.surface)); incoming.setAttribute('height',String(state.fillHeight));
    meniscus.setAttribute('cy',String(state.surface)); meniscus.style.opacity = t < .22 ? '0' : '.7';
    inside.setAttribute('d',`M43 ${plan.mouthY} V${state.streamEnd}`);
    inside.style.opacity = t === 1 ? '0' : '.85';
    if (sourceBody) {
      const spent = Math.max(0,(t-.22)/.78) * amount * LAYER_HEIGHT;
      sourceBody.setAttribute('y',String(sourceY + spent));
      sourceBody.setAttribute('height',String(Math.max(0,sourceHeight-spent)));
      sourceSurface?.setAttribute('cy',String(sourceY + spent));
    }
  });
  el.stream.classList.remove('active'); inside.remove();
  await delay(POUR_TIMING.returnDelay); ghost.remove(); a.style.visibility = ''; b.classList.remove('is-receiving');
}
async function animateCork(index) {
  const target = el.board.querySelector(`[data-index="${index}"]`);
  if (!target || matchMedia('(prefers-reduced-motion: reduce)').matches) { synth('seal'); return; }
  // The finished bottle is already rendered; reveal its permanent cap only after landing.
  const cap = target.querySelector('.cork-cap');
  if (cap) cap.style.visibility = 'hidden';
  const { centerX, top } = corkLanding(target.getBoundingClientRect());
  const cork = document.createElement('span');
  cork.className = 'cork-flight';
  cork.style.left = `${centerX - 12}px`;
  cork.style.top = `${top}px`;
  cork.setAttribute('aria-hidden','true');
  document.body.append(cork);
  cork.animate([
    { transform:'translateY(-75px) rotate(-16deg)', opacity:0 },
    { transform:'translateY(-30px) rotate(7deg)', opacity:1, offset:.6 },
    { transform:'translateY(0) rotate(0deg)', opacity:1 },
  ], { duration:550, easing:'cubic-bezier(.24,.72,.4,1.08)', fill:'forwards' });
  await delay(550); synth('seal');
  await delay(140); cork.remove();
  if (cap) cap.style.visibility = '';
}
async function choose(index) {
  if (busy || !el.win.hidden) return;
  if (selected === null) {
    if (!board[index].length) { say('Escolha primeiro um frasco com líquido.'); synth('error'); return; }
    startRun(); selected = index; render(); synth('select'); say(`Frasco ${index + 1} selecionado. Escolha o destino.`); return;
  }
  if (selected === index) { selected = null; render(); say('Seleção cancelada.'); return; }
  const result = move(board, selected, index);
  if (!result) {
    if (board[index].length) { selected = index; render(); synth('select'); say('Esse destino não combina. Outro frasco selecionado.'); }
    else { say('Não é possível despejar aí.'); synth('error'); }
    return;
  }
  busy = true; render();
  const completed = result.board[index].length === CAPACITY && result.board[index].every(c => c === result.color);
  const from = selected;
  await settlePour(
    () => animatePour(from, index, result.color, result.amount),
    () => {
      history.push(copy(board)); board = result.board; selected = null; moves++;
      recordEvent({type:'move',from,to:index}); save(); render();
    },
    completed ? () => animateCork(index) : null,
  );
  busy = false; render();
  if (solved(board)) { say('Desafio resolvido!'); finish(); }
  else say(`${result.amount} ${result.amount === 1 ? 'camada transferida' : 'camadas transferidas'}. Continue!`);
}
function restart() { if (busy) return; board = copy(modeLevels(mode)[level]); run = newRun(level); history = []; moves = 0; selected = null; el.win.hidden = true; save(); render(); say('Nível reiniciado.'); }
$('undo').addEventListener('click', () => { if (busy || !history.length) return; board = history.pop(); moves = Math.max(0,moves - 1); selected = null; recordEvent({type:'undo'}); save(); render(); say('Último movimento desfeito. A pontuação foi reduzida.'); });
$('restart').addEventListener('click', restart);
$('hint').addEventListener('click', () => {
  if (busy || solved(board)) return;
  say('Procurando um caminho…');
  setTimeout(() => {
    const hint = solve(board);
    if (!hint) { say('Não achei um caminho rápido. Desfaça ou reinicie.'); return; }
    startRun(); recordEvent({type:'hint'}); save(); refreshScore();
    const [a,b] = hint[0]; selected = a; render();
    [a,b].forEach(i => el.board.querySelector(`[data-index="${i}"]`)?.classList.add('is-hint'));
    say(`Dica: despeje do frasco ${a + 1} no ${b + 1}.`); synth('select');
  },20);
});
el.sound.addEventListener('click', () => { soundOn = !soundOn; try { localStorage.setItem('prisma-pour-sound',soundOn ? 'on':'off'); } catch {} render(); if (soundOn) synth('select'); });
function selectMode(next) {
  if (busy || mode === next) return;
  save(); mode = next; rankingMode = next;
  try { localStorage.setItem('prisma-pour-mode',mode); } catch {}
  ({ level, board, moves } = loadProgress(localStorage,mode));
  run = loadRun(localStorage,mode,level,board);
  history = []; selected = null; el.win.hidden = true;
  render(); void loadLeaderboard();
  if (solved(board)) finish();
  else say(mode === 'desafio' ? 'Modo Desafio.' : 'Modo Casual.');
}
$('mode-casual').addEventListener('click', () => selectMode('casual'));
$('mode-desafio').addEventListener('click', () => selectMode('desafio'));
$('ranking-casual').addEventListener('click', () => { rankingMode = 'casual'; void loadLeaderboard(); });
$('ranking-desafio').addEventListener('click', () => { rankingMode = 'desafio'; void loadLeaderboard(); });
$('ranking-refresh').addEventListener('click', () => void loadLeaderboard());
$('player-form').addEventListener('submit', async event => {
  event.preventDefault();
  const button = $('player-form').querySelector('button[type="submit"]');
  button.disabled = true;
  try {
    const name = $('player-name').value.trim();
    await leaderboard.register(name);
    updatePlayerUI();
    $('ranking-status').textContent = run.startedAt
      ? 'Nome salvo. Reinicie esta fase para participar do ranking.'
      : 'Nome salvo. A próxima fase concluída poderá entrar no ranking.';
  } catch (error) {
    $('player-status').textContent = error.message.includes('reserved') ? 'Este nome já está em uso. Escolha outro.' : `Não foi possível salvar o nome: ${error.message}`;
  } finally { button.disabled = false; }
});
el.next.addEventListener('click', () => { const levels = modeLevels(mode); level = (level + 1) % levels.length; board = copy(levels[level]); run = newRun(level); history = []; moves = 0; selected = null; el.win.hidden = true; save(); render(); say('Novo desafio. Boa sorte!'); el.board.querySelector('button')?.focus(); });
document.addEventListener('keydown', e => { if (e.target instanceof HTMLElement && ['INPUT','TEXTAREA'].includes(e.target.tagName)) return; const k = e.key.toLowerCase(); if (k === 'z') $('undo').click(); else if (k === 'h') $('hint').click(); else if (k === 'r') $('restart').click(); else if (k === 'escape' && selected !== null) { selected = null; render(); say('Seleção cancelada.'); } else if (/^[1-9]$/.test(k) && !e.repeat && Number(k) <= board.length) choose(Number(k)-1); });
updatePlayerUI(); render(); void loadLeaderboard(); if (solved(board)) finish();
setInterval(refreshScore,1000);
window.__prisma = { snapshot: () => ({ mode, level, board: copy(board), moves, selected, busy, run: { ...run, events:[...run.events] }, points:currentScore()?.points ?? null }) };
