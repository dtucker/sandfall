// Fun and looks scores (0-100) for all 2,556 levels, from the bot runs (out/play.*.jsonl) and the picture
// metrics (out/looks.jsonl). Writes quality/scores.csv (committed) and out/scores.json (for the report tools).
//   node quality/score.js
// Method and weights: docs/LEVEL-QUALITY.md. Each metric first gets an absolute 0-1 "goodness" from the bands in
// that doc, then is blended half-and-half with its percentile within the level's mode (a belt level is compared
// with belt levels). Q2 refits the weights against Dan's ratings.
const fs = require('fs'), path = require('path');
const OUT = path.join(__dirname, 'out');
// world sizes as exported for the native app (any size since Dec 14; 71 each before)
const SIZES = (() => { try { return require('../../native/Sandfall/Resources/Levels/engine.json').sizes; } catch (e) { return null; } })() || Array(36).fill(71);
const START = SIZES.map((_, i) => SIZES.slice(0, i).reduce((a, b) => a + b, 0));
const worldOf = n => { let w = 0; while (w + 1 < START.length && START[w + 1] <= n) w++; return w; };

const readJsonl = f => fs.readFileSync(f, 'utf8').split('\n').filter(Boolean).map(l => JSON.parse(l));
const play = new Map();
for (const f of fs.readdirSync(OUT).filter(f => /^play\..*jsonl$/.test(f))) for (const r of readJsonl(path.join(OUT, f))) play.set(r.n, r);
const looks = new Map(readJsonl(path.join(OUT, 'looks.jsonl')).map(r => [r.n, r]));
const N = looks.size;

const clamp = v => Math.max(0, Math.min(1, v));
const lin = (v, bad, good) => clamp((v - bad) / (good - bad));            // 0 at bad, 1 at good (either direction)
const band = (v, bad0, good0, good1, bad1) => v < good0 ? lin(v, bad0, good0) : v > good1 ? lin(v, bad1, good1) : 1;

// ---------- fun ----------
const FUN_W = { choices: 20, thinking: 20, aha: 10, pace: 15, busywork: 10, length: 10, variety: 10, colour: 5 };
const LOOKS_W = { specks: 20, readability: 20, balance: 15, contrast: 15, jaggies: 10, world: 10, board: 5, repeat: 5 };
const BONUS_W = { colour: 40, variety: 30, readability: 30 };

const rows = [];
for (let n = 0; n < N; n++) {
  const L = looks.get(n), P = play.get(n);
  rows.push({ n, w: worldOf(n), i: n - START[worldOf(n)], mode: L.lm, name: L.name, L, P, fun: {}, lk: {}, flags: [] });
}

// length: expected search moves at this spot in the world, per mode (least-squares line on the level index)
const fit = {};
for (const m of ['belt', 'slide', 'blocks']) {
  const pts = rows.filter(r => r.mode === m && r.P && r.P.search && r.P.search.won).map(r => [r.i, Math.min(r.P.search.moves, r.P.greedy && r.P.greedy.won ? r.P.greedy.moves : 1e9)]);
  const mx = pts.reduce((a, p) => a + p[0], 0) / pts.length, my = pts.reduce((a, p) => a + p[1], 0) / pts.length;
  const b = pts.reduce((a, p) => a + (p[0] - mx) * (p[1] - my), 0) / Math.max(1e-9, pts.reduce((a, p) => a + (p[0] - mx) ** 2, 0));
  fit[m] = i => Math.max(1, my + b * (i - mx));
}
// variety: how alike a level is to the three before it
function likeness(a, b) {
  if (!a.P || !b.P || !a.P.f || !b.P.f) return a.mode === b.mode ? 0.4 : 0;
  const fa = a.P.f, fb = b.P.f;
  let s = a.mode === b.mode ? 0.4 : 0;
  if (Math.abs(fa.jars - fb.jars) <= Math.max(1, 0.1 * fa.jars)) s += 0.2;
  if (fa.colours === fb.colours) s += 0.1;
  const ta = fa.jarTypes.slice().sort().join(), tb = fb.jarTypes.slice().sort().join();
  if (ta === tb) s += 0.3;
  return s;
}

for (const r of rows) {
  const { L, P } = r;
  if (r.mode === 'pour' || r.mode === 'tilt') continue;
  if (!P || P.error || !P.search) { r.flags.push(P && P.error ? 'error' : 'unplayed'); continue; }
  // best play = the best of the search and greedy runs (search is meant to be at least as good as greedy)
  const G = P.greedy, R = P.random, f = P.f;
  // (and random, when the planned bots get stuck in a loop that random play escapes)
  const S = [P.search, G, R].filter(x => x.won).sort((a, b) => a.totalTicks - b.totalTicks)[0] || P.search;
  r.best = S;
  if (!S.won) r.flags.push('hard-fail');
  if (S.won && S.hold) r.flags.push('end-sweep');
  // real choices: distinct colours worth moving per decision, and how often the level is on rails
  const rail = S.dN ? S.dRail / S.dN : 1;
  r.fun.choices = 0.6 * band(S.dUse, 1, 2, 4, 8) + 0.4 * (1 - rail);
  // thinking: random play should be clearly worse than best play; best play should beat greedy now and then
  const rGap = R.won ? R.totalTicks / Math.max(1, S.totalTicks) - 1 : 1.5;
  const gGap = G.won ? G.moves / Math.max(1, S.moves) - 1 : 1;
  r.fun.thinking = 0.7 * lin(rGap, 0, 0.6) + 0.3 * (G.won ? lin(gGap, -0.05, 0.15) : 0.6);
  if (rGap < 0.05) r.flags.push('trivial');
  // aha: greedy can't finish, or needs clearly more moves; or search had to back up
  r.fun.aha = !G.won && S.won ? 1 : gGap >= 0.25 ? 0.8 : gGap >= 0.1 ? 0.5 : S.undos ? 0.4 : 0;
  // pace: belt, the share of time with no useful send; trays, seconds watching per move
  if (r.mode === 'belt') r.fun.pace = lin(S.idleTicks / Math.max(1, S.totalTicks), 0.95, 0.6);
  else r.fun.pace = lin(S.totalTicks / 60 / Math.max(1, S.moves), 25, 5);
  r.raw = { idle: +(S.idleTicks / Math.max(1, S.totalTicks)).toFixed(3), secPerMove: +(S.totalTicks / 60 / Math.max(1, S.moves)).toFixed(1), rGap: +rGap.toFixed(2), gGap: +gGap.toFixed(2) };
  // busywork: belt, sends that came back unfinished; trays, cells moved that weren't the pot being placed
  r.raw.busy = +(r.mode === 'belt' ? S.waste / Math.max(1, S.moves) : S.shuffle / Math.max(1, S.steps)).toFixed(3);
  r.fun.busywork = lin(r.raw.busy, 0.5, 0.2);
  // end-sweep: the last part only drains by sliding a pot back and forth between spots on the top edge
  if (S.hold && S.stuckSnapped) { r.raw.sweep = +(1 - parseInt(S.stuckSnapped) / 100).toFixed(2); r.fun.busywork = Math.min(r.fun.busywork, lin(r.raw.sweep, 0.08, 0)); }
  // length against the world's curve
  r.raw.lenRatio = +(S.moves / fit[r.mode](r.i)).toFixed(2);
  r.fun.length = band(r.raw.lenRatio, 0.3, 0.7, 1.4, 2.5);
  // colour use: 4-6 colours, and no colour so small its jar hardly matters
  const minShare = Math.min(...f.sandShare);
  r.fun.colour = 0.6 * (f.colours >= 4 && f.colours <= 6 ? 1 : f.colours === 3 ? 0.3 : 0.8) + 0.4 * lin(minShare, 0.005, 0.02);
}
// variety needs the neighbours in place
for (const r of rows) {
  if (r.mode === 'pour' || r.mode === 'tilt') continue;
  const prev = rows.filter(o => o.w === r.w && o.i < r.i && o.i >= r.i - 3);
  r.fun.variety = 1 - Math.max(0, ...prev.map(o => likeness(r, o)));
}
// bonus levels: a simpler score from the picture and its place in the world
for (const r of rows) {
  if (r.mode !== 'pour' && r.mode !== 'tilt') continue;
  const L = r.L, prev = rows.filter(o => o.w === r.w && o.i < r.i && o.mode === r.mode).slice(-2);
  r.fun.colour = (L.colours >= 4 ? 1 : 0.4) * lin(L.minShare, 0.005, 0.03);
  r.fun.variety = prev.some(o => o.name === L.name) ? 0 : 1;            // pour scenes repeat by name (bands/dunes/peaks)
  r.fun.readability = band(L.subject, 0.08, 0.25, 0.8, 0.95);
}

// ---------- looks ----------
// near-repeat pictures: smallest mean Lab distance between 12x12 thumbnails
const th = rows.map(r => Float32Array.from(r.L.thumb));
const nearest = new Float32Array(N).fill(1e9), nearestN = new Int32Array(N).fill(-1);
for (let a = 0; a < N; a++) {
  if (rows[a].mode === 'pour') continue;
  for (let b = a + 1; b < N; b++) {
    if (rows[b].mode === 'pour') continue;
    const A = th[a], B = th[b]; let d = 0;
    for (let k = 0; k < 432; k += 3) d += Math.sqrt((A[k] - B[k]) ** 2 + (A[k + 1] - B[k + 1]) ** 2 + (A[k + 2] - B[k + 2]) ** 2);
    d /= 144;
    if (d < nearest[a]) { nearest[a] = d; nearestN[a] = b; }
    if (d < nearest[b]) { nearest[b] = d; nearestN[b] = a; }
  }
}
const names = {}; rows.forEach(r => { if (r.mode !== 'pour') (names[r.name] = names[r.name] || []).push(r.n); });
for (const r of rows) {
  const L = r.L;
  r.lk.specks = lin(L.specks, 1.5, 0);
  r.lk.readability = 0.5 * band(L.subject, 0.08, 0.25, 0.8, 0.95) + 0.5 * lin(L.shape, 20, 8);
  r.lk.balance = Math.min(lin(L.minShare, 0.003, 0.015), lin(L.maxShare, 0.9, 0.65));
  r.lk.contrast = lin(L.minDE, 12, 20);
  r.lk.jaggies = lin(L.jaggies, 12, 2);
  r.lk.world = lin(L.paletteOff, 4, 0.5);
  r.lk.board = L.jarMinDE === null ? 1 : lin(L.jarMinDE, 8, 18);
  r.lk.repeat = r.mode === 'pour' ? 1 : lin(nearest[r.n], 4, 12);
  r.raw = { ...(r.raw || {}), nearest: +nearest[r.n].toFixed(1), nearestN: nearestN[r.n] };
  if (L.jarMinDE !== null && L.jarMinDE < 5) r.flags.push('same-colour-jars');
  if (r.mode !== 'pour' && names[r.name].length > 1) r.flags.push('name-repeat:' + names[r.name].filter(x => x !== r.n).join('/'));
  if (r.mode !== 'pour' && nearest[r.n] < 4) r.flags.push('near-repeat:' + nearestN[r.n]);
}

// ---------- blend with within-mode percentiles, weight, total ----------
function percentiles(key, part) {
  const byMode = {};
  rows.forEach(r => { if (r[part][key] !== undefined) (byMode[r.mode] = byMode[r.mode] || []).push(r); });
  for (const list of Object.values(byMode)) {
    const sorted = list.map(r => r[part][key]).sort((a, b) => a - b);
    for (const r of list) {
      const v = r[part][key];
      let lo = 0, hi = sorted.length; while (lo < hi) { const m = (lo + hi) >> 1; if (sorted[m] < v) lo = m + 1; else hi = m; }
      let up = lo; while (up < sorted.length && sorted[up] === v) up++;
      const pct = sorted.length > 1 ? ((lo + up - 1) / 2) / (sorted.length - 1) : 1;
      r[part][key] = 0.5 * v + 0.5 * pct;
    }
  }
}
Object.keys(FUN_W).forEach(k => percentiles(k, 'fun'));
['readability'].forEach(k => percentiles(k, 'fun'));
Object.keys(LOOKS_W).forEach(k => percentiles(k, 'lk'));
// Claude's by-eye flags from the contact sheets (quality/claude-flags.csv): cap the looks score
const eye = {};
for (const l of fs.readFileSync(path.join(__dirname, 'claude-flags.csv'), 'utf8').split('\n').slice(1).filter(Boolean)) { const [n, kind, ...why] = l.split(','); if (kind === 'looks') eye[+n] = why.join(','); }
const total = (o, W) => { let s = 0, t = 0; for (const [k, w] of Object.entries(W)) if (o[k] !== undefined) { s += w * o[k]; t += w; } return t ? Math.round(100 * s / t) : 0; };
for (const r of rows) {
  const bonus = r.mode === 'pour' || r.mode === 'tilt';
  r.funScore = r.flags.includes('hard-fail') || r.flags.includes('error') ? 0 : total(r.fun, bonus ? BONUS_W : FUN_W);
  r.looksScore = total(r.lk, LOOKS_W);
  if (r.flags.includes('same-colour-jars')) r.looksScore = Math.min(r.looksScore, 10);
  if (eye[r.n]) { r.flags.push('claude-eye'); r.looksScore = Math.min(r.looksScore, 30); r.eye = eye[r.n]; }
}

// ---------- write ----------
const funKeys = Object.keys(FUN_W), lkKeys = Object.keys(LOOKS_W);
const esc = s => /[",]/.test(s) ? '"' + String(s).replace(/"/g, '""') + '"' : s;
const head = ['n', 'world', 'index', 'mode', 'name', 'fun', 'looks', ...funKeys.map(k => 'f_' + k), ...lkKeys.map(k => 'l_' + k), 'moves', 'idle', 'secPerMove', 'rGap', 'gGap', 'busy', 'lenRatio', 'nearest', 'sweep', 'flags'];
const lines = [head.join(',')];
for (const r of rows) {
  const S = r.best, raw = r.raw || {};
  lines.push([r.n, r.w + 1, r.i + 1, r.mode, esc(r.name), r.funScore, r.looksScore,
    ...funKeys.map(k => r.fun[k] === undefined ? '' : r.fun[k].toFixed(2)), ...lkKeys.map(k => r.lk[k].toFixed(2)),
    S ? S.moves : '', raw.idle ?? '', raw.secPerMove ?? '', raw.rGap ?? '', raw.gGap ?? '', raw.busy ?? '', raw.lenRatio ?? '', raw.nearest ?? '', raw.sweep ?? '', esc(r.flags.join(' '))].join(','));
}
fs.writeFileSync(path.join(__dirname, 'scores.csv'), lines.join('\n') + '\n');
fs.writeFileSync(path.join(OUT, 'scores.json'), JSON.stringify(rows.map(r => ({ n: r.n, w: r.w, i: r.i, mode: r.mode, name: r.name, fun: r.funScore, looks: r.looksScore, f: r.fun, l: r.lk, raw: r.raw, flags: r.flags, eye: r.eye }))));
const played = rows.filter(r => r.P && r.P.search).length, fails = rows.filter(r => r.flags.includes('hard-fail'));
console.log('levels', N, 'played', played, 'hard fails', fails.length, fails.slice(0, 20).map(r => r.n).join(' '));
console.log('flags', Object.entries(rows.flatMap(r => r.flags.map(f => f.split(':')[0])).reduce((a, f) => (a[f] = (a[f] || 0) + 1, a), {})));
