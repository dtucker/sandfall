require(process.argv[2]);
T.startLevel(2); T.hideOverlay();
console.log('mode', T.mode, 'pieces', T.pieces.length, T.pieces.map(p => p.kind + ':' + p.cells.length + ':c' + p.jar.c + ':' + p.jar.cap).join(' '));
// which colors sit along the bottom under each column
const bottomC = new Set(); for (let x = 0; x < 192; x++) { const b = T.bottom(x); if (b && b.kd === 0) bottomC.add(b.c); }
const pot = T.pieces.find(p => bottomC.has(p.jar.c));
console.log('testing pot color', pot.jar.c, 'cells', JSON.stringify(pot.cells), 'cap', pot.jar.cap);
T.setPieces([pot]); pot.r = 0; pot.c = 0; pot.pr = 0; pot.pc = 0;
let t = 0, lastGot = 0;
for (; t < 60 * 60 && T.pieces.includes(pot); t++) { T.tick(1 / 60); if (t % 300 === 0) { console.log('t', (t / 60).toFixed(0) + 's', 'got', pot.jar.got, '/', pot.jar.cap); } }
console.log('pot done & removed:', !T.pieces.includes(pot), 'after', (t / 60).toFixed(1) + 's');
