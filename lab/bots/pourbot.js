const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 400, height: 860 } });
  await p.goto('file://' + process.argv[2]); await p.waitForTimeout(500);
  for (const i of [0, 1, 2]) {
    const r = await p.evaluate((i) => {
      const X = window.__LAB; X.openLab(i); const L = X.lab, M = X.LAB_MODES.pour, GW = X.GW, GH = X.GH;
      L.done = true; // drive it by hand; no auto finish
      const run = n => { for (let k = 0; k < n; k++) { M.tick.call(M, L); for (let s = 0; s < X.SAND_STEPS; s++) X.stepSand(L.S); } };
      const surf = x => { for (let y = GH - 1; y >= 0; y--) if (!L.S.g[y * GW + x]) return y; return -1; };
      let guard = 0;
      while (L.left.some(v => v > 0) && guard++ < 4000) {
        // pour at the lowest spot whose target color still has sand
        let best = -1, by = -1, bc = -1;
        for (let x = 2; x < GW - 2; x += 3) { const y = surf(x); if (y < 0) continue; let c = L.T[y * GW + x]; if (c < 0 || L.left[c] <= 0) c = L.left.findIndex(v => v > 0); if (y > by) { by = y; best = x; bc = c; } }
        if (best < 0) break;
        L.sel = bc; L.spout = best; L.pouring = true; run(3); L.pouring = false; run(2);
      }
      run(400);
      return { score: M.score(L), guard };
    }, i);
    console.log('pour', i, JSON.stringify(r));
  }
  await b.close();
})();
