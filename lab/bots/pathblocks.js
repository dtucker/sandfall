require('./stub.js');
const n = +process.argv[2];
T.startLevel(n); T.hideOverlay();
let r = 11; const rnd = () => (r = (r * 16807) % 2147483647) / 2147483647;
const wob = () => (rnd() - 0.5) * 0.4;
let ticks = 0, drags = 0, routed = 0;
function occ(except) {
  const GR = T.GRr, o = Array.from({ length: GR }, () => Array(6).fill(false));
  T.pieces.forEach(p => { if (p === except) return; p.cells.forEach(([a, b]) => { const rr = Math.round(p.r + a), cc = Math.round(p.c + b); if (o[rr]) o[rr][cc] = true; }); });
  return o;
}
// shortest route through open cells for a piece made of cells, as a list of corner points
function route(p, tr, tc) {
  const GR = T.GRr, o = occ(p), fits = (r0, c0) => p.cells.every(([a, b]) => r0 + a >= 0 && r0 + a < GR && c0 + b >= 0 && c0 + b < 6 && !o[r0 + a][c0 + b]);
  const start = [Math.round(p.r), Math.round(p.c)], key = (a, b) => a * 10 + b, prev = new Map([[key(...start), null]]);
  const q = [start];
  while (q.length) {
    const [a, b] = q.shift();
    if (a === tr && b === tc) { const out = []; let k = key(a, b), cur = [a, b]; while (cur) { out.unshift(cur); cur = prev.get(key(...cur)); } return out; }
    for (const [da, db] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const na = a + da, nb = b + db;
      if (!fits(na, nb) || prev.has(key(na, nb))) continue;
      prev.set(key(na, nb), [a, b]); q.push([na, nb]);
    }
  }
  return null;
}
for (; ticks < 60000 && !T.finishing; ticks++) {
  if (ticks % 12 === 0) {
    const jars = T.pieces.filter(p => p.jar), want = [0, 1, 2, 3, 4, 5].map(k => T.wantG(k));
    const drinking = j => j.r < 0.05 && want[Math.round(j.c)] === j.jar.c;
    let done = false;
    for (const j of jars.filter(j => !drinking(j)).sort(() => rnd() - 0.5)) {
      const wide = j.cells.some(([a, b]) => b === 1) ? 2 : 1;
      let path = null;
      for (let k = 0; k < 6 && !path; k++) if (want[k] === j.jar.c) { const p2 = route(j, 0, Math.min(k, 6 - wide)); if (p2 && p2.length >= 2) path = p2; }
      if (!path) continue;
      // drag through each corner of the route in one continuous, slightly wobbly motion
      const pts = [], r0 = j.r, c0 = j.c;
      for (let i = 1; i < path.length; i++) for (let s = 1; s <= 4; s++) {
        const a = path[i - 1], b = path[i];
        pts.push([(a[1] + (b[1] - a[1]) * s / 4) - c0 + wob(), (a[0] + (b[0] - a[0]) * s / 4) - r0 + wob()]);
      }
      const end = T.DR(j, pts); drags++; routed++;
      done = true; break;
    }
    if (!done) {
      // nothing can get through: shove a random piece one cell somewhere
      const q = T.pieces[(rnd() * T.pieces.length) | 0];
      const d = [[0, 1], [1, 0], [-1, 0], [0, -1]][(rnd() * 4) | 0];
      T.DR(q, [[d[0] * 0.5 + wob(), d[1] * 0.5 + wob()], [d[0] + wob() * 0.5, d[1] + wob() * 0.5]]); drags++;
    }
  }
  T.tick(1 / 60);
}
console.log('block level', n + 1, 'finished', T.finishing, 'secs', (ticks / 60).toFixed(0), 'drags', drags, 'routed jar drags', routed);
