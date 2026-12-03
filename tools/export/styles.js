// Exports the per-world type styles the web sets in each theme's own CSS (not in its tokens): the title logo's size,
// colour, slant, turn, outline and first-letter colour; the tagline and movement lines; the gallery heading and the
// level heading (N12). Read from computed styles in Chromium, at a phone width (393) and an iPad width (1024).
//   node tools/export/styles.js         (from the repo root)
//   -> native/Sandfall/Resources/Themes/styles.json
const { execFileSync } = require('child_process');
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');
const root = path.resolve(__dirname, '..', '..');
const out = path.join(root, 'native', 'Sandfall', 'Resources', 'Themes', 'styles.json');

const PARTS = { logo: '.logo', logoLetter: '.logo span', tag: '.tag', movement: '.tmv', kicker: '#mapWnum',
  galleryName: '#mapName', galleryMovement: '#mapMv', levelName: '.hud h1', levelKicker: '.hud .kick' };

(async () => {
  execFileSync('python3', [path.join(__dirname, 'hook.py')], { stdio: 'inherit' });
  const browser = await chromium.launch();
  const result = { version: 1, widths: [393, 1024], worlds: [] };
  const per = [];
  for (const W of result.widths) {
    const page = await browser.newPage({ viewport: { width: W, height: W === 393 ? 852 : 1366 } });
    await page.goto('file://' + path.join(__dirname, 'build', 'export_hook.html'));
    await page.waitForFunction(() => window.__X);
    per.push(await page.evaluate(PARTS => {
      const X = window.__X, all = [];
      const num = s => Math.round(parseFloat(s) * 100) / 100;
      for (let w = 0; w < X.WORLDS.length; w++) {
        X.applyTheme(w);
        const o = {};
        for (const [k, sel] of Object.entries(PARTS)) {
          const el = document.querySelector(sel);
          if (!el) continue;
          const cs = getComputedStyle(el), fl = getComputedStyle(el, '::first-letter');
          const m = (cs.transform.match(/matrix\(([^)]+)\)/) || [, '1,0,0,1,0,0'])[1].split(',').map(Number);
          o[k] = { color: cs.color, size: num(cs.fontSize), style: cs.fontStyle, weight: +cs.fontWeight, family: cs.fontFamily,
            tracking: cs.letterSpacing === 'normal' ? 0 : num(cs.letterSpacing), lineHeight: cs.lineHeight === 'normal' ? 0 : num(cs.lineHeight),
            case: cs.textTransform, transform: m.slice(0, 4).map(v => Math.round(v * 1000) / 1000),
            stroke: num(cs.webkitTextStrokeWidth) || 0, strokeColor: cs.webkitTextStrokeColor,
            firstLetter: fl.color !== cs.color ? fl.color : null, shadow: cs.textShadow === 'none' ? null : cs.textShadow };
        }
        all.push(o);
      }
      return all;
    }, PARTS));
    await page.close();
  }
  await browser.close();
  for (let w = 0; w < per[0].length; w++) result.worlds.push({ world: w, phone: per[0][w], ipad: per[1][w] });
  fs.writeFileSync(out, JSON.stringify(result) + '\n');
  console.log('styles.json', result.worlds.length);
})().catch(e => { console.error(e); process.exit(1); });
