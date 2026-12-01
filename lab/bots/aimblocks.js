require('./stub.js');
const n = +process.argv[2];
T.startLevel(n); T.hideOverlay();
let r = 11; const rnd = () => (r = (r * 16807) % 2147483647) / 2147483647;
let ticks = 0;
for (; ticks < 60000 && !T.finishing; ticks++) {
  if (ticks % 12 === 0) {
    const ps = T.pieces, jars = ps.filter(p => p.jar), blocks = ps.filter(p => !p.jar);
    // which spots have which color waiting
    const want = [0,1,2,3,4,5].map(k => T.wantG(k));
    const drinking = j => j.r < 0.05 && want[Math.round(j.c)] === j.jar.c;
    const idle = jars.filter(j => !drinking(j));
    const roll = rnd();
    if (roll < 0.6 && idle.length) {
      const j = idle[(rnd() * idle.length) | 0];
      const k = want.indexOf(j.jar.c);
      if (k >= 0) {
        // aim: an L-shaped drag, sideways then up, or up then sideways
        const dx = k - j.c, dy = -j.r;
        const path = [];
        if (rnd() < 0.5) { for (let i = 1; i <= 8; i++) path.push([dx * i / 8, 0]); for (let i = 1; i <= 8; i++) path.push([dx, dy * i / 8]); }
        else { for (let i = 1; i <= 8; i++) path.push([0, dy * i / 8]); for (let i = 1; i <= 8; i++) path.push([dx * i / 8, dy]); }
        T.DR(j, path);
      } else if (j.r < 0.05) T.DR(j, [[0, 1], [0, 2]]); // nothing for it at the top: step down out of the way
    } else {
      // shuffle something out of the way
      const pool = rnd() < 0.7 && blocks.length ? blocks : jars;
      const q = pool[(rnd() * pool.length) | 0];
      if (q) { const d = [[0, 2], [2, 0], [-2, 0], [0, -2]][(rnd() * 4) | 0]; T.DR(q, [[d[0] / 2, d[1] / 2], d]); }
    }
  }
  T.tick(1 / 60);
}
console.log('moves', T.moves, 'par', T.parMoves, 'block level', n + 1, 'finished', T.finishing, 'secs', (ticks / 60).toFixed(0), 'drained', Math.round(100 * (1 - T.rem / 36500)) + '%');
