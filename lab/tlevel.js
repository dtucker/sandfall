const { chromium } = require('playwright');
const LV = (process.env.LV || '3,4,5,80').split(',').map(Number);
const SZ = (process.env.SZ || 'SE:375:667:20:0,16:393:852:59:34').split(',').map(x => x.split(':'));
const OUT = process.env.OUT || 'lv';
(async () => { const b = await chromium.launch();
for (const [name, w, h, top, bot] of SZ) for (const n of LV) {
  const p = await b.newPage({ viewport: { width: +w, height: +h }, deviceScaleFactor: 1 });
  await p.addInitScript(() => { localStorage.setItem('sandfall-unlock', '1'); localStorage.setItem('sandfall-seen', JSON.stringify({ slide: 1, pots: 1, blocks: 1, gems: 1, belt: 1 })); });
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.goto('file://' + process.cwd() + '/sf_hook.html'); await p.waitForTimeout(300);
  await p.evaluate(([t, bb, n]) => { const st = document.createElement('style'); st.textContent = [...document.querySelectorAll('style')].map(s => s.textContent).join('\n').split('env(safe-area-inset-top,0px)').join(t + 'px').split('env(safe-area-inset-bottom,0px)').join(bb + 'px'); document.head.append(st);
    document.getElementById('title').hidden = true; __T.closeMap(); __T.startLevel(n); __T.hideOverlay(); dispatchEvent(new Event('resize')); }, [top, bot, n]);
  await p.waitForTimeout(800);
  await p.evaluate(() => document.querySelectorAll('#coach,.toast').forEach(e => e.hidden = true));
  await p.screenshot({ path: `tour/${OUT}-${name}-${n}.png` });
  const o = await p.evaluate(() => { const r = s => { const e = document.querySelector(s); if (!e) return null; const b = e.getBoundingClientRect(); return [Math.round(b.top), Math.round(b.bottom), Math.round(b.height)]; };
    return { hud: r('.app .hud'), meter: r('.app .meter'), stage: r('#stage'), canvas: r('#c'), dock: r('.dock'), H: innerHeight }; });
  console.log(name, n, JSON.stringify(o), errs.join('|'));
  await p.close();
}
await b.close(); })();
