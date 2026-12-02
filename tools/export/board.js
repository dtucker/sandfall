// N6: the web board as reference for the native renderer.
//   node tools/export/board.js            writes the layout fixture (BoardLayout must match it)
//   node tools/export/board.js --shots    also screenshots each sample board at each device size, 3x, into
//                                         native/build/web/<device>-<n>.png (for tools/compare/sheet.py)
// Runs lab/sf_hook.html (python3 lab/mkhook.py) in Chromium. For each sample level and device size it starts the
// level, gives the stage the size the native board gets (safe area minus the 62 pt header), runs the web layout()
// and records L.
const { execFileSync } = require('child_process');
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const root = path.resolve(__dirname, '..', '..');
const shots = process.argv.includes('--shots');
// The 21 sample levels (belt, slide, blocks; light and dark worlds; early, middle and late). Keep in step with
// native/SandfallUITests/BoardScreenshotTests.swift.
const SAMPLES = [0, 1, 2, 105, 247, 389, 424, 566, 853, 854, 921, 1245, 1421, 1456, 1704, 1772, 2168, 2200, 2485, 2490, 2555];
// Device sizes in points: width, height, safe top, safe bottom. HEADER is the room N9's header will take.
const HEADER = 62;
const DEVICES = { iPhoneSE3rdgeneration: [375, 667, 20, 0], iPhone16: [393, 852, 59, 34], iPhone16ProMax: [440, 956, 62, 34], iPadPro13inchM4: [1032, 1376, 24, 20] };

(async () => {
  execFileSync('python3', ['mkhook.py'], { cwd: path.join(root, 'lab') });
  const b = await chromium.launch();
  const out = { header: HEADER, devices: DEVICES, samples: SAMPLES, layouts: [] };
  for (const [dev, [w, h, top, bot]] of Object.entries(DEVICES)) {
    const availW = w, availH = h - top - bot - HEADER;
    const p = await b.newPage({ viewport: { width: Math.max(w, 400), height: Math.max(h, 900) }, deviceScaleFactor: shots ? 3 : 1 });
    await p.addInitScript(() => { localStorage.setItem('sandfall-unlock', '1'); localStorage.setItem('sandfall-seen', JSON.stringify({ slide: 1, pots: 1, blocks: 1, gems: 1, belt: 1 })); });
    const errs = []; p.on('pageerror', e => errs.push(e.message));
    await p.goto('file://' + path.join(root, 'lab', 'sf_hook.html'));
    await p.waitForFunction(() => window.__T);
    for (const n of SAMPLES) {
      const L = await p.evaluate(([n, aw, ah]) => {
        document.getElementById('title').hidden = true; __T.closeMap(); __T.startLevel(n); __T.hideOverlay();
        const st = document.getElementById('stage');
        // pin the stage to the native board's room; the canvas sits at its top left
        Object.assign(st.style, { position: 'fixed', left: '0px', top: '0px', width: aw + 'px', height: ah + 'px', flex: 'none', margin: '0', padding: '0', zIndex: 50 });
        __T.layout();
        const L = __T.L, keep = {};
        for (const k of ['W', 'H', 'pad', 'top', 'P', 'jw', 'jh', 'drainY', 'gs', 'picX', 'picY', 'gridTop', 'rowH', 'cellW', 'slotTop', 'railY', 'qTop', 'qRows']) if (L[k] !== undefined) keep[k] = L[k];
        // FNV-1a over every cell's grain shade (0-3; 0xFF where there's no sand), row by row
        let h = 2166136261;
        for (const g of __T.cols.g) h = Math.imul(h ^ (g && g.kd === 0 ? g.s : 0xFF), 16777619) >>> 0;
        return { keep, shadeHash: h.toString(16).padStart(8, '0') };
      }, [n, availW, availH]);
      out.layouts.push({ device: dev, n, availW, availH, L: L.keep });
      if (dev === 'iPhone16') out.shades = Object.assign(out.shades || {}, { [n]: L.shadeHash });
      if (shots) {
        await p.evaluate(() => document.querySelectorAll('#coach,.toast,.hud,.dock').forEach(e => e.style.visibility = 'hidden'));
        await p.waitForTimeout(500);
        const dir = path.join(root, 'native', 'build', 'web'); fs.mkdirSync(dir, { recursive: true });
        await p.locator('#c').screenshot({ path: path.join(dir, `${dev}-${n}.png`) });
      }
    }
    if (errs.length) console.log(dev, 'page errors:', errs.join(' | '));
    await p.close();
  }
  await b.close();
  const f = path.join(root, 'native', 'SandfallKit', 'Tests', 'SandfallKitTests', 'Golden', 'layout.json');
  fs.writeFileSync(f, JSON.stringify(out, null, 1) + '\n');
  console.log('wrote', path.relative(root, f), out.layouts.length, 'layouts');
})();
