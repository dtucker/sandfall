// Exports every level's starting state, and every picture, from the web game as the native app's data.
//   node tools/export/levels.js        (from the repo root; runs hook.py first)
// Writes:
//   native/Sandfall/Resources/Levels/world-NN.json     one file per world: the levels' modes, jars, pots, tray, par
//   native/Sandfall/Resources/Levels/engine.json        the engine's constants: grid size, speeds, jar types, floors
//   native/Sandfall/Resources/Pictures/world-NN.sfpx   one file per world: the pictures (binary, see docs/DATA.md)
//   lab/vol.json                                        jar volumes as Chromium measures them (the Node harness uses it)
// Runs in real Chromium (Playwright) because jar volumes come from canvas measurements. Re-running gives
// byte-identical files (checked by `--check`, which exports to a temp dir and compares).
const { execFileSync } = require('child_process');
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const root = path.resolve(__dirname, '..', '..');
const check = process.argv.includes('--check');
const outRoot = check ? fs.mkdtempSync('/tmp/sfexport-') : path.join(root, 'native', 'Sandfall', 'Resources');

// ---- runs inside the page ----
function exportWorld(w) {
  const X = window.__X;
  const hex = s => s.replace('#', '').toLowerCase();
  // run-length rows: [run, index, run, index, ...] over the whole picture, row-major
  const rle = (rows, idx) => {
    const out = []; let cur = -1, run = 0;
    for (const r of rows) for (const ch of r) {
      const v = idx[ch];
      if (v === undefined) throw new Error('unknown colour ' + ch);
      if (v === cur && run < 65535) run++; else { if (run) out.push(run, cur); cur = v; run = 1; }
    }
    if (run) out.push(run, cur);
    return out;
  };
  const pic = a => ({ size: a.rows.length, palette: a.keys.map(k => hex(a.pal[k])), rle: rle(a.rows, a.idx) });
  // the state hash the native engine must reproduce from the picture + floor (FNV-1a over every cell)
  const gridHash = S => {
    let h = 2166136261;
    for (let i = 0; i < X.GW * X.GH; i++) {
      const g = S.g[i];
      const v = S.wall[i] ? 0xFE : !g ? 0xFF : g.kd === 0 ? (g.hid ? 0x80 : 0) + g.c + (g.pk ? 0x40 : 0) : 0xF0 + g.kd;
      h ^= v; h = Math.imul(h, 16777619);
    }
    return (h >>> 0).toString(16).padStart(8, '0');
  };
  const jar = j => {
    const o = { c: j.c, cap: j.cap, type: j.type };
    if (j.got) throw new Error('jar starts with sand');
    return o;
  };
  const levels = [], pictures = [];
  for (let i = 0; i < X.SIZES[w]; i++) {
    const n = X.START[w] + i, mode = X.levelMode(n);
    X.startLevel(n); X.hideOverlay();
    const a = X.art, S = X.cols;
    // nothing but plain sand at the start: rocks, gems, mystery and packed sand are all retired (levelFeatures)
    for (const g of S.g) if (g && (g.kd !== 0 || g.hid || g.pk)) throw new Error(n + ': special grain at start');
    const lv = { n, index: i, name: X.levelName(n), mode, difficulty: X.difficultyFor(n), startHash: gridHash(S), grains: X.totalGrains };
    pictures.push({ n, kind: 0, ...pic(a) });
    if (mode === 'belt') {
      lv.belt = { slots: X.N, lines: X.queues.map(q => q.map(jar)) };
      lv.par = [X.par3, X.par2];
    } else if (mode === 'slide' || mode === 'blocks') {
      lv.tray = { rows: X.GR, cols: X.GC, pieces: X.pieces.map(p => {
        const o = { r: p.r, c: p.c, cells: p.cells.map(c => c.slice()) };
        if (p.jar) o.jar = jar(p.jar); else o.block = true;
        return o;
      }) };
      lv.par = [X.par3, X.par2];
    } else {
      // pour and tilt are played in their own scene, not on the level's picture (the picture still shows in the gallery)
      const d = X.mapLabDef(n), lp = X.labPictureFor(d);
      lv.bonus = d.type === 'pour' ? { scene: d.scene, colors: d.colors.map(hex) } : { par: d.par };
      pictures.push({ n, kind: 1, ...pic(lp) });
    }
    levels.push(lv);
  }
  const W = X.WORLDS[w];
  return { world: { index: w, name: W.name, color: hex(W.color) }, levels, pictures };
}

function packPictures(list) {
  // SFPX v1: "SFPX" u16 version u16 count, then per picture: u32 n, u8 kind, u16 size, u8 colours,
  // colours x RGB, u32 run count, runs x (u16 length, u8 index). Little-endian.
  const parts = [];
  const head = Buffer.alloc(8); head.write('SFPX', 0, 'ascii'); head.writeUInt16LE(1, 4); head.writeUInt16LE(list.length, 6);
  parts.push(head);
  for (const p of list) {
    const runs = p.rle.length / 2;
    const b = Buffer.alloc(4 + 1 + 2 + 1 + 3 * p.palette.length + 4 + 3 * runs);
    let o = 0;
    b.writeUInt32LE(p.n, o); o += 4; b.writeUInt8(p.kind, o); o += 1; b.writeUInt16LE(p.size, o); o += 2;
    b.writeUInt8(p.palette.length, o); o += 1;
    for (const h of p.palette) { b.write(h, o, 'hex'); o += 3; }
    b.writeUInt32LE(runs, o); o += 4;
    for (let k = 0; k < p.rle.length; k += 2) { b.writeUInt16LE(p.rle[k], o); o += 2; b.writeUInt8(p.rle[k + 1], o); o += 1; }
    parts.push(b);
  }
  return Buffer.concat(parts);
}

(async () => {
  execFileSync('python3', [path.join(__dirname, 'hook.py')], { stdio: 'inherit' });
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 393, height: 852 } });
  await page.goto('file://' + path.join(__dirname, 'build', 'export_hook.html'));
  await page.waitForFunction(() => window.__X);
  const consts = await page.evaluate(() => { const X = window.__X; return { vol: X.VOL, worlds: X.WORLDS.length, perWorld: Math.max(...X.SIZES), count: X.LEVEL_COUNT }; });
  // the engine's fixed numbers, so the native port reads them instead of copying them by hand
  const engine = await page.evaluate(() => {
    const X = window.__X;
    const types = {}; for (const t of Object.keys(X.TYPES)) types[t] = { ...X.TYPES[t], vol: X.VOL[t] };
    const tray = X.floorFor('slide');
    // tray jar openings in grain columns: [offset from the jar's centre, half width] per opening (jarSpans)
    X.startLevel(1); X.hideOverlay();
    if (X.mode !== 'slide') throw new Error('level 2 should be a slide level');
    const trayOpenings = {};
    for (const t of ['jar', 'vial', 'flask']) { const w = X.jarBox({ type: t }).w; trayOpenings[t] = X.openings(t, w).map(o => [o.dx / X.L.gs, o.half / X.L.gs]); }
    return { version: 1, GW: X.GW, GH: X.GH, GC: X.GC, G: X.G, AW: X.AW, STEP: X.STEP, SC: X.SC, RATE: X.RATE, GRAV: X.GRAV,
      JC: X.JC, SPEED: X.SPEED, ENTRY: X.ENTRY, LOOP: X.LOOP, GAP: X.GAP, REACH_UP: X.REACH_UP, SLIP: X.SLIP,
      SAND_STEPS: X.SAND_STEPS, TOUCH: X.TOUCH, trayJarW: X.L.jw / X.L.gs, trayOpenings, tiltDrag: Math.pow(0.12, X.STEP), EPS: X.EPS, perWorld: Math.max(...X.SIZES), sizes: X.SIZES, ease: X.WORLD_EASE, posters: X.WORLDS.map((_, w) => X.isPoster(w)), difficulty: Array.from({ length: X.LEVEL_COUNT }, (_, g) => X.difficultyFor(g)), levelCount: X.LEVEL_COUNT, types,
      floor: { belt: X.floorFor('belt'), tray }, flow: { belt: Array.from(X.flowFor(X.floorFor('belt'))), tray: Array.from(X.flowFor(tray)) },
      worlds: X.WORLDS.map(W => W.name) };
  });
  fs.mkdirSync(path.join(outRoot, 'Levels'), { recursive: true });
  fs.mkdirSync(path.join(outRoot, 'Pictures'), { recursive: true });
  fs.writeFileSync(path.join(outRoot, 'Levels', 'engine.json'), JSON.stringify(engine) + '\n');
  let total = 0;
  for (let w = 0; w < consts.worlds; w++) {
    const r = await page.evaluate(exportWorld, w);
    const nn = String(w + 1).padStart(2, '0');
    fs.writeFileSync(path.join(outRoot, 'Levels', `world-${nn}.json`), JSON.stringify({ version: 1, ...r.world, levels: r.levels }) + '\n');
    fs.writeFileSync(path.join(outRoot, 'Pictures', `world-${nn}.sfpx`), packPictures(r.pictures));
    total += r.levels.length;
    process.stdout.write(`world ${nn} ${r.levels.length} levels, ${r.pictures.length} pictures\n`);
  }
  await browser.close();
  if (total !== consts.count) throw new Error('level count ' + total + ' != ' + consts.count);
  const vol = JSON.stringify(consts.vol) + '\n';
  if (check) {
    const live = path.join(root, 'native', 'Sandfall', 'Resources');
    let diff = 0;
    for (const sub of ['Levels', 'Pictures']) for (const f of fs.readdirSync(path.join(outRoot, sub))) {
      if (!fs.readFileSync(path.join(outRoot, sub, f)).equals(fs.readFileSync(path.join(live, sub, f)))) { diff++; console.log('differs:', sub + '/' + f); }
    }
    if (fs.readFileSync(path.join(root, 'lab', 'vol.json'), 'utf8') !== vol) { diff++; console.log('differs: lab/vol.json'); }
    console.log(diff ? `CHECK FAILED: ${diff} files differ` : 'check ok: byte-identical');
    process.exit(diff ? 1 : 0);
  }
  fs.writeFileSync(path.join(root, 'lab', 'vol.json'), vol);
  console.log('levels', total);
})().catch(e => { console.error(e); process.exit(1); });
