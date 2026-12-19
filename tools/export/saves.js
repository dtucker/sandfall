// Save samples: what the web game makes of a save when it loads it (migrations, world order, which levels are
// open, where "Next level" goes). The native Progress model (SandfallKit) must agree on every sample (N10).
//   node tools/export/saves.js           (from the repo root)
//   -> native/SandfallKit/Tests/SandfallKitTests/Saves/saves.json
// Each sample is a localStorage save as the web game (or the wrapper app's iCloud copy) holds it: every key starts
// with `sandfall-` and every value is a string (JSON for most keys). The game is loaded in Chromium with that save
// and these are recorded:
//   stored    every sandfall-* key right after loadSaves() and the boot's level check (before anything random)
//   level     the level the game opens on
//   open      one character per level, "1" if levelOpen
//   done      worlds whose last picture is finished (worldDone)
//   picksOwed, totals {pics, fin} (progressTotals: what Game Center is told)
//   next      nextLevelAfter(n) for a handful of n (-1: the world is done, pick the next world)
// Plus `routes`: every world's road (parents, side spots), which the native app computes itself.
// Re-running gives the same file (no randomness is recorded).
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const root = path.resolve(__dirname, '..', '..');
const out = path.join(root, 'native', 'SandfallKit', 'Tests', 'SandfallKitTests', 'Saves', 'saves.json');

let html = fs.readFileSync(path.join(root, 'lab', 'sandfall.html'), 'utf8');
html = html.replace(/<link rel="stylesheet" href="https:\/\/fonts.googleapis.com[^"]*">/g, '')
  .replace('<link rel="preconnect" href="https://fonts.googleapis.com">', '');
const snap = `(function(){const o={};for(let i=0;i<localStorage.length;i++){const k=localStorage.key(i);if(k.indexOf('sandfall-')===0)o[k]=localStorage.getItem(k);}return o;})()`;
const a1 = "if (!(saved >= 0 && saved < LEVEL_COUNT)) saved = 0;\n";
const a2 = "bootQuiet = false;\nopenMap(worldOf(saved), 'world');";
if (html.split(a1).length !== 2 || html.split(a2).length !== 2) throw new Error('anchor moved');
html = html.replace(a1, a1 + `window.__stored=${snap};window.__level=saved;\n`)
  .replace(a2, `window.__P={levelOpen,worldDone,picksOwed,progressTotals,nextLevelAfter,ROUTES,LEVEL_COUNT,SIZES,START,WORLDS};\n` + a2);

const S = v => JSON.stringify(v);
const stars = ns => Object.fromEntries(ns.map(n => ['L' + n, 1 + (n % 3)]));
const range = (a, b) => Array.from({ length: b - a }, (_, i) => a + i);
const world = w => range(w * 71, w * 71 + 71);
// levels in today's game (worlds of any size since 2026-12-14): "next" is only asked about real levels
const LEVELS = JSON.parse(fs.readFileSync(path.join(root, 'native', 'Sandfall', 'Resources', 'Levels', 'engine.json'))).levelCount;

// The samples. Old layouts: 1 = 15-level worlds, 2 = 30-level worlds, 3 = 71-level worlds (today).
const samples = [
  { name: 'new player', save: {} },
  { name: 'layout 3, a few pictures', save: {
    'sandfall-stars': S(stars([0, 1, 2, 3, 5])), 'sandfall-level': '5', 'sandfall-order': S([0]), 'sandfall-offer': S([]),
    'sandfall-layout': '3', 'sandfall-sound': '0', 'sandfall-savedAt': '1764460000000' } },
  { name: 'layout 3, world done, offer waiting', save: {
    'sandfall-stars': S(stars(world(0))), 'sandfall-level': '70', 'sandfall-order': S([0]), 'sandfall-offer': S([7, 3, 12]),
    'sandfall-layout': '3', 'sandfall-seen': S({ belt: true, slide: true }), 'sandfall-seen-blocks': '1' } },
  { name: 'layout 3, two worlds picked, playing the third', save: {
    'sandfall-stars': S({ ...stars(world(0)), ...stars(world(9)), ...stars([20 * 71, 20 * 71 + 1, 20 * 71 + 4]) }),
    'sandfall-level': String(20 * 71 + 4), 'sandfall-order': S([0, 9, 20]), 'sandfall-offer': S([]), 'sandfall-layout': '3' } },
  { name: 'layout 3, order without Bauhaus first', save: {
    'sandfall-stars': S(stars([0, 1, 4 * 71])), 'sandfall-order': S([4, 0]), 'sandfall-offer': S([4, 6]), 'sandfall-layout': '3' } },
  { name: 'layout 3, no order key (old save), pictures in three worlds', save: {
    'sandfall-stars': S(stars([0, 1, 2, 71 * 2 + 0, 71 * 5 + 3])), 'sandfall-level': String(71 * 8 + 2), 'sandfall-layout': '3' } },
  { name: 'layout 3, keys the native app must keep', save: {
    'sandfall-stars': S({ ...stars([0, 1]), lab3: 2, 'c-mine': 3 }), 'sandfall-layout': '3', 'sandfall-order': S([0]),
    'sandfall-gems': '42', 'sandfall-gemsGot': S({ L0: 1 }), 'sandfall-owned': S({ glass: ['clear', 'amber'], pics: [] }),
    'sandfall-glass': S('amber'), 'sandfall-mypics': S([]), 'sandfall-gates': S([3]), 'sandfall-keptOpen': '2',
    'sandfall-haptics': '0', 'sandfall-patterns': '1', 'sandfall-savedAt': '1764560000000' } },
  { name: 'layout 3, unlockAll testing switch', save: {
    'sandfall-stars': S(stars([0])), 'sandfall-unlockAll': 'true', 'sandfall-layout': '3', 'sandfall-order': S([0]) } },
  { name: 'layout 3, level out of range', save: {
    'sandfall-stars': S(stars([0])), 'sandfall-level': '99999', 'sandfall-layout': '3' } },
  { name: 'layout 3, broken stars value', save: {
    'sandfall-stars': '{not json', 'sandfall-level': '3', 'sandfall-layout': '3', 'sandfall-order': S([0]) } },
  { name: 'layout 2 (30-level worlds)', save: {
    'sandfall-stars': S({ ...stars(range(0, 30)), ...stars(range(30, 41)), ...stars([65]) }), 'sandfall-level': '40',
    'sandfall-layout': '2', 'sandfall-gates': S([7, 37]), 'sandfall-gemsGot': S({ L3: 1, L33: 1 }) } },
  { name: 'layout 1 (15-level worlds)', save: {
    'sandfall-stars': S({ ...stars(range(0, 15)), ...stars(range(15, 22)), ...stars([47]) }), 'sandfall-level': '21',
    'sandfall-gates': S([3, 18]) } },
  { name: 'layout 1, no level key', save: { 'sandfall-stars': S(stars([0, 1, 2, 16, 31])) } },
  { name: 'wrapper app iCloud copy, everything done', save: {
    'sandfall-stars': S(stars(range(0, 36 * 71))), 'sandfall-level': String(36 * 71 - 1),
    'sandfall-order': S(range(0, 36)), 'sandfall-offer': S([]), 'sandfall-layout': '3', 'sandfall-savedAt': '1764600000000' } },
];

const nextFor = save => {
  const lv = +(save['sandfall-level'] || 0);
  return [...new Set([0, 1, 2, 5, 14, 70, 71, 9 * 71 + 70, 20 * 71 + 4, lv].filter(n => n >= 0 && n < LEVELS))].sort((a, b) => a - b);
};

(async () => {
  const browser = await chromium.launch();
  const result = { version: 1, samples: [] };
  for (const s of samples) {
    const page = await browser.newPage();
    page.on('pageerror', e => { throw e; });
    await page.route('http://sandfall.test/**', r => r.fulfill({ contentType: 'text/html', body: html }));
    await page.addInitScript(save => { localStorage.clear(); for (const k in save) localStorage.setItem(k, save[k]); }, s.save);
    await page.goto('http://sandfall.test/');
    await page.waitForFunction(() => window.__P);
    const r = await page.evaluate(ns => {
      const P = window.__P;
      const open = Array.from({ length: P.LEVEL_COUNT }, (_, n) => P.levelOpen(n) ? '1' : '0').join('');
      const done = P.WORLDS.map((_, w) => w).filter(P.worldDone);
      const t = P.progressTotals();
      const next = {};
      ns.forEach(n => { next[n] = P.nextLevelAfter(n); });
      return { stored: window.__stored, level: window.__level, open, done, picksOwed: P.picksOwed(), totals: { pics: t.pics, fin: t.fin }, next };
    }, nextFor(s.save));
    result.samples.push({ name: s.name, input: s.save, ...r });
    if (!result.routes) result.routes = await page.evaluate(() => window.__P.ROUTES);
    await page.close();
  }
  await browser.close();
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, JSON.stringify(result, null, 1) + '\n');
  console.log('saves.json', result.samples.length, 'samples');
})().catch(e => { console.error(e); process.exit(1); });
