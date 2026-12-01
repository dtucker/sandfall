require(process.argv[2]);
T.startLevel(2); T.hideOverlay();
const bottomC = new Set(); for (let x = 0; x < 192; x++) { const b = T.bottom(x); if (b && b.kd === 0) bottomC.add(b.c); }
const pot = T.pieces.find(p => bottomC.has(p.jar.c));
T.setPieces([pot]); pot.r = 0; pot.c = 0; pot.pr = 0; pot.pc = 0; pot.jar.got = pot.jar.cap - 200;
// sweep it along the top edge, one column at a time, like a player would
let t = 0;
for (let pass = 0; pass < 8 && T.pieces.includes(pot); pass++) for (let c = 0; c <= 6 - Math.max(...pot.cells.map(x => x[1])) - 1 && T.pieces.includes(pot); c++) { pot.c = c; for (let k = 0; k < 90; k++, t++) T.tick(1 / 60); }
console.log('got', pot.jar.got, '/', pot.jar.cap, 'removed:', !T.pieces.includes(pot), 'after', (t / 60).toFixed(1) + 's');
