// Drag fixtures: random finger paths on tray levels, and where every piece ends up, from the web version's drag
// code (dragSlide for slide levels, dragFree for blocks, endDrag's snap). The Swift Tray must match.
//   node tools/export/drags.js     (from the repo root; needs lab/quality/tq.js: python3 lab/quality/mkq.py)
// Writes native/SandfallKit/Tests/SandfallKitTests/Drags/drags.json
const fs = require('fs'), path = require('path');
const H = require(path.join(__dirname, '..', '..', 'lab', 'quality', 'harness.js'));
const TT = H.T, Q = H.Q;
let s = 12345;
const rnd = () => { s = (s * 16807) % 2147483647; return s / 2147483647; };
const out = { version: 1, cases: [] };
const levels = [];
for (let n = 0; n < TT.LEVEL_COUNT; n++) { const m = TT.levelMode(n); if (m === 'slide' || m === 'blocks') levels.push(n); }
// a spread of levels: every 11th tray level
for (const n of levels.filter((_, i) => i % 11 === 0)) {
  H.seed(n + 1); TT.startLevel(n); TT.hideOverlay();
  const L = Q.L, cellW = L.cellW, rowH = L.rowH, mode = Q.mode;
  const start = Q.pieces.slice();
  const drags = [];
  for (let d = 0; d < 12; d++) {
    const ps = Q.pieces, k = (rnd() * ps.length) | 0, p = ps[k];
    // a wandering finger: a few legs, each mostly along one axis with some wobble, in points
    const pathPts = []; let x = 0, y = 0;
    const legs = 1 + ((rnd() * 3) | 0);
    for (let l = 0; l < legs; l++) {
      const horiz = rnd() < 0.5, len = (rnd() * 4 - 2) * (horiz ? cellW : rowH), steps = 4 + ((rnd() * 10) | 0);
      for (let i = 0; i < steps; i++) {
        if (horiz) { x += len / steps; y += (rnd() - 0.5) * 6; } else { y += len / steps; x += (rnd() - 0.5) * 6; }
        pathPts.push([+x.toFixed(3), +y.toFixed(3)]);
      }
    }
    Q.drag = { piece: p, x: 0, y: 0, id: 1, r0: p.r, c0: p.c, axis: null, moved: false, bumped: false };
    const blocked = [];
    for (const [px, py] of pathPts) blocked.push(mode === 'blocks' ? Q.dragFree({ clientX: px, clientY: py }) : Q.dragSlide({ clientX: px, clientY: py }));
    const before = start.map(q => [q.r, q.c]);
    const axis = Q.drag.axis || null;
    Q.endDrag();
    const snap = start.map(q => [q.sr === undefined ? q.r : q.sr, q.sc === undefined ? q.c : q.sc]);
    Q.finishSnap();
    drags.push({ piece: start.indexOf(p), path: pathPts, blocked, axis, before, snap });
  }
  out.cases.push({ n, mode, rows: Q.GR, cellW, rowH, drags });
}
const f = path.join(__dirname, '..', '..', 'native', 'SandfallKit', 'Tests', 'SandfallKitTests', 'Drags', 'drags.json');
fs.writeFileSync(f, JSON.stringify(out) + '\n');
console.log('cases', out.cases.length, 'drags', out.cases.reduce((a, c) => a + c.drags.length, 0), fs.statSync(f).size);
