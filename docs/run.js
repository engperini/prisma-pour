import { copy, move, solved } from './logic.js';
import { modeLevels } from './progress.js';

export function replayEvents(initial,events) {
  if (!Array.isArray(events) || events.length > 300) return null;
  let board=copy(initial), pours=0, undos=0, hints=0;
  const history=[];
  for (const event of events) {
    if (!event || typeof event !== 'object') return null;
    if (event.type === 'move') {
      if (solved(board)) return null;
      const result=move(board,event.from,event.to);
      if (!result) return null;
      history.push(board); board=result.board; pours++;
    } else if (event.type === 'undo') {
      if (!history.length) return null;
      board=history.pop(); undos++;
    } else if (event.type === 'hint') {
      if (solved(board)) return null;
      hints++;
    } else return null;
  }
  return {board,pours,undos,hints};
}

export function newRun(level) { return {level,startedAt:0,endedAt:0,events:[],sessionId:null,eligible:true}; }

export function loadRun(storage,mode,level,board) {
  const initial=modeLevels(mode)[level];
  const fresh={...newRun(level),eligible:JSON.stringify(board)===JSON.stringify(initial)};
  try {
    const saved=JSON.parse(storage.getItem(`prisma-pour-run-${mode}`) || 'null');
    if (!saved || saved.level!==level || !Number.isSafeInteger(saved.startedAt) || saved.startedAt<0 ||
        !Array.isArray(saved.events) || (saved.sessionId!==null && typeof saved.sessionId!=='string')) return fresh;
    const replay=replayEvents(initial,saved.events);
    if (!replay || JSON.stringify(replay.board)!==JSON.stringify(board)) return {...fresh,eligible:false};
    return {level,startedAt:saved.startedAt,endedAt:Number.isSafeInteger(saved.endedAt) && saved.endedAt>=saved.startedAt ? saved.endedAt : 0,events:saved.events,sessionId:saved.sessionId,eligible:saved.eligible===true};
  } catch { return fresh; }
}

export function saveRun(storage,mode,{level,startedAt,endedAt,events,sessionId,eligible}) {
  try { storage.setItem(`prisma-pour-run-${mode}`,JSON.stringify({level,startedAt,endedAt,events,sessionId,eligible})); }
  catch { /* Can still play when storage is disabled. */ }
}
