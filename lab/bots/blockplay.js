const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2 });
  const errs = []; p.on('pageerror', e => errs.push(e.message + ' @ ' + (e.stack || '').split('\n')[1]));
  await p.goto('file://' + process.argv[2]);
  await p.evaluate(() => { localStorage.setItem('sandfall-unlockAll', 'true'); localStorage.setItem('sandfall-seen', JSON.stringify({ gems: 1, slide: 1, blocks: 1, pots: 1 })); });
  await p.reload(); await p.waitForTimeout(600);
  await p.click('.node >> nth=' + (process.argv[3] || 2)); await p.click('#mapSheet .primary'); await p.waitForTimeout(600);
  // drag each top-row pot sideways a little so some drink
  const cv = await p.$eval('#c', c => { const r = c.getBoundingClientRect(); return { x: r.x, y: r.y, w: r.width, h: r.height }; });
  await p.screenshot({ path: 'shots/blocks2.png' });
  console.log(JSON.stringify(errs)); await b.close();
})();
