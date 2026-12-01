require(process.argv[2]);
// Sand side only: at every moment, put the pot that can drink the most right now at the
// best top-edge spot (ignoring how it would get there). Does all the sand get drunk?
const lv = +process.argv[3];
T.startLevel(lv); T.hideOverlay();
const all = T.pieces.slice();
const caps = {}; all.forEach(p => caps[p.jar.c] = (caps[p.jar.c] || 0) + p.jar.cap);
const sand = {}; T.grains().forEach(g => { if (g.kd === 0) sand[g.c] = (sand[g.c] || 0) + 1; });
console.log('capacity per color', JSON.stringify(caps), 'sand per color', JSON.stringify(sand));
let t = 0, stall = 0, last = T.rem;
while (t < 60 * 900 && !T.finishing) {
  if (t % 30 === 0) {
    const live = all.filter(p => T.pieces.includes(p));
    let best = null, bv = 0;
    for (const p of live) {
      const w = Math.max(...p.cells.map(x => x[1])) + 1;
      for (let c = 0; c <= 6 - w; c++) {
        const save = [p.r, p.c]; p.r = 0; p.c = c;
        let n = 0; for (const s of T.spans(p)) for (let x = s.lo; x <= s.hi; x++) { for (let k = 0; k < 18; k++) { const b = T.grains; } }
        // count matching grains within reach under this placement
        n = 0; const G = T.left();
        p.r = save[0]; p.c = save[1];
        // cheap scorer via reachCount on a temporary placement
        p.r = 0; p.c = c; n = T.reachCount(p, p.jar.c); p.r = save[0]; p.c = save[1];
        if (n > bv) { bv = n; best = [p, c]; }
      }
    }
    // only the chosen pot sits on the top edge
    live.forEach(p => { p.r = 3; });
    if (best) { best[0].r = 0; best[0].c = best[1]; }
  }
  T.tick(1 / 60); t++;
  if (T.rem < last) { last = T.rem; stall = 0; } else stall++;
  if (stall > 60 * 30) break;
}
const left = {}; T.grains().forEach(g => { if (g.kd === 0) left[g.c] = (left[g.c] || 0) + 1; });
console.log('level', lv + 1, 'finished:', T.finishing, 'time', (t / 60).toFixed(0) + 's', 'sand left', JSON.stringify(left), 'pots left', all.filter(p => T.pieces.includes(p)).map(p => p.jar.c + ':' + p.jar.got + '/' + p.jar.cap).join(' '));
