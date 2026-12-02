// Undo fixtures: replays a level's golden actions, takes a snapshot a third of the way in, undoes back to it two
// thirds of the way in, then plays the rest from the snapshot again, hashing as the golden fixtures do.
//   node tools/export/undo.js       (from the repo root; needs the quality harness, python3 lab/quality/mkq.py)
// Writes native/SandfallKit/Tests/SandfallKitTests/Golden/undo.json. Every 13th belt/slide/blocks level.
const fs = require('fs'), path = require('path');
const root = path.resolve(__dirname, '..', '..');
const H = require(path.join(root, 'lab', 'quality', 'harness.js'));
const TT = H.T, Q = H.Q;
const fix = {};
const gdir = path.join(root, 'native', 'SandfallKit', 'Tests', 'SandfallKitTests', 'Golden');
for (const f of fs.readdirSync(gdir).filter(f => /^world-\d+\.json$/.test(f))) for (const l of JSON.parse(fs.readFileSync(path.join(gdir, f))).levels) fix[l.n] = l;

const FNV0 = 2166136261;
const fnv = (h, v) => Math.imul(h ^ (v & 0xFF), 16777619) >>> 0;
const fnvU32 = (h, v) => { for (let k = 0; k < 4; k++) h = fnv(h, v >>> (8 * k)); return h; };
const fnvStr = (h, s) => { for (let i = 0; i < s.length; i++) h = fnv(h, s.charCodeAt(i)); return h; };
const hex = h => h.toString(16).padStart(8, '0');
function gridHash() {
  const S = Q.cols(); let h = FNV0;
  for (let i = 0; i < Q.GW * Q.GH; i++) { const g = S.g[i]; h = fnv(h, S.wall[i] ? 0xFE : !g ? 0xFF : g.kd === 0 ? g.c : 0xF0 + g.kd); }
  return h;
}
let jarIndex, pieceIndex, jarCount;
const order = () => ({ jars: Q.queues.flat().concat(Q.pending, Q.belt, Q.pieces.filter(p => p.jar).map(p => p.jar)), pieces: Q.pieces.slice() });
function jarHash() {
  const got = []; const o = order();
  o.jars.forEach(j => { got[jarIndex.get(j.id)] = j.got; });
  let h = FNV0;
  for (let k = 0; k < jarCount; k++) h = fnvU32(h, got[k] === undefined ? 0xFFFFFFFF : got[k]);
  Q.queues.forEach(q => { h = fnv(h, 0xA0); q.forEach(j => { h = fnv(h, jarIndex.get(j.id)); }); });
  h = fnv(h, 0xA1); Q.pending.forEach(j => { h = fnv(h, jarIndex.get(j.id)); });
  h = fnv(h, 0xA2); Q.belt.forEach(j => { h = fnv(h, jarIndex.get(j.id)); h = fnvStr(h, j.x.toFixed(6)); });
  h = fnv(h, 0xA3); Q.pieces.forEach(p => { h = fnv(h, pieceIndex.get(p.id)); h = fnvStr(h, p.r.toFixed(6) + ',' + p.c.toFixed(6)); });
  return h;
}

const out = [];
const ns = Object.keys(fix).map(Number).sort((a, b) => a - b).filter((n, i) => i % 13 === 0 && fix[n].actions.length >= 3);
for (const n of ns) {
  const f = fix[n];
  TT.setSimSeed(n + 1); H.seed(n + 1);
  TT.startLevel(n); TT.hideOverlay(); TT.setSimSeed(null);
  jarIndex = new Map(); pieceIndex = new Map();
  if (Q.mode === 'belt') Q.queues.flat().forEach((j, k) => jarIndex.set(j.id, k));
  else { let k = 0; Q.pieces.forEach((p, i) => { pieceIndex.set(p.id, i); if (p.jar) jarIndex.set(p.jar.id, k++); }); }
  jarCount = jarIndex.size;
  const A = f.actions, u1 = Math.floor(A.length / 3), u2 = Math.floor(2 * A.length / 3);
  // the script: actions [0, u2) as recorded, an undo instead of action u2 (back to before action u1), then actions
  // [u1, end) again, shifted to start where the undo happened
  const script = [];
  A.slice(0, u2).forEach((a, i) => script.push({ ...a, snap: i === u1 }));
  const tu = A[u2].t;
  script.push({ t: tu, undo: true });
  A.slice(u1).forEach(a => script.push({ ...a, t: a.t - A[u1].t + tu + 1 }));
  let snap = null, snapOrder = null;
  const hashes = []; let a = 0, t = 0, quiet = 0;
  const lastT = script[script.length - 1].t;
  for (; ; t++) {
    let acted = false;
    while (a < script.length && script[a].t === t) {
      const e = script[a++]; acted = true;
      if (e.snap) { const o = order(); snap = TT.snapshot(); snapOrder = { jars: o.jars.map(j => jarIndex.get(j.id)), pieces: o.pieces.map(p => pieceIndex.get(p.id)) }; }
      if (e.undo) {
        Q.restore(snap);
        const o = order();
        o.jars.forEach((j, i) => jarIndex.set(j.id, snapOrder.jars[i]));
        o.pieces.forEach((p, i) => pieceIndex.set(p.id, snapOrder.pieces[i]));
      } else if (e.place !== undefined) TT.place(e.place);
      else if (e.set) for (const [k, r, c] of e.set) {
        const p = Q.pieces.find(q => pieceIndex.get(q.id) === k);
        if (p) { p.r = r; p.c = c; p.pr = r; p.pc = c; }
        Q.sandHeld = false;
      }
    }
    TT.tick(1 / 60);
    if (acted || t % 120 === 119) hashes.push([t, hex(gridHash()), hex(jarHash()), Q.rem]);
    if (Q.finishing) { quiet++; if (quiet > 1) break; }
    if (t >= lastT + 600) break;   // the final hash is after tick t, as everywhere else
  }
  hashes.push([t, hex(gridHash()), hex(jarHash()), Q.rem]);
  out.push({ n, mode: f.mode, seed: n + 1, script, won: !!Q.finishing, end: t, hashes });
  console.log(n, f.mode, 'actions', script.length, 'won', !!Q.finishing);
}
fs.writeFileSync(path.join(gdir, 'undo.json'), '{"version":1,"levels":[\n' + out.map(o => JSON.stringify(o)).join(',\n') + '\n]}\n');
