// Golden fixtures: for each level, a list of player actions and the state hashes the JS engine reaches when it
// replays them. The Swift engine must reach the same hashes (N3-N5).
//   node tools/export/golden.js <shard> <shards> [from] [to]   -> tools/export/build/golden/golden.<shard>.jsonl
//   node tools/export/golden.js --merge                         -> native/SandfallKit/Tests/SandfallKitTests/Golden/
// Needs the quality harness: (from lab/) ./finish.sh && python3 quality/mkq.py
//
// How a fixture is made:
//  1. Play: a bot finds actions (the greedy bot; on a tray level it can't finish, the search bot, capped at 10
//     minutes of game time). Every action is
//     logged with the tick it happens before. When the search backs up (restore), the log is cut back too, so
//     what's left is one straight line of play.
//  2. Replay: start the level fresh with SIM_SEED = n + 1, apply the logged actions at their ticks, and hash the
//     state every 60 ticks and after every action. The replay is the fixture; whether it wins is recorded too
//     (it usually does, but the sand's dice differ from the bot's run, so a few may not; that's fine for a test).
// Actions: {t, place: line}          belt: send the front jar of that line
//          {t, set: [[k, r, c], ...]} tray: put start-piece k at row r, column c (and the sand starts flowing)
// Pour and tilt levels get no fixture here (N5 covers them with scripted input).
const fs = require('fs');
const path = require('path');
const root = path.resolve(__dirname, '..', '..');
const outDir = path.join(__dirname, 'build', 'golden');
const fixDir = path.join(root, 'native', 'SandfallKit', 'Tests', 'SandfallKitTests', 'Golden');

if (process.argv[2] === '--merge') {
  const per = {};
  for (const f of fs.readdirSync(outDir).filter(f => f.endsWith('.jsonl'))) {
    for (const l of fs.readFileSync(path.join(outDir, f), 'utf8').split('\n')) if (l) { const r = JSON.parse(l); per[r.n] = r; }
  }
  const ns = Object.keys(per).map(Number).sort((a, b) => a - b);
  fs.mkdirSync(fixDir, { recursive: true });
  const byWorld = {};
  // one file per world (worlds can be any size): sizes from the exported engine.json
  const SIZES = JSON.parse(fs.readFileSync(path.join(root, 'native', 'Sandfall', 'Resources', 'Levels', 'engine.json'))).sizes;
  const wOf = n => { let w = 0, a = 0; while (w < SIZES.length - 1 && a + SIZES[w] <= n) a += SIZES[w++]; return w; };
  SIZES.forEach((_, w) => { byWorld[w] = []; });
  ns.forEach(n => byWorld[wOf(n)].push(per[n]));
  // keep the checks after actions, every 120 ticks, and the last (halves the size; divergence still found within 2 s)
  for (const r of Object.values(per)) {
    const at = new Set(r.actions.map(a => a.t)), last = r.hashes.length - 1;
    r.hashes = r.hashes.filter((h, i) => i === last || at.has(h[0]) || h[0] % 120 === 119);
  }
  for (const w in byWorld) fs.writeFileSync(path.join(fixDir, `world-${String(+w + 1).padStart(2, '0')}.json`),
    '{"version":1,"levels":[\n' + byWorld[w].map(r => JSON.stringify(r)).join(',\n') + '\n]}\n');
  const won = ns.filter(n => per[n].won).length;
  console.log('fixtures', ns.length, 'won on replay', won, 'not won', ns.filter(n => !per[n].won).join(' '));
  process.exit(0);
}

const { play } = require(path.join(root, 'lab', 'quality', 'play.js'));
const H = require(path.join(root, 'lab', 'quality', 'harness.js'));
const { T, Q } = H;
const TICK = 1 / 60;

// ---- hashing (keep in step with docs/DATA.md and the Swift side) ----
const FNV0 = 2166136261;
const fnv = (h, v) => Math.imul(h ^ (v & 0xFF), 16777619) >>> 0;
const fnvU32 = (h, v) => { for (let k = 0; k < 4; k++) h = fnv(h, v >>> (8 * k)); return h; };
const fnvStr = (h, s) => { for (let i = 0; i < s.length; i++) h = fnv(h, s.charCodeAt(i)); return h; };
function gridHash() {
  const S = Q.cols(); let h = FNV0;
  for (let i = 0; i < Q.GW * Q.GH; i++) {
    const g = S.g[i];
    h = fnv(h, S.wall[i] ? 0xFE : !g ? 0xFF : g.kd === 0 ? g.c : 0xF0 + g.kd);
  }
  return h;
}
let jarIndex = new Map();   // jar id -> its index in the exported start order
function jarHash() {
  // every jar's fill, in export order; then where the belt jars are (order and x); then tray piece positions
  const got = [];
  const all = Q.queues.flat().concat(Q.pending, Q.belt, Q.pieces.filter(p => p.jar).map(p => p.jar));
  all.forEach(j => { got[jarIndex.get(j.id)] = j.got; });
  let h = FNV0;
  for (let k = 0; k < jarIndex.size; k++) h = fnvU32(h, got[k] === undefined ? 0xFFFFFFFF : got[k]);
  Q.queues.forEach(q => { h = fnv(h, 0xA0); q.forEach(j => { h = fnv(h, jarIndex.get(j.id)); }); });
  h = fnv(h, 0xA1); Q.pending.forEach(j => { h = fnv(h, jarIndex.get(j.id)); });
  h = fnv(h, 0xA2); Q.belt.forEach(j => { h = fnv(h, jarIndex.get(j.id)); h = fnvStr(h, j.x.toFixed(6)); });
  h = fnv(h, 0xA3); Q.pieces.forEach(p => { h = fnv(h, pieceIndex.get(p.id)); h = fnvStr(h, p.r.toFixed(6) + ',' + p.c.toFixed(6)); });
  return h;
}
let pieceIndex = new Map();
function indexStart() {
  jarIndex = new Map(); pieceIndex = new Map();
  if (Q.mode === 'belt') Q.queues.flat().forEach((j, k) => jarIndex.set(j.id, k));
  else { let k = 0; Q.pieces.forEach((p, i) => { pieceIndex.set(p.id, i); if (p.jar) jarIndex.set(p.jar.id, k++); }); }
}
const hex = h => h.toString(16).padStart(8, '0');

// ---- 1. play, logging actions ----
function record(n) {
  const log = []; let t = 0;
  const orig = { tick: T.tick, place: T.place, snapshot: T.snapshot, restore: Q.restore };
  let pos = new Map();
  const posNow = () => new Map(Q.pieces.map(p => [p.id, p.r + ',' + p.c]));
  const marks = new WeakMap();
  // tray moves happen between ticks; they're logged when the next tick (or a snapshot) comes
  const flush = () => {
    if (Q.mode === 'belt') return;
    const now = posNow(), set = [];
    for (const p of Q.pieces) if (now.get(p.id) !== pos.get(p.id)) set.push([pieceIndex.get(p.id), p.r, p.c]);
    if (set.length) log.push({ t, set });
    pos = now;
  };
  T.tick = dt => { flush(); t++; return orig.tick(dt); };
  T.place = q => { log.push({ t, place: q }); return orig.place(q); };
  T.snapshot = () => { flush(); const s = orig.snapshot(); marks.set(s, { len: log.length, t, order: Q.pieces.map(p => pieceIndex.get(p.id)) }); return s; };
  // restore makes new piece objects (new ids) in the snapshot's order: carry the start indices over
  Q.restore = s => { const m = marks.get(s); orig.restore(s); if (m) { log.length = m.len; t = m.t; Q.pieces.forEach((p, i) => pieceIndex.set(p.id, m.order[i])); } pos = posNow(); };
  // play() starts the level itself; index the start once it has
  const st = T.startLevel;
  T.startLevel = (...a) => { const r = st(...a); indexStart(); pos = posNow(); t = 0; log.length = 0; return r; };
  let res;
  T.setSimSeed(n + 1);   // same dice as the replay, so a run that never backs up replays exactly
  try {
    // greedy first: it never backs up, so its run replays exactly (and it wins nearly every level, Q5)
    res = play(n, 'greedy', { seed: 1 });
    if (!res.won && T.levelMode(n) !== 'belt') { T.setSimSeed(n + 1); res = play(n, 'search', { seed: 1, maxTicks: 60 * 600 }); }
  }
  finally { T.setSimSeed(null); Object.assign(T, { tick: orig.tick, place: orig.place, snapshot: orig.snapshot, startLevel: st }); Q.restore = orig.restore; }
  return { log, ticks: t, botWon: !!res.won };
}

// ---- 2. replay fresh with a fixed seed, hashing ----
function replay(n, log, ticks) {
  T.setSimSeed(n + 1); H.seed(n + 1);
  T.startLevel(n); T.setSimSeed(null); T.hideOverlay(); indexStart();
  const startPieces = Q.pieces.slice();
  const hashes = [];
  let a = 0, quietAfter = 0;
  const limit = ticks + 600;
  let t = 0;
  for (; t < limit; t++) {
    let acted = false;
    while (a < log.length && log[a].t === t) {
      const e = log[a++]; acted = true;
      if (e.place !== undefined) T.place(e.place);
      else for (const [k, r, c] of e.set) { const p = startPieces[k]; p.r = r; p.c = c; p.pr = r; p.pc = c; Q.sandHeld = false; }
    }
    T.tick(TICK);
    if (acted || t % 60 === 59) hashes.push([t, hex(gridHash()), hex(jarHash()), Q.rem]);
    if (Q.finishing) { quietAfter++; if (quietAfter > 1) break; }
    if (a >= log.length && t >= ticks) break;
  }
  hashes.push([t, hex(gridHash()), hex(jarHash()), Q.rem]);
  return { hashes, won: !!Q.finishing, end: t };
}

const [shard = 0, shards = 1, from = 0, to = 1650] = process.argv.slice(2).map(Number);
fs.mkdirSync(outDir, { recursive: true });
const out = path.join(outDir, `golden.${shard}.jsonl`);
fs.writeFileSync(out, '');
// GOLDEN_ONLY="8,23,37" records just those levels (still split across shards); the rest keep their fixtures.
// Before --merge, put the current fixtures back in build/golden with tools/export/keepgolden.js so they aren't lost.
const only = process.env.GOLDEN_ONLY ? new Set(process.env.GOLDEN_ONLY.split(',').map(Number)) : null;
const todo = [];
for (let n = from; n < to; n++) if (!only || only.has(n)) todo.push(n);
for (const [k, n] of todo.entries()) {
  if (k % shards !== shard) continue;
  const mode = T.levelMode(n);
  if (mode === 'pour' || mode === 'tilt') continue;
  const t0 = Date.now();
  const rec = record(n);
  const rep = replay(n, rec.log, rec.ticks);
  const line = { n, mode, seed: n + 1, actions: rec.log, botWon: rec.botWon, won: rep.won, end: rep.end, hashes: rep.hashes };
  fs.appendFileSync(out, JSON.stringify(line) + '\n');
  console.log(n, mode, 'actions', rec.log.length, 'bot', rec.botWon, 'replay', rep.won, 'ms', Date.now() - t0);
}
