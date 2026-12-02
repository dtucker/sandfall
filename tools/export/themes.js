// Exports each world's theme from the web game: colour and type tokens, canvas colours, fonts (as TTF, which iOS
// can load), and the title poster as SVG and PDF at reference sizes.
//   node tools/export/themes.js [--check]        (from the repo root)
// Writes native/Sandfall/Resources/Themes/: themes.json, posters/world-NN-<size>.svg|pdf, and
// native/Sandfall/Resources/Fonts/*.ttf. Posters are drawn for the size they're shown at; these sizes are the
// web title's. N11 re-runs this with the native title's poster sizes (POSTER_SIZES below).
const { execFileSync } = require('child_process');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { chromium } = require('playwright');
const root = path.resolve(__dirname, '..', '..');
const check = process.argv.includes('--check');
const out = check ? fs.mkdtempSync('/tmp/sfthemes-') : path.join(root, 'native', 'Sandfall', 'Resources');
// name, viewport (points). The poster takes the title screen's free height at that size.
const POSTER_SIZES = [['se', 375, 667], ['phone', 393, 852], ['max', 440, 956], ['ipad', 1024, 1366]];
const VARS = ['bg', 'surface', 'fg', 'muted', 'rule', 'scrim', 'accent', 'on-accent', 'a2', 'a3', 'display', 'body', 'label',
  'h-weight', 'h-case', 'h-track', 'l-track', 'l-weight', 'radius', 'btn-radius', 'disc-r', 'side-r', 'ring', 'ring-w',
  'num-bg', 'num-fg', 'num-r', 'star', 'star-off', 'gem', 'road', 'road-w', 'done', 'wc', 'statusbar'];

(async () => {
  execFileSync('python3', [path.join(__dirname, 'hook.py')], { stdio: 'inherit' });
  const fontJson = JSON.parse(fs.readFileSync(path.join(root, 'lab', 'fontwork', 'fonts.json'), 'utf8'));
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 393, height: 852 } });
  await page.goto('file://' + path.join(__dirname, 'build', 'export_hook.html'));
  await page.waitForFunction(() => window.__X);
  const themes = await page.evaluate((VARS) => {
    const X = window.__X, out = [];
    for (let w = 0; w < X.WORLDS.length; w++) {
      X.applyTheme(w);
      const id = X.themeIdOf(w), T = X.THEMES[id], cs = getComputedStyle(document.documentElement), tokens = {};
      VARS.forEach(v => { tokens[v] = cs.getPropertyValue('--' + v).trim(); });
      const cv = {}; Object.entries(X.CV).forEach(([k, v]) => { if (typeof v !== 'function') cv[k] = v; });
      out.push({ world: w, name: X.WORLDS[w].name, theme: id, movement: T.movement || '', years: T.years || '', dark: !!T.dark,
        status: T.status, tokens, cv });
    }
    return out;
  }, VARS);
  // poster heights: the title screen's free space at each size (measured on world 1's title)
  const posters = [];
  for (const [name, W, H] of POSTER_SIZES) {
    const p = await browser.newPage({ viewport: { width: W, height: H } });
    await p.goto('file://' + path.join(__dirname, 'build', 'export_hook.html'));
    await p.waitForFunction(() => window.__X);
    const svgs = await p.evaluate(() => {
      const X = window.__X, tc = document.getElementById('title').querySelector('.tcol');
      const ph = Math.round(Math.max(200, innerHeight - (tc ? tc.offsetHeight : 300) + 12));
      const r = [];
      for (let w = 0; w < X.WORLDS.length; w++) { X.applyTheme(w); r.push({ w, ph, svg: X.THEMES[X.themeIdOf(w)].poster(innerWidth, ph, w) }); }
      return r;
    });
    for (const s of svgs) posters.push({ name, W, H: s.ph, w: s.w, svg: s.svg });
    await p.close();
  }
  const dir = path.join(out, 'Themes', 'posters');
  fs.mkdirSync(dir, { recursive: true });
  const pdfPage = await browser.newPage();
  for (const p of posters) {
    const base = `world-${String(p.w + 1).padStart(2, '0')}-${p.name}`;
    let svg = p.svg.replace(/^<svg/, `<svg xmlns="http://www.w3.org/2000/svg"`).replace(/xmlns="http:\/\/www.w3.org\/2000\/svg"(\s+xmlns="http:\/\/www.w3.org\/2000\/svg")+/, 'xmlns="http://www.w3.org/2000/svg"');
    fs.writeFileSync(path.join(dir, base + '.svg'), svg + '\n');
    if (!check) {
      await pdfPage.setContent(`<html><body style="margin:0">${p.svg}</body></html>`);
      await pdfPage.evaluate(([W, H]) => { const s = document.querySelector('svg'); s.setAttribute('width', W); s.setAttribute('height', H); s.style.cssText = 'display:block;position:static;width:' + W + 'px;height:' + H + 'px'; }, [p.W, p.H]);
      const pdf = await pdfPage.pdf({ width: p.W + 'px', height: p.H + 'px', printBackground: true, pageRanges: '1' });
      fs.writeFileSync(path.join(dir, base + '.pdf'), pdf);
    }
  }
  await browser.close();
  // fonts: every family a theme asks for, converted to TTF
  const fams = {};
  for (const q of Object.values(fontJson.themes)) for (const part of q.split('&')) {
    const m = /^family=([^:]+)/.exec(part); if (m) fams[m[1].replace(/\+/g, ' ')] = 1;
  }
  const slug = f => f.toLowerCase().replace(/ /g, '-');
  const woffs = fs.readdirSync(path.join(root, 'lab', 'fontwork', 'out')).filter(f => f.endsWith('.woff2'));
  const fontDir = path.join(out, 'Fonts'); fs.mkdirSync(fontDir, { recursive: true });
  const fonts = [];
  for (const fam of Object.keys(fams).sort()) for (const f of woffs.filter(f => f.startsWith(slug(fam) + '-latin-'))) {
    const ttf = path.join(fontDir, f.replace('.woff2', '.ttf'));
    if (!check) execFileSync('python3', ['-c', `
import sys
from fontTools.ttLib import TTFont
t = TTFont(sys.argv[1]); t.flavor = None; t.save(sys.argv[2])`, path.join(root, 'lab', 'fontwork', 'out', f), ttf]);
    const ps = execFileSync('python3', ['-c', `
import sys
from fontTools.ttLib import TTFont
print(TTFont(sys.argv[1])['name'].getDebugName(6))`, path.join(root, 'lab', 'fontwork', 'out', f)]).toString().trim();
    const m = /-latin-(\d+)-(normal|italic)\.woff2$/.exec(f);
    fonts.push({ family: fam, weight: +m[1], style: m[2], file: path.basename(ttf), postscript: ps });
  }
  const json = JSON.stringify({ version: 1, posterSizes: POSTER_SIZES.map(([name, W, H]) => ({ name, W, H, posterH: posters.find(p => p.name === name).H })), fonts, worlds: themes }, null, 1) + '\n';
  fs.mkdirSync(path.join(out, 'Themes'), { recursive: true });
  fs.writeFileSync(path.join(out, 'Themes', 'themes.json'), json);
  if (check) {
    const live = path.join(root, 'native', 'Sandfall', 'Resources', 'Themes');
    let diff = 0;
    const same = (a, b) => fs.readFileSync(a).equals(fs.readFileSync(b));
    if (!same(path.join(out, 'Themes', 'themes.json'), path.join(live, 'themes.json'))) { diff++; console.log('differs: themes.json'); }
    for (const f of fs.readdirSync(dir)) if (!same(path.join(dir, f), path.join(live, 'posters', f))) { diff++; console.log('differs:', f); }
    console.log(diff ? `CHECK FAILED: ${diff} files differ` : 'check ok: byte-identical (PDFs and TTFs are derived from these)');
    process.exit(diff ? 1 : 0);
  }
  console.log('themes', themes.length, 'posters', posters.length, 'fonts', fonts.length);
})().catch(e => { console.error(e); process.exit(1); });
