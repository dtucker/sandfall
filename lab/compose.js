const { chromium } = require('playwright'); const fs = require('fs');
const S = [
  [1, 'Drain the picture.', 'Fill the jars.', '#efe8da', '#151515', '#d6392b'],
  [2, 'Every picture', 'is made of sand.', '#151a2e', '#f1e6c8', '#c9a24a'],
  [3, 'Slide the pots.', 'Catch every colour.', '#f7c6d0', '#151515', '#1f4f9e'],
  [4, 'Fill a gallery', 'in 36 art styles.', '#151a2e', '#f1e6c8', '#c9a24a'],
  [5, 'Pick your path.', 'Fill the shelf.', '#efe8da', '#151515', '#d6392b'],
];
(async () => { const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1320, height: 2868 }, deviceScaleFactor: 1 });
for (const [n, l1, l2, bg, fg, acc] of S) {
  const img = 'data:image/png;base64,' + fs.readFileSync(`appstore/raw-${n}.png`).toString('base64');
  fs.writeFileSync('appstore/_c.html', `<!doctype html><html><head><link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Jost:wght@500;800&display=swap">
  <style>html,body{margin:0;width:1320px;height:2868px;background:${bg};overflow:hidden;font-family:Jost,Futura,sans-serif}
  .cap{position:absolute;left:110px;right:110px;top:150px;color:${fg};font-weight:800;font-size:118px;line-height:1.02;letter-spacing:-.01em}
  .cap span{display:block}.cap span:last-child{color:${acc}}
  .ph{position:absolute;left:50%;top:560px;transform:translateX(-50%);width:1000px;height:2173px;border-radius:120px;overflow:hidden;
      box-shadow:0 0 0 22px #111,0 0 0 26px rgba(255,255,255,.12),0 60px 120px rgba(0,0,0,.35)}
  .ph img{width:100%;height:100%;display:block}</style></head>
  <body><div class="cap"><span>${l1}</span><span>${l2}</span></div><div class="ph"><img src="${img}"></div></body></html>`);
  await p.goto('file://' + process.cwd() + '/appstore/_c.html'); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(600);
  await p.screenshot({ path: `appstore/Sandfall-${n}.png` });
}
await b.close(); })();
