const { chromium } = require('playwright');
const WS = (process.env.WS || '1,2,5,9,13,17,21,26,30,35').split(',').map(Number);
(async () => { const b = await chromium.launch();
for (const [name, w, h, top, bot] of [['SE', 375, 667, 20, 0], ['16', 393, 852, 59, 34]]) for (const wd of WS) {
  const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: 1 });
  await p.addInitScript(wd => { const st = {}; for (let i = 0; i < 5; i++) st['L' + (wd * 71 + i)] = 1; localStorage.setItem('sandfall-stars', JSON.stringify(st)); localStorage.setItem('sandfall-layout', '3');
    localStorage.setItem('sandfall-order', JSON.stringify([0, wd])); localStorage.setItem('sandfall-level', String(wd * 71 + 5)); }, wd);
  await p.goto('file://' + process.cwd() + '/sf_hook.html'); await p.waitForTimeout(300);
  await p.evaluate(([t, bb]) => { const st = document.createElement('style'); st.textContent = [...document.querySelectorAll('style')].map(s => s.textContent).join('\n').split('env(safe-area-inset-top,0px)').join(t + 'px').split('env(safe-area-inset-bottom,0px)').join(bb + 'px'); document.head.append(st); __T.openTitle(); }, [top, bot]);
  await p.waitForTimeout(900);
  await p.screenshot({ path: `tour/tw-${name}-${wd}.png` });
  const o = await p.evaluate(() => { const tc = document.querySelector('.tcol').getBoundingClientRect(), ps = document.querySelector('#tPoster > *'); const pr = ps ? ps.getBoundingClientRect() : null;
    const over = [...document.querySelectorAll('.tcol *')].filter(e => { const r = e.getBoundingClientRect(); return r.width && (r.right > innerWidth + 1 || r.left < -1 || r.bottom > innerHeight + 1); }).map(e => e.id || e.className).slice(0, 4);
    return { tcolTop: Math.round(tc.top), posterBottom: pr && Math.round(pr.bottom), overflow: over, scroll: document.documentElement.scrollHeight > innerHeight + 1 }; });
  console.log(name, wd, JSON.stringify(o));
  await p.close();
}
await b.close(); })();
