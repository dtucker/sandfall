// Q3: start-pot audit (Dan, Q2). Every level must have at least one usable pot in view at the start.
//   node quality/startpot.js            (from lab/, after finish.sh and quality/mkq.py)
// Belt: a front-row jar whose colour is already exposed at the bottom of the picture (or a wildcard jar).
// Also counts usable colours in the three visible rows. Slide/blocks: some pot can reach sand of its colour.
// Writes out/startpot.json: { n: { mode, front, rows3 } } and prints the failures.
const fs = require('fs'), path = require('path');
const H = require('./harness'); const { T, Q } = H;
const N = T.LEVEL_COUNT, out = {}, bad = [];
for (let n = 0; n < N; n++) {
  const m = T.levelMode(n);
  if (m !== 'belt' && m !== 'slide' && m !== 'blocks') continue;
  H.seed(n + 1); T.startLevel(n);
  if (m === 'belt') {
    const ex = T.exposed(), ok = c => c < 0 ? ex.size > 0 : ex.has(c);
    const front = Q.queues.filter(q => q.length && ok(q[0].c)).length;
    const rows3 = new Set(Q.queues.flatMap(q => q.slice(0, 3)).filter(j => ok(j.c)).map(j => j.c)).size;
    out[n] = { mode: m, front, rows3 };
  } else {
    let front = 0;
    Q.pieces.forEach(p => { if (!p.jar) return; for (let c = 0; c + (p.cells ? Math.max(...p.cells.map(x => x[1])) + 1 : 1) <= Q.GC; c++) { const sr = p.r, sc = p.c; p.r = 0; p.c = c; const k = T.reachCount(p, p.jar.c); p.r = sr; p.c = sc; if (k > 0) { front++; break; } } });
    out[n] = { mode: m, front };
  }
  if (!out[n].front) bad.push(n);
}
fs.writeFileSync(path.join(__dirname, 'out', 'startpot.json'), JSON.stringify(out));
const byMode = {}; bad.forEach(n => byMode[out[n].mode] = (byMode[out[n].mode] || 0) + 1);
console.log('no usable pot at start:', bad.length, byMode, bad.slice(0, 40).join(' '));
const belts = Object.values(out).filter(o => o.mode === 'belt');
console.log('belt front-usable histogram', belts.reduce((h, o) => (h[o.front] = (h[o.front] || 0) + 1, h), {}));
