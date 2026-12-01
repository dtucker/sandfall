const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 400, height: 860 } });
  await p.goto('file://' + process.argv[2]); await p.waitForTimeout(500);
  for (const i of [6, 7, 8]) {
    const r = await p.evaluate((i) => {
      const X = window.__LAB; X.openLab(i); const L = X.lab, M = X.LAB_MODES[L.type], GW = X.GW, GH = X.GH;
      const run = n => { for (let k = 0; k < n; k++) { L.t += 1 / 60; for (let s = 0; s < X.SAND_STEPS; s++) X.stepSand(L.S); M.drain(L); } };
      if (L.type === 'tilt') {
        // greedy: look at what sits on the bottom gate; open if it's mostly the gate's color,
        // otherwise turn toward the side whose gate color matches the most sand by that gate
        // look-ahead on copies: for each way to turn (or none), settle and count what drains
        const clone = SS => { const T = X.newSand(); for (const g of SS.g) if (g) T.g[g.y * GW + g.x] = { ...g }; X.wakeAll(T); return T; };
        const trial = (d) => {
          const C = { ...L, S: clone(L.S), gates: L.gates.map(g => ({ ...g })), good: L.good, moves: L.moves };
          if (d === 2) { M.turn(C, 1); M.turn(C, 1); } else if (d) M.turn(C, d);
          for (let k = 0; k < 60; k++) { for (let s2 = 0; s2 < X.SAND_STEPS; s2++) X.stepSand(C.S); M.drain(C); }
          return C.good - L.good;
        };
        for (let it = 0; it < 80 && L.total - L.good > L.total * 0.01; it++) {
          const opts = [0, 1, -1, 2].map(d => [d, trial(d)]);
          opts.sort((a, b) => b[1] - a[1]);
          const d = opts[0][1] > 0 ? opts[0][0] : 1;
          if (d === 2) { M.turn(L, 1); M.turn(L, 1); } else if (d) M.turn(L, d);
          run(60);
        }
        return { type: 'tilt', drained: +(L.good / L.total).toFixed(3), turns: L.moves, secs: (L.t||0) };
      } else {
        // dig: open a straight shaft from the chamber floor to each cup, one at a time,
        // under whichever part of the floor shows that cup's color the most
        return { type: 'dig', skip: true };
      }
    }, i);
    console.log(i, JSON.stringify(r));
  }
  await b.close();
})();
