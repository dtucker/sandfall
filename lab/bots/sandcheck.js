require(process.argv[2]);
// Sand side, with the normal reach: if any pot could be put anywhere along the top edge
// (the tray check covers getting it there), does all the sand drain?
for (const lv of process.argv.slice(3).map(Number)) {
  T.startLevel(lv); T.hideOverlay();
  const all = T.pieces.filter(p => p.jar), GC = 6;
  let t = 0, stall = 0, last = T.rem;
  while (t < 60 * 900 && !T.finishing) {
    if (t % 30 === 0) {
      const live = all.filter(p => T.pieces.includes(p));
      let best = null, bv = 0;
      for (const p of live) {
        const w = Math.max(...p.cells.map(x => x[1])) + 1;
        for (let c = 0; c <= GC - w; c++) { const s = p.c; p.c = c; const n = T.reachCount(p, p.jar.c); p.c = s; if (n > bv) { bv = n; best = [p, c]; } }
      }
      live.forEach(p => { p.r = 5; });
      if (best) { best[0].r = 0; best[0].c = best[1]; }
    }
    T.tick(1 / 60); t++;
    if (T.rem < last) { last = T.rem; stall = 0; } else if (++stall > 60 * 20) break;
  }
  for (let k = 0; k < 400 && !T.overlayOn; k++) T.tick(1 / 60);
  console.log(JSON.stringify({ lv, sandOk: T.finishing, left: Math.round(100 * T.rem / 36864) + '%', secs: Math.round(t / 60) }));
}
