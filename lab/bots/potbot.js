const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 400, height: 860 } });
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.goto('file://' + process.argv[2]); await p.waitForTimeout(500);
  for (const i of [6, 7, 8]) {
    const r = await p.evaluate((i) => {
      const X = window.__LAB; X.openLab(i); const L = X.lab, M = X.LAB_MODES.tilt, GW = X.GW, GH = X.GH;
      let ticks = 0;
      while (!L.done && ticks < 60 * 300) {
        if (ticks % 15 === 0 && L.pot) {
          // where is this color reachable along the bottom?
          const want = new Float32Array(GW);
          for (let x = 0; x < GW; x++) for (let k = 0; k < 18; k++) { const g = L.S.g[(GH - 1 - k) * GW + x]; if (g && g.c === L.pot.c) want[x] += k < 2 ? 1 : (1 - k / 18) ** 2; }
          let best = -1, bv = 0;
          for (let x = 17; x < GW - 17; x++) { let s = 0; for (let d = -10; d <= 10; d++) s += want[x + d] || 0; if (s > bv) { bv = s; best = x; } }
          L.target = best;
          
        }
        if (L.pot && L.target >= 0) {
          // steer: aim velocity at the target, never faster than 180 near the ends
          const dv = Math.max(-200, Math.min(200, (L.target - L.x) * 4)) - L.v;
          X.setTilt(Math.max(-1, Math.min(1, dv / 120)));
        }
        L.t += 1 / 60; M.tick(L, 1 / 60); for (let s = 0; s < X.SAND_STEPS; s++) X.stepSand(L.S);
        ticks++;
      }
      X.setTilt(0);
      const rem = L.art.keys.map(() => 0); for (const g of L.S.g) if (g) rem[g.c]++;
      const bottom = L.art.keys.map(() => 0); for (let x = 0; x < GW; x++) { const g = L.S.g[(GH - 1) * GW + x]; if (g) bottom[g.c]++; }
      return { done: L.done, broke: L.broke, secs: Math.round(L.t), sends: L.sends, pots: L.pots, potsDone: L.done_, rem, bottom, queue: L.queue.map(q => q.c + ':' + q.got + '/' + q.cap), cur: L.pot && (L.pot.c + ':' + L.pot.got + '/' + L.pot.cap) };
    }, i);
    console.log(i, JSON.stringify(r));
  }
  console.log(JSON.stringify(errs)); await b.close();
})();
