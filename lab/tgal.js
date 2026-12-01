const { chromium } = require('playwright');
const WS = (process.env.WS || '0,2,9,13,21,35').split(',').map(Number);
const SZ = (process.env.SZ || 'SE:375:667:20:0,16:393:852:59:34,PM:440:956:62:34,iPad:820:1180:24:20').split(',').map(x => x.split(':'));
(async () => { const b = await chromium.launch();
for (const [name, w, h, top, bot] of SZ) for (const wd of WS) {
  const p = await b.newPage({ viewport: { width: +w, height: +h }, deviceScaleFactor: 1 });
  await p.addInitScript(wd => { const st = {}; for (let i = 0; i < 14; i++) st['L' + (wd * 71 + i)] = i % 3 ? 3 : 1; localStorage.setItem('sandfall-stars', JSON.stringify(st));
    localStorage.setItem('sandfall-order', JSON.stringify(wd ? [0, wd] : [0])); localStorage.setItem('sandfall-level', String(wd * 71 + 14)); }, wd);
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.goto('file://' + process.cwd() + '/sf_hook.html'); await p.waitForTimeout(300);
  await p.evaluate(([t, bb, wd]) => { const st = document.createElement('style'); st.textContent = [...document.querySelectorAll('style')].map(s => s.textContent).join('\n').split('env(safe-area-inset-top,0px)').join(t + 'px').split('env(safe-area-inset-bottom,0px)').join(bb + 'px'); document.head.append(st); document.getElementById('title').hidden = true; __T.openMap(wd, 'world'); }, [top, bot, wd]);
  await p.waitForTimeout(900);
  await p.evaluate(() => document.getElementById('mapScroll').scrollTop = 0);
  await p.waitForTimeout(200);
  await p.screenshot({ path: `tour/g-${name}-${wd}.png` });
  const o = await p.evaluate(() => { const nodes = [...document.querySelectorAll('#mapBoard .node')]; const r0 = nodes[0].getBoundingClientRect();
    const cols = nodes.filter(n => Math.abs(n.getBoundingClientRect().top - r0.top) < 2).length;
    const over = [...document.querySelectorAll('#map *')].filter(e => { const r = e.getBoundingClientRect(); return r.width && (r.right > innerWidth + 1 || r.left < -1); }).map(e => e.className).slice(0, 4);
    return { nodes: nodes.length, cols, frame: Math.round(r0.width), bonus: document.querySelectorAll('.node.bonus').length, overflow: over }; });
  console.log(name, wd, JSON.stringify(o), errs.join('|'));
  await p.close();
}
await b.close(); })();
