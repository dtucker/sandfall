// Dumps level pictures (palette + rows) as JSON for report.py.   node quality/dumppics.js <n...> | all
const { pictureOf } = require('./looks'), fs = require('fs'), path = require('path');
const a = process.argv.slice(2), lvs = a[0] === 'all' ? [...Array(2556).keys()] : a.map(Number);
const out = {}; for (const n of lvs) { const p = pictureOf(n); out[n] = { W: p.W, H: p.H, cols: p.cols, g: Buffer.from(Int8Array.from(p.g).buffer).toString('base64') }; }
fs.writeFileSync(path.join(__dirname, 'out', 'pics.json'), JSON.stringify(out));
