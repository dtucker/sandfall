// Bonus-level fixtures (tilt; pour levels were removed Dec 10, their spots are ordinary levels now): scripted input, played by the web version's own lab code, with state
// hashes. The Swift PourBoard / TiltBoard must reach the same hashes.
//   node tools/export/bonus.js      (from the repo root; needs python3 lab/quality/mkq.py)
// Writes native/SandfallKit/Tests/SandfallKitTests/Golden/bonus.json: every third tilt level (63).
// Hashes every 120 ticks and at the end.
// Input actions, applied before tick t:
//   pour: {t, sel: c} pick a colour · {t, down: x} start pouring at column x · {t, move: x} move the spout ·
//         {t, up: 1} stop · {t, poke: [ax, ay, bx, by]} drag the poke stick (grid units) · {t, finish: 1} "Done"
//   tilt: {t, lean: v} sideways lean in [-1, 1] · {t, swap: k} tap the k-th waiting pot · {t, sendBack: 1}
const fs = require('fs'), path = require('path');
const root = path.resolve(__dirname, '..', '..');
const H = require(path.join(root, 'lab', 'quality', 'harness.js'));
const TT = H.T, Q = H.Q;
const GW = Q.GW, GH = Q.GH, STEP = 1 / 60;
const FNV0 = 2166136261;
const fnv = (h, v) => Math.imul(h ^ (v & 0xFF), 16777619) >>> 0;
const fnvU32 = (h, v) => { for (let k = 0; k < 4; k++) h = fnv(h, v >>> (8 * k)); return h; };
const fnvStr = (h, s) => { for (let i = 0; i < s.length; i++) h = fnv(h, s.charCodeAt(i)); return h; };
const hex = h => h.toString(16).padStart(8, '0');
const gridHash = S => { let h = FNV0; for (let i = 0; i < GW * GH; i++) { const g = S.g[i]; h = fnv(h, S.wall[i] ? 0xFE : !g ? 0xFF : g.c); } return h; };
function stateHash(L) {
  let h = FNV0;
  h = fnvStr(h, L.t.toFixed(6)); h = fnv(h, L.done ? 1 : 0);
  if (L.type === 'pour') {
    L.left.forEach(v => { h = fnvU32(h, v); });
    h = fnvU32(h, L.sel >>> 0); h = fnv(h, L.pouring ? 1 : 0); h = fnvStr(h, L.spout.toFixed(6)); h = fnvU32(h, L.quiet);
  } else {
    h = fnv(h, L.broke ? 1 : 0);
    L.queue.forEach(p => { h = fnv(h, p.c); h = fnvU32(h, p.cap); h = fnvU32(h, p.got); });
    h = fnv(h, 0xB0);
    if (L.pot) { h = fnv(h, L.pot.c); h = fnvU32(h, L.pot.cap); h = fnvU32(h, L.pot.got); }
    h = fnvStr(h, L.x.toFixed(6) + ',' + L.v.toFixed(6) + ',' + L.winT.toFixed(6));
    h = fnvU32(h, L.drunk || 0); h = fnvU32(h, L.sends); h = fnvU32(h, L.done_); h = fnvU32(h, L.win || 0);
  }
  return h;
}
let result = null;
// the parts of the lab that draw or touch the page are left out; finishing records the result instead
Q.LAB_MODES.pour.tools = () => {};
Q.LAB_MODES.tilt.tools = () => {};
const pourFinish = Q.LAB_MODES.pour.finish, tiltFinish = Q.LAB_MODES.tilt.finish;
Q.LAB_MODES.pour.finish = function (L) { if (L.done) return; const s = this.score(L); result = { score: +s.toFixed(6), stars: s >= 0.84 ? 3 : s >= 0.7 ? 2 : 1 }; L.done = true; };
Q.LAB_MODES.tilt.finish = function (L) { if (L.done) return; const secs = Math.round(L.t), par = L.d.par, p2 = Math.round(par * 1.6); result = { secs, stars: secs <= par ? 3 : secs <= p2 ? 2 : 1 }; L.done = true; };
Q.LAB_MODES.tilt.shatter = function (L) { L.broke = true; L.done = true; result = { broke: true }; };
void pourFinish; void tiltFinish;

let s = 777;
const rnd = () => { s = (s * 16807) % 2147483647; return s / 2147483647; };
const out = [];
let seen = 0;
for (let n = 0; n < TT.LEVEL_COUNT; n++) {
  const mode = TT.levelMode(n);
  if (mode !== 'pour' && mode !== 'tilt') continue;
  if (++seen % 3 !== 1) continue;   // every third bonus level: 126
  const d = Q.mapLabDef(n);
  TT.setSimSeed(n + 1); Q.newSimRand(); TT.setSimSeed(null);
  const L = { i: -1, d, type: d.type, art: Q.labPictureFor(d), t: 0, done: false, moves: 0, mapN: d.mapN };
  L.rgb = L.art.sh.map(sh => sh.map(() => [128, 128, 128]));
  Q.tiltPtr = 0;
  result = null;
  const M = Q.LAB_MODES[d.type];
  M.start(L);
  const actions = [], hashes = [];
  const act = (t, a) => { actions.push({ t, ...a }); };
  let lean = 0, nextLeanT = 0, potT = 0, pourUntil = -1;
  const limit = d.type === 'pour' ? 60 * 120 : 60 * 240;
  let t = 0, after = 0;
  for (; ; t++) {
    // ---- the scripted player ----
    if (d.type === 'pour' && !L.done) {
      if (!L.pouring && L.left.some(v => v > 0) && t >= pourUntil + 20) {
        const cs = L.left.map((v, c) => v > 0 ? c : -1).filter(c => c >= 0);
        const c = cs[(rnd() * cs.length) | 0];
        if (L.sel !== c) { L.sel = c; L.tool = 'pour'; act(t, { sel: c }); }
        const x = +(8 + rnd() * (GW - 16)).toFixed(2);
        M.down(L, { x, y: 0 }); act(t, { down: x });
        pourUntil = t + 40 + ((rnd() * 140) | 0);
      } else if (L.pouring && t < pourUntil && t % 6 === 0) {
        const x = +Math.max(0, Math.min(GW - 1, L.spout + (rnd() - 0.5) * 18)).toFixed(2);
        M.move(L, { x, y: 0 }); act(t, { move: x });
      } else if (L.pouring && t >= pourUntil) { M.up(L); act(t, { up: 1 }); }
      if (t === 2400 && rnd() < 0.5) { const a = [+(rnd() * GW).toFixed(2), 120, +(rnd() * GW).toFixed(2), 170]; M.poke(L, { x: a[0], y: a[1] }, { x: a[2], y: a[3] }); act(t, { poke: a }); }
      if (t === limit - 600 && !L.done) { M.finish(L); act(t, { finish: 1 }); }
    }
    if (d.type === 'tilt' && !L.done && L.pot) {
      if (t >= nextLeanT) {
        // steer toward the column with the most of this pot's colour within reach, easing off near the ends
        let best = L.x, bn = -1;
        for (let x = 10; x < GW - 10; x += 4) {
          let c = 0;
          for (let k = 0; k < 18; k++) { const y = GH - 1 - k; const g = L.S.g[y * GW + x]; if (g && g.c === L.pot.c) c++; }
          if (c > bn) { bn = c; best = x; }
        }
        const want = Math.max(-1, Math.min(1, (best - L.x) / 50 - L.v / 220));
        const v = Math.round(want * 16) / 16;
        if (v !== lean) { lean = v; Q.tiltPtr = v; act(t, { lean: v }); }
        nextLeanT = t + 6;
      }
      if (L.pot !== potT) { potT = L.pot; }
      if (t % 1500 === 750 && L.queue.length > 1 && rnd() < 0.5) { const k = (rnd() * Math.min(8, L.queue.length)) | 0; M.swapIn(L, k); act(t, { swap: k }); }
      if (t % 2000 === 1999 && L.queue.length && rnd() < 0.5) { M.sendBack(L); act(t, { sendBack: 1 }); }
    }
    // ---- one lab step (labFrame) ----
    if (!L.done) { L.t += STEP; M.tick(L, STEP); }
    for (let k = 0; k < 2; k++) Q.stepSand(L.S);
    if (t % 120 === 119) hashes.push([t, hex(gridHash(L.S)), hex(stateHash(L))]);
    if (L.done && ++after > 60) break;
    if (t >= limit - 1) break;   // the final hash is after tick t
  }
  hashes.push([t, hex(gridHash(L.S)), hex(stateHash(L))]);
  out.push({ n, mode, seed: n + 1, actions, end: t, result, hashes });
  if (out.length % 40 === 0) console.log(out.length, n, mode, JSON.stringify(result), 'actions', actions.length);
}
const f = path.join(root, 'native', 'SandfallKit', 'Tests', 'SandfallKitTests', 'Golden', 'bonus.json');
fs.writeFileSync(f, '{"version":1,"levels":[\n' + out.map(o => JSON.stringify(o)).join(',\n') + '\n]}\n');
console.log('levels', out.length, 'bytes', fs.statSync(f).size,
  'pour stars', out.filter(o => o.mode === 'pour').map(o => o.result && o.result.stars).join(''),
  'tilt', out.filter(o => o.mode === 'tilt').map(o => !o.result ? '-' : o.result.broke ? 'x' : o.result.stars).join(''));
