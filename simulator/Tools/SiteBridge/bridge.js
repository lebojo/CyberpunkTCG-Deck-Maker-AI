(() => {
  if (window.__bridge) return 'already';
  const B = window.__bridge = { inb: [], out: [], ws: null, revs: [] };
  const td = new TextDecoder(), te = new TextEncoder();
  B.decode = (bytes, start) => {
    const b = bytes instanceof Uint8Array ? bytes : Uint8Array.from(bytes); const dv = new DataView(b.buffer, b.byteOffset, b.byteLength); let i = start || 0; const recs = {};
    const str = n => { const s = td.decode(b.subarray(i, i + n)); i += n; return s; };
    const arr = n => { const a = []; for (let k = 0; k < n; k++) a.push(r()); return a; };
    const map = n => { const o = {}; for (let k = 0; k < n; k++) { const key = r(); o[key] = r(); } return o; };
    function r() {
      const c = b[i++];
      if (c < 0x80) { if (recs[c]) { const o = {}; for (const k of recs[c]) o[k] = r(); return o; } return c; }
      if (c < 0x90) return map(c & 15); if (c < 0xa0) return arr(c & 15); if (c < 0xc0) return str(c & 31); if (c >= 0xe0) return c - 256;
      switch (c) {
        case 0xc0: return null; case 0xc2: return false; case 0xc3: return true;
        case 0xc4: { const n = b[i++]; i += n; return null; } case 0xc5: { const n = dv.getUint16(i); i += 2 + n; return null; }
        case 0xca: { const v = dv.getFloat32(i); i += 4; return v; } case 0xcb: { const v = dv.getFloat64(i); i += 8; return v; }
        case 0xcc: return b[i++]; case 0xcd: { const v = dv.getUint16(i); i += 2; return v; } case 0xce: { const v = dv.getUint32(i); i += 4; return v; }
        case 0xcf: { const v = Number(dv.getBigUint64(i)); i += 8; return v; }
        case 0xd0: return dv.getInt8(i++); case 0xd1: { const v = dv.getInt16(i); i += 2; return v; } case 0xd2: { const v = dv.getInt32(i); i += 4; return v; }
        case 0xd3: { const v = Number(dv.getBigInt64(i)); i += 8; return v; }
        case 0xd9: return str(b[i++]); case 0xda: { const n = dv.getUint16(i); i += 2; return str(n); } case 0xdb: { const n = dv.getUint32(i); i += 4; return str(n); }
        case 0xdc: { const n = dv.getUint16(i); i += 2; return arr(n); } case 0xdd: { const n = dv.getUint32(i); i += 4; return arr(n); }
        case 0xde: { const n = dv.getUint16(i); i += 2; return map(n); } case 0xdf: { const n = dv.getUint32(i); i += 4; return map(n); }
        case 0xd4: { const t = b[i++]; const d = b[i++]; if (t === 0x72) { const keys = r(); recs[d] = keys; const o = {}; for (const k of keys) o[k] = r(); return o; } return null; }
        default: throw new Error('msgpack ' + c.toString(16) + ' @' + (i - 1));
      }
    }
    const out = []; while (i < b.length) out.push(r()); return out;
  };
  B.encode = v => {
    const out = []; const u16 = n => out.push(n >> 8, n & 255); const u32 = n => out.push(n >>> 24, (n >> 16) & 255, (n >> 8) & 255, n & 255);
    function w(x) {
      if (x === null || x === undefined) out.push(0xc0); else if (x === true) out.push(0xc3); else if (x === false) out.push(0xc2);
      else if (typeof x === 'number') {
        if (Number.isInteger(x) && x >= 0 && x < 128) out.push(x); else if (Number.isInteger(x) && x < 0 && x >= -32) out.push(256 + x);
        else if (Number.isInteger(x) && x >= 0 && x < 65536) { out.push(0xcd); u16(x); } else if (Number.isInteger(x) && Math.abs(x) < 2147483648) { out.push(0xd2); u32(x >>> 0); }
        else { const d = new DataView(new ArrayBuffer(8)); d.setFloat64(0, x); out.push(0xcb, ...new Uint8Array(d.buffer)); }
      } else if (typeof x === 'string') { const s = te.encode(x); if (s.length < 32) out.push(0xa0 | s.length); else if (s.length < 256) out.push(0xd9, s.length); else { out.push(0xda); u16(s.length); } out.push(...s); }
      else if (Array.isArray(x)) { if (x.length < 16) out.push(0x90 | x.length); else { out.push(0xdc); u16(x.length); } x.forEach(w); }
      else { const ks = Object.keys(x).filter(k => x[k] !== undefined); if (ks.length < 16) out.push(0x80 | ks.length); else { out.push(0xde); u16(ks.length); } ks.forEach(k => { w(k); w(x[k]); }); }
    }
    w(v); return out;
  };
  B.state = null; B.rev = null; B.errors = [];
  B.apply = v => {
    if (v[0] === 'snapshot') { B.state = v[1].state; B.rev = v[1].snapshotRevision; return; }
    if (v[0] !== 'snapshot_patch' || !B.state) return;
    const p = v[1]; if (p.baseSnapshotRevision !== B.rev) B.errors.push(B.rev + '->' + p.baseSnapshotRevision);
    for (const op of p.patch) {
      let o = B.state; const path = op.path; const n = op.op === 'splice' ? path.length : path.length - 1;
      for (let k = 0; k < n; k++) { if (o[path[k]] == null) o[path[k]] = (op.op === 'splice' && k === n - 1) || typeof path[k + 1] === 'number' ? [] : {}; o = o[path[k]]; }
      const last = path[path.length - 1];
      if (op.op === 'set') o[last] = op.value;
      else if (op.op === 'delete') { if (Array.isArray(o)) o.splice(last, 1); else delete o[last]; }
      else if (op.op === 'splice') o.splice(op.index, op.deleteCount, ...(op.values || []));
      else B.errors.push('op ' + op.op);
    }
    B.rev = p.snapshotRevision;
  };
  const onBytes = (u8, list) => { let v = null; try { v = B.decode(u8, 1); } catch (e) { B.errors.push(String(e)); } list.push({ ts: Date.now(), code: u8[0], v }); if (list === B.inb && v) B.apply(v); };
  const W = window.WebSocket;
  window.WebSocket = function (url, p) {
    const ws = p === undefined ? new W(url) : new W(url, p);
    if (String(url).includes('game-servers')) {
      B.ws = ws;
      ws.addEventListener('message', ev => { const d = ev.data; if (d instanceof ArrayBuffer) onBytes(new Uint8Array(d), B.inb); else if (d instanceof Blob) d.arrayBuffer().then(x => onBytes(new Uint8Array(x), B.inb)); });
      const send = ws.send.bind(ws);
      ws.send = d => { try { const u8 = d instanceof ArrayBuffer ? new Uint8Array(d) : ArrayBuffer.isView(d) ? new Uint8Array(d.buffer, d.byteOffset, d.byteLength) : null; if (u8) onBytes(u8, B.out); } catch (e) {} return send(d); };
    }
    return ws;
  };
  window.WebSocket.prototype = W.prototype;
  Object.assign(window.WebSocket, { CONNECTING: 0, OPEN: 1, CLOSING: 2, CLOSED: 3 });
  B.send = (type, payload) => { const body = payload === undefined ? { type } : { type, payload }; B.ws.send(new Uint8Array([13, ...B.encode('action'), ...B.encode(body)]).buffer); };
  B.slim = v => JSON.parse(JSON.stringify(v, (k, x) => ['imageUrl', 'accent', 'stripe', 'cosmetics', 'text', 'altArtId', 'altArtLabel', 'isAltArt', 'reconnectRecoveryToken', 'supporterProfile', 'chat', 'testTools', 'tutorial'].includes(k) ? undefined : x));
  B.actionsSent = () => B.out.filter(m => m.v && m.v[0] === 'action').map(m => m.v[1]);
  B.log = (tag, s) => { for (let k = 0; k < s.length; k += 3800) console.log(tag + ' ' + (k / 3800) + ' ' + s.slice(k, k + 3800)); return Math.ceil(s.length / 3800); };

  B.openRelay = () => { B.relay = window.open('http://127.0.0.1:8765/relay', 'simcore-relay', 'width=420,height=360'); return B.relay; };
  const relayButton = Object.assign(document.createElement('button'), { id: 'ai-relay-button', textContent: 'Ouvrir le relais IA' });
  Object.assign(relayButton.style, { position: 'fixed', right: '12px', bottom: '12px', zIndex: 99999, padding: '8px 12px', background: '#33e1ff', color: '#08101a', border: 'none', borderRadius: '8px', font: 'bold 12px system-ui', cursor: 'pointer' });
  relayButton.onclick = () => { B.openRelay(); relayButton.textContent = 'Relais IA ouvert'; };
  document.body.appendChild(relayButton);
  return 'installed';
})();

window.__bridge.installPilot = (() => {
  const B = window.__bridge;
  if (!B) return 'bridge missing';
  const prev = B.pilot, matchId = B.state && B.state.room && B.state.room.matchId;
  if (prev) prev.stop();
  const P = B.pilot = { running: true, memo: prev && prev.matchId === matchId ? prev.memo : null, lastRev: -1, sentAt: 0, history: prev && prev.matchId === matchId ? prev.history : [], errors: 0, matchId, seenRev: null, revAt: Date.now(), watch: 0, errorTurn: null };
  const pause = () => new Promise(r => setTimeout(r, 500 + Math.random() * 4500));
  const RELAY = 'http://127.0.0.1:8765';
  const WATCHDOG_MS = 40000, LAST_RESORT_MS = 75000, ASK_MS = 30000, WATCHDOG_ASK_MS = 8000;
  B.waiting = B.waiting || {};
  if (!B.relayListener) {
    B.relayListener = true;
    window.addEventListener('message', ev => {
      if (ev.origin !== RELAY || !ev.data) return;
      if (ev.data.relayReady) B.relayReady = true;
      const w = ev.data.relayId && B.waiting[ev.data.relayId];
      if (w) { delete B.waiting[ev.data.relayId]; ev.data.error ? w.reject(new Error(ev.data.error)) : w.resolve(ev.data.answer); }
    });
  }
  B.ask = (body, ms = ASK_MS, path) => new Promise((resolve, reject) => {
    if (!B.relay || B.relay.closed) return reject(new Error('fenêtre relais fermée'));
    const relayId = Math.random().toString(36).slice(2);
    B.waiting[relayId] = { resolve, reject };
    setTimeout(() => { if (B.waiting[relayId]) { delete B.waiting[relayId]; reject(new Error('relais sans réponse')); } }, ms);
    B.relay.postMessage(path ? { relayId, path, body } : { relayId, body }, RELAY);
  });
  const box = document.getElementById('ai-pilot') || document.body.appendChild(Object.assign(document.createElement('div'), { id: 'ai-pilot' }));
  Object.assign(box.style, { position: 'fixed', left: '12px', bottom: '12px', zIndex: 99999, maxWidth: '380px', padding: '10px 12px', background: 'rgba(8,12,20,.92)', color: '#e8f6ff', font: '12px/1.4 system-ui', border: '1px solid #33e1ff', borderRadius: '8px', pointerEvents: 'none', whiteSpace: 'pre-wrap' });
  const show = text => { box.textContent = 'IA SimCore\n' + text; };
  const me = s => s.self && s.self.playerId;
  const ownActions = s => {
    const p = s.players && s.players[me(s)];
    if (!p) return [];
    const cards = [...(p.hand || []), ...(p.field || []), ...(p.legends || []), ...(p.eddies || [])];
    return cards.flatMap(c => [...(c.actions || []), ...(c.attachments || []).flatMap(a => a.actions || [])]);
  };
  const needsDecision = s => {
    if (!s || !s.game || !s.controls) return false;
    if (s.game.winnerId) return false;
    const c = s.controls, id = me(s), p = s.players && s.players[id];
    if (c.canChooseTurnOrder || c.canKeepOpeningHand) return true;
    if (c.pending && c.pending.actorId === id && (c.pending.actions || []).length > 0) return true;
    if (c.pending && c.pending.actorId !== id) return false;
    if (p && p.dicePool && p.dicePool.some(d => d.canRoll)) return true;
    if (s.game.activePlayerId !== id || s.game.turnStep === 'ready_roll') return false;
    const step = ['play', 'attack'].includes(s.game.turnStep);
    return (step && (c.primaryActions || []).length > 0) || !!c.requiredAttacker || ((step || !s.game.turnStep) && ownActions(s).length > 0);
  };
  const ourMove = s => {
    if (!s || !s.game || !s.controls || s.game.winnerId) return false;
    const c = s.controls, id = me(s);
    if (c.canChooseTurnOrder || c.canKeepOpeningHand) return true;
    if (c.pending) return c.pending.actorId === id;
    return s.game.activePlayerId === id;
  };
  const safeFallback = s => {
    const c = s.controls || {}, id = me(s), p = (s.players || {})[id] || {};
    if (c.canChooseTurnOrder) return { type: 'choose_turn_order', payload: { choice: 'first' } };
    if (c.canKeepOpeningHand) return { type: 'keep_starting_hand', payload: {} };
    const pend = c.pending && c.pending.actorId === id ? c.pending.actions || [] : [];
    if (pend.length) {
      return pend.find(a => ['pass_defense', 'finish_pending_choice'].includes(a.type))
        || pend.find(a => a.type === 'choose_attack_target' && a.payload && a.payload.targetType === 'player')
        || pend.find(a => !/cancel/i.test(a.type)) || pend[0];
    }
    const roll = (p.dicePool || []).find(d => d.canRoll);
    if (roll) return { type: 'roll_die', payload: { dieId: roll.id } };
    const prim = c.primaryActions || [];
    const end = prim.find(a => a.type === 'end_turn');
    if (end) return end;
    const required = JSON.stringify(c.requiredAttacker || '');
    const declares = (p.field || []).flatMap(card => (card.actions || []).filter(a => a.type === 'declare_attack').map(a => ({ card, a })));
    const forced = declares.find(x => required.includes(x.card.id)) || declares[0];
    return forced ? forced.a : prim[0] || null;
  };
  const slimOf = s => B.slim({ game: s.game, players: s.players, controls: s.controls, self: s.self });
  const report = (kind, s, extra) => { B.ask({ kind, matchId: s && s.room && s.room.matchId, rev: B.rev, state: s ? slimOf(s) : null, last: P.history[P.history.length - 1] || null, ...extra }, 10000, '/stuck').catch(() => {}); };
  const stateSig = s => {
    if (!s || !s.game) return null;
    const p = (s.players || {})[me(s)] || {};
    return JSON.stringify([s.game.turnNumber, s.game.turnStep, s.game.activePlayerId, s.controls, p.soldCardThisTurn, p.calledLegendThisTurn, (p.hand || []).map(c => c.id), (p.eddies || []).length, Object.values(s.players || {}).map(q => (q.gigDice || []).length)]);
  };
  const sendAction = (action, reason, ms) => {
    P.sentSig = stateSig(B.state);
    B.send(action.type, action.payload);
    P.sentAt = Date.now();
    P.history.push({ rev: B.rev, type: action.type, label: action.label, reason, ms });
    show((reason || action.type) + '\n(' + action.type + (ms === undefined ? '' : ', ' + ms + ' ms') + ')');
    console.log('PILOT ' + action.type + ' | ' + reason);
  };
  const lastServerError = () => { const m = B.inb[B.inb.length - 1]; return m && m.v && m.v[0] === 'snapshot_patch' && m.v[1].ok === false ? m.v[1].error : null; };
  const watchdog = async s => {
    const idle = Date.now() - Math.max(P.revAt, P.sentAt), stale = Date.now() - P.revAt;
    if (!ourMove(s) || stale < WATCHDOG_MS) return false;
    if (P.watch === 0 && idle >= WATCHDOG_MS) {
      P.watch = 1;
      console.log('PILOT chien de garde : aucune action depuis ' + Math.round(idle / 1000) + ' s');
      report('watchdog', s, { idleMs: idle, needsDecision: needsDecision(s) });
      let answer = null;
      try { answer = await B.ask({ state: slimOf(s), memo: P.memo, matchId: s.room && s.room.matchId, watchdog: true }, WATCHDOG_ASK_MS); } catch (e) { console.log('PILOT chien de garde : relais ' + e.message); }
      if (!P.running) return true;
      const action = (answer && answer.action) || safeFallback(s);
      if (action) sendAction(action, 'Chien de garde : ' + ((answer && answer.action && answer.reason) || 'action de repli'), answer && answer.ms);
      return true;
    }
    if (P.watch === 1 && stale >= LAST_RESORT_MS && idle >= 10000) {
      P.watch = 2;
      const action = safeFallback(s);
      report('last_resort', s, { idleMs: stale, fallback: action });
      if (action) sendAction(action, 'Chien de garde : repli de dernier recours');
      return true;
    }
    return false;
  };
  const tick = async () => {
    if (!P.running) return;
    const s = B.state;
    try {
      if (s && s.game && s.game.winnerId) { show('Partie terminée : ' + (s.game.winnerLabel || s.game.winnerId)); P.running = false; return; }
      const signature = s && s.game ? JSON.stringify([s.game.turnNumber, s.game.turnStep, s.game.activePlayerId, s.controls]) : null;
      if (signature !== P.seenRev) { P.seenRev = signature; P.revAt = Date.now(); P.watch = 0; }
      if (s && s.game && s.game.turnNumber !== P.errorTurn) { P.errorTurn = s.game.turnNumber; P.errors = 0; }
      const refused = lastServerError();
      if (refused && B.inb[B.inb.length - 1].ts > P.sentAt && P.sentAt > 0 && P.refusedAt !== B.inb[B.inb.length - 1].ts) {
        P.refusedAt = B.inb[B.inb.length - 1].ts;
        P.errors += 1;
        console.log('PILOT refus ' + refused);
        show('Refusé par le serveur : ' + refused);
        report('refused', s, { error: refused, errors: P.errors });
        const fallback = safeFallback(s);
        if (P.errors > 8 || !fallback) { P.running = false; P.stuckAt = Date.now(); show('Arrêt après refus : ' + refused); return; }
        await pause();
        if (!P.running) return;
        sendAction(fallback, 'Repli après refus : ' + refused);
        P.memo = null;
      } else if (await watchdog(s)) {
      } else if (needsDecision(s) && B.rev !== P.lastRev && Date.now() - P.sentAt > 600 && (P.sentSig === undefined || stateSig(s) !== P.sentSig || Date.now() - P.sentAt > 4000)) {
        P.lastRev = B.rev;
        const answer = await B.ask({ state: slimOf(s), memo: P.memo, matchId: s.room && s.room.matchId });
        if ('memo' in answer) P.memo = answer.memo;
        if (answer.action) {
          await pause();
          if (!P.running) return;
          sendAction(answer.action, answer.reason, answer.ms);
        } else show(answer.reason || 'rien à décider');
      }
    } catch (e) {
      show('Erreur : ' + e.message);
      console.log('PILOT erreur ' + e.message);
      P.lastRev = -1;
    }
    P.timer = setTimeout(tick, 400);
  };
  P.stop = () => { P.running = false; clearTimeout(P.timer); show('Pilote arrêté'); };
  show('Pilote démarré');
  tick();
  return 'pilot started';
});

window.__bridge.autoplay = ((maxGames = Infinity) => {
  const B = window.__bridge;
  const old = B.loop;
  if (old) old.stop();
  const L = B.loop = { running: true, games: old ? old.games : [], saved: old ? old.saved : {}, pilotMatch: old ? old.pilotMatch : null, queuedAt: old ? old.queuedAt : 0, events: old ? old.events : [], played: 0, maxGames };
  const note = t => { L.events.push(new Date().toLocaleTimeString() + ' ' + t); L.events = L.events.slice(-60); console.log('LOOP ' + t); };
  const visible = re => [...document.querySelectorAll('button,a,[role=button]')].filter(b => b.offsetParent && !b.disabled && re.test(b.textContent.trim().replace(/\s+/g, ' ')));
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  const sendChat = async text => {
    const input = [...document.querySelectorAll('input,textarea')].find(i => i.offsetParent && !i.disabled && /type|message|chat|say/i.test(i.placeholder || ''));
    if (!input) return false;
    const proto = input.tagName === 'TEXTAREA' ? HTMLTextAreaElement.prototype : HTMLInputElement.prototype;
    Object.getOwnPropertyDescriptor(proto, 'value').set.call(input, text);
    input.dispatchEvent(new Event('input', { bubbles: true }));
    await sleep(300);
    input.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', code: 'Enter', keyCode: 13, which: 13, bubbles: true }));
    await sleep(600);
    if (input.value) {
      const scope = input.closest('form') || input.parentElement.parentElement;
      const button = [...scope.querySelectorAll('button')].find(b => !b.disabled && b.offsetParent);
      if (button) button.click();
    }
    await sleep(600);
    return !input.value;
  };
  const leaveRoom = async () => {
    const button = visible(/^leave room$/i)[0];
    if (!button) return false;
    const realConfirm = window.confirm;
    window.confirm = () => true;
    button.click();
    await sleep(1200);
    const confirmLeave = visible(/^leave$/i)[0];
    if (confirmLeave) confirmLeave.click();
    await sleep(1500);
    window.confirm = realConfirm;
    return true;
  };
  const save = (s, match) => new Promise(resolve => {
    const me = s.self.playerId, opp = Object.keys(s.players).find(k => k !== me);
    const rec = { matchId: match, mode: s.room.mode, winner: s.game.winnerId, won: s.game.winnerId === me, turns: s.game.turnNumber,
      me: s.players[me].label || s.players[me].name, opponent: s.players[opp].label || s.players[opp].name,
      gigs: [(s.players[me].gigDice || []).length, (s.players[opp].gigDice || []).length],
      actions: (B.pilot && B.pilot.history || []).map(h => ({ type: h.type, reason: h.reason })),
      log: ((s.history || []).length > (s.log || []).length ? s.history : (s.log || [])).map(l => (l.turnNumber ? 'T' + l.turnNumber + ' ' : '') + l.message).reverse(), final: B.slim({ game: s.game, players: s.players, self: s.self }) };
    L.games.push({ matchId: match, won: rec.won, opponent: rec.opponent, turns: rec.turns, gigs: rec.gigs });
    const relayId = Math.random().toString(36).slice(2);
    B.waiting[relayId] = { resolve, reject: resolve };
    B.relay.postMessage({ relayId, path: '/gamelog', body: rec }, 'http://127.0.0.1:8765');
    setTimeout(resolve, 15000);
  });
  const tick = async () => {
    if (!L.running) return;
    try {
      const s = B.state, room = s && s.room, match = room && room.matchId;
      if (s && s.game && s.game.winnerId && match && !L.saved[match]) {
        L.saved[match] = true;
        await save(s, match);
        await sleep(1500 + Math.random() * 2000);
        const gg = await sendChat('gg');
        const last = L.games[L.games.length - 1];
        note('gg ' + (gg ? 'envoyé' : 'non envoyé (chat introuvable)'));
        await sleep(3000);
        if (await leaveRoom()) note('salon quitté');
        note(`partie ${L.games.length} finie : ${last.won ? 'victoire' : 'défaite'} contre ${last.opponent} (${last.gigs.join('-')}, tour ${last.turns})`);
        L.played += 1;
        if (L.played >= L.maxGames) {
          L.stop();
          note(`série terminée : ${L.played} parties`);
          B.relay.postMessage({ relayId: 'report', path: '/report', body: {} }, 'http://127.0.0.1:8765');
          return;
        }
      } else if (s && s.game && !s.game.winnerId && match && room.phase === 'in_match') {
        if (L.pilotMatch !== match) { L.pilotMatch = match; B.installPilot(); B.pilot.memo = null; note('nouvelle partie ' + match + ' (' + room.mode + ')'); }
        else if (B.pilot && !B.pilot.running && Date.now() - (B.pilot.stuckAt || 0) > 20000) { B.pilot.stuckAt = 0; B.installPilot(); note('pilote relancé après arrêt'); }
        else if (!B.pilot || B.pilot.matchId !== match) { B.installPilot(); note('pilote réinstallé pour ' + match); }
      } else if (match && L.saved[match] && Date.now() - (L.leftAt || 0) > 20000 && visible(/^leave room$/i).length) {
        L.leftAt = Date.now();
        await leaveRoom();
        note('salon quitté');
      } else {
        const quick = visible(/^quick play$/i);
        if (quick.length && Date.now() - L.queuedAt > 30000) { L.queuedAt = Date.now(); quick[0].click(); note('file partie rapide'); }
      }
      if (B.inb.length > 400) B.inb.splice(0, B.inb.length - 100);
      if (B.out && B.out.length > 400) B.out.splice(0, B.out.length - 100);
    } catch (e) { note('erreur boucle ' + e.message); }
    L.timer = setTimeout(tick, 3000);
  };

  clearInterval(B.requeueTimer);
  B.waitSince = null;
  B.requeueTimer = setInterval(() => {
    const room = B.state && B.state.room;
    if (!L.running || !room || room.phase !== 'waiting_for_players') { B.waitSince = null; return; }
    B.waitSince = B.waitSince || Date.now();
    if (Date.now() - B.waitSince < 600000) return;
    B.waitSince = null;
    L.queuedAt = 0;
    leaveRoom().then(() => note("file relancée après 10 min d'attente"));
  }, 30000);
  L.stop = () => { L.running = false; clearTimeout(L.timer); clearInterval(B.requeueTimer); };
  tick();
  return maxGames === Infinity ? 'boucle lancée' : `boucle lancée pour ${maxGames} parties`;
});

window.__bridge.play = () => window.__bridge.installPilot();
window.__bridge.stopAll = () => { const B = window.__bridge; if (B.loop) B.loop.stop(); if (B.pilot) B.pilot.stop(); return 'arrêté'; };
'pont installé : clique « Ouvrir le relais IA », puis __bridge.autoplay(10) ou __bridge.play()';
