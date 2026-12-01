// node shotsC.js prefix size lastLevel steps...
const { chromium } = require('playwright');
const SZ = { se: [375, 667], i15: [393, 852], ipad: [820, 1180] };
const [prefix, size, last, ...steps] = process.argv.slice(2);
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: SZ[size][0], height: SZ[size][1] }, deviceScaleFactor: 2 });
  const errs = []; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error') errs.push('console: ' + m.text()); });
  await p.addInitScript(last => {
    const st = {}; for (let n = 0; n < 1400; n++) if (n % 71 < 40) st['L' + n] = 1 + (n % 3);
    localStorage.setItem('sandfall-layout', '3'); localStorage.setItem('sandfall-stars', JSON.stringify(st));
    localStorage.setItem('sandfall-gems', '40'); localStorage.setItem('sandfall-unlockAll', 'true'); localStorage.setItem('sandfall-level', last);
    localStorage.setItem('sandfall-seen', JSON.stringify({ slide: 1, pots: 1, blocks: 1, gems: 1 }));
  }, last);
  await p.goto('file://' + process.cwd() + '/sf_hook.html'); await p.waitForTimeout(1500);
  for (const st of steps) {
    const [name, js] = st.split('|');
    try { if (js) await p.evaluate(js); } catch (e) { errs.push(name + ': ' + e.message); }
    await p.waitForTimeout(900);
    await p.screenshot({ path: `tour/${prefix}-${name}.png` });
  }
  if (errs.length) console.log(errs.filter(e => !/fonts.g/.test(e)).slice(0, 8));
  await b.close();
})();
