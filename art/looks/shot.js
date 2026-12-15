const { chromium } = require('playwright');
(async () => { const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 2600, height: 1000 }, deviceScaleFactor: 1 });
await p.goto('file://' + process.cwd() + '/' + (process.argv[2]||'pilot.html')); await p.waitForTimeout(800);
await p.screenshot({ path: process.argv[3]||'pilot.png', fullPage: true }); await b.close(); })();
