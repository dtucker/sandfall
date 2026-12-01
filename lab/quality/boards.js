// Screenshots the starting board of the given levels at iPhone 16 size (393x852, safe areas 59/34).
//   node quality/boards.js 12 40 2000 ...   -> out/boards/<n>.png   (needs sf_hook.html: python3 mkhook.py)
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
const lvs = process.argv.slice(2).map(Number), dir = path.join(__dirname, 'out', 'boards');
fs.mkdirSync(dir, { recursive: true });
(async () => {
  const b = await chromium.launch();
  for (const n of lvs) {
    const f = path.join(dir, n + '.png'); if (fs.existsSync(f)) continue;
    // a fresh page per level: a bonus level's overlay would otherwise cover the next board
    const p = await b.newPage({ viewport: { width: 393, height: 852 }, deviceScaleFactor: 1 });
    await p.addInitScript(() => { localStorage.setItem('sandfall-unlock', '1'); localStorage.setItem('sandfall-seen', JSON.stringify({ slide: 1, pots: 1, blocks: 1, gems: 1, belt: 1, rocks: 1, hidden: 1, packed: 1, rainbow: 1 })); });
    await p.goto('file://' + path.join(__dirname, '..', 'sf_hook.html')); await p.waitForTimeout(300);
    await p.evaluate(() => { const st = document.createElement('style'); st.textContent = [...document.querySelectorAll('style')].map(s => s.textContent).join('\n').split('env(safe-area-inset-top,0px)').join('59px').split('env(safe-area-inset-bottom,0px)').join('34px'); document.head.append(st); document.getElementById('title').hidden = true; });
    await p.evaluate(n => { __T.closeMap(); const m = __T.levelMode(n); if (m === 'pour' || m === 'tilt') __T.openLab(-1, __T.mapLabDef(n)); else __T.startLevel(n); __T.hideOverlay(); dispatchEvent(new Event('resize')); }, n);
    await p.waitForTimeout(350);
    await p.evaluate(() => document.querySelectorAll('#coach,.toast').forEach(e => e.hidden = true));
    await p.screenshot({ path: f });
    await p.close();
  }
  await b.close();
})();
