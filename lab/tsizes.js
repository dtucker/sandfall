const { chromium } = require('playwright');
const SIZES = [['SE', 375, 667, 20, 0], ['mini', 375, 812, 50, 34], ['16', 393, 852, 59, 34], ['Plus', 430, 932, 59, 34], ['ProMax', 440, 956, 62, 34], ['iPad', 820, 1180, 24, 20]];
(async () => { const b = await chromium.launch();
for (const [name, w, h, top, bot] of SIZES) {
  const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: 2 });
  await p.addInitScript(() => { const st = {}; for (let i = 0; i < 30; i++) st['L' + i] = 1; localStorage.setItem('sandfall-stars', JSON.stringify(st)); localStorage.setItem('sandfall-layout', '3'); });
  await p.goto('file://' + process.cwd() + '/' + (process.env.F || 'sf_hook.html')); await p.waitForTimeout(400);
  // stand in for the phone's safe areas
  await p.evaluate(([t, bb]) => { const st = document.createElement('style'); st.textContent = [...document.querySelectorAll('style')].map(s => s.textContent).join('\n').split('env(safe-area-inset-top,0px)').join(t + 'px').split('env(safe-area-inset-bottom,0px)').join(bb + 'px').split('env(safe-area-inset-top)').join(t + 'px').split('env(safe-area-inset-bottom)').join(bb + 'px'); document.head.append(st); window.dispatchEvent(new Event('resize')); }, [top, bot]);
  await p.waitForTimeout(900);
  await p.evaluate(([t, bb]) => { const d = document.createElement('div'); d.style.cssText = `position:fixed;left:0;right:0;top:0;height:${t}px;background:rgba(255,0,255,.25);z-index:9999;pointer-events:none`; const e = d.cloneNode(); e.style.top = 'auto'; e.style.bottom = '0'; e.style.height = bb + 'px'; document.body.append(d, e); }, [top, bot]);
  await p.screenshot({ path: `tour/t-${name}.png` });
  const info = await p.evaluate(() => { const r = s => { const e = document.querySelector(s); if (!e) return null; const b = e.getBoundingClientRect(); return [Math.round(b.left), Math.round(b.top), Math.round(b.right), Math.round(b.bottom)]; };
    return { vw: innerWidth, vh: innerHeight, sw: document.documentElement.scrollWidth, sh: document.documentElement.scrollHeight, tcol: r('.tcol'), poster: r('#tPoster'), btns: r('#tPlay') && r('#tPlay').concat(r('#tWorlds') || []), stats: r('#tStats') }; });
  console.log(name, JSON.stringify(info));
  await p.close();
}
await b.close(); })();
