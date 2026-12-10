const fs = require('fs');
const path = require('path');
const [mode, scenario, file = path.join(__dirname, 'bridge.js')] = process.argv.slice(2);
if (mode !== '--run') {
  const { execFileSync } = require('child_process');
  const expectations = { ok: r => r.sent[0] && r.sent[0].type === 'declare_attack' && r.sent[0].t < 6, null: r => r.sent[0] && r.sent[0].type === 'declare_attack' && r.sent[0].t < 45 && r.stuck.includes('watchdog'), closed: r => r.sent[0] && r.sent[0].type === 'declare_attack' && r.sent[0].t < 45 };
  let failed = 0;
  for (const name of Object.keys(expectations)) {
    const out = JSON.parse(execFileSync(process.execPath, [__filename, '--run', name, mode || path.join(__dirname, 'bridge.js')]).toString().trim().split('\n').pop());
    const ok = expectations[name](out);
    if (!ok) failed += 1;
    console.log((ok ? 'ok    ' : 'ÉCHEC ') + name + ' : ' + JSON.stringify(out.sent));
  }
  process.exit(failed ? 1 : 0);
}
let now = 1e12; const timers = [];
global.Date.now = () => now;
global.setTimeout = (fn, ms) => { timers.push({ at: now + (ms || 0), fn }); return timers.length; };
global.clearTimeout = () => {}; global.setInterval = () => 0; global.clearInterval = () => {};
const listeners = [];
const el = () => ({ style: {}, appendChild: x => x, set textContent(v) { this._t = v; }, get textContent() { return this._t; } });
global.window = { addEventListener: (t, f) => listeners.push(f), WebSocket: function () {} , open: () => null };
global.document = { createElement: el, getElementById: () => null, body: { appendChild: x => x }, querySelectorAll: () => [] };
global.TextDecoder = require('util').TextDecoder; global.TextEncoder = require('util').TextEncoder;
const sent = [], asks = [], stuck = [];
eval(fs.readFileSync(file, 'utf8'));
console.log = (...a) => process.stderr.write(a.join(' ') + '\n');
const B = window.__bridge;
B.send = (type, payload) => sent.push({ t: (now - 1e12) / 1000, type, payload });
const forced = {
  room: { matchId: 'm1' }, self: { playerId: 'p1' },
  game: { turnNumber: 9, turnStep: 'play', activePlayerId: 'p1', winnerId: null },
  controls: { canChooseTurnOrder: false, canKeepOpeningHand: false, primaryActions: [], pending: null, requiredAttacker: { cardId: 'goons' } },
  players: { p1: { hand: [], legends: [], eddies: [], dicePool: [], field: [{ id: 'goons', name: 'Maelstrom Goons', actions: [{ type: 'declare_attack', label: 'DECLARE ATTACK', payload: { cardId: 'goons' } }] }] }, p2: { field: [] } },
};
B.state = forced; B.rev = 5;
const relayAnswer = scenario === 'null' ? { action: null, reason: 'Rien à décider pour l\'instant.' } : { action: { type: 'declare_attack', payload: { cardId: 'goons' } }, reason: 'IA', memo: { attacker: 'goons' } };
B.relay = scenario === 'closed' ? { closed: true } : { closed: false, postMessage: (msg) => {
  if (msg.path === '/stuck') stuck.push(msg.body.kind); else asks.push((now - 1e12) / 1000);
  const answer = msg.path === '/stuck' ? { saved: true } : relayAnswer;
  setTimeout(() => listeners.forEach(f => f({ origin: 'http://127.0.0.1:8765', data: { relayId: msg.relayId, answer } })), 50);
} };
B.installPilot();
B.pilot.history = [];
const end = now + 130000;
setImmediate(() => {});
const flush = async () => {
  const idle = () => new Promise(r => setImmediate(r));
  for (let i = 0; i < 20000 && now < end && sent.length < 2; i++) {
    for (let k = 0; k < 5; k++) await idle();
    if (!timers.length) break;
    timers.sort((a, b) => a.at - b.at); const t = timers.shift(); now = Math.max(now, t.at); t.fn();
  }
};
flush().then(() => process.stdout.write(JSON.stringify({ scenario, asks, sent, stuck, clock: (now - 1e12) / 1000, timers: timers.length, P: { watch: B.pilot.watch, revAt: (B.pilot.revAt - 1e12) / 1000, running: B.pilot.running } }) + '\n'));
