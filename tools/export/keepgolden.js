// Writes the current golden fixtures back into tools/export/build/golden/golden.0old.jsonl, so a partial re-record
// (GOLDEN_ONLY) can be merged without losing the other levels. Run after fetchgolden.sh, before golden.js --merge.
// The file sorts before golden.ci*.jsonl, so newly recorded levels win.
const fs = require('fs');
const path = require('path');
const fixDir = path.join(__dirname, '..', '..', 'native', 'SandfallKit', 'Tests', 'SandfallKitTests', 'Golden');
const out = path.join(__dirname, 'build', 'golden', 'golden.0old.jsonl');
fs.mkdirSync(path.dirname(out), { recursive: true });
const drop = new Set((process.argv[2] || '').split(',').filter(Boolean).map(Number));
let k = 0;
const lines = [];
for (const f of fs.readdirSync(fixDir).filter(f => /^world-\d+\.json$/.test(f)).sort())
  for (const r of JSON.parse(fs.readFileSync(path.join(fixDir, f), 'utf8')).levels) if (!drop.has(r.n)) { lines.push(JSON.stringify(r)); k++; }
fs.writeFileSync(out, lines.join('\n') + '\n');
console.log('kept', k);
