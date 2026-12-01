require('./stub.js'); require('./t36b.js');
const out = [];
for (let n = 0; n < T.LEVEL_COUNT; n++) {
  T.startLevel(n); T.hideOverlay();
  const js = T.allJars(); const cs = new Set(js.map(j => j.c).filter(c => c >= 0));
  out.push([n, T.levelMode(n), cs.size, js.length]);
}
const few = out.filter(r => r[2] < 3);
console.log('levels', out.length, 'under3', few.length);
const hist = {}; out.forEach(r => hist[r[2]] = (hist[r[2]] || 0) + 1); console.log(hist);
require('fs').writeFileSync('few.json', JSON.stringify(few));
console.log(few.slice(0, 40).map(r => r.join(':')).join(' '));
