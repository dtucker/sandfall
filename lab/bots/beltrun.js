require(process.argv[2]);
T.startLevel(0); T.hideOverlay(); let ticks=0, rr=0;
for(;ticks<40000 && !T.finishing;ticks++){
  if(ticks%20===0){ const ex=T.exposed(); let placed=false; for(let q=0;q<T.queues.length;q++){ const j=T.queues[q][0]; if(j&&ex.has(j.c)) { T.place(q); placed=true; } } if(!placed && T.belt.length+T.pending.length===0){ rr=(rr+1)%T.queues.length; if(T.queues[rr].length) T.place(rr);} }
  T.tick(1/60);
}
console.log(process.argv[2], 'finished', T.finishing, 'secs', (ticks/60).toFixed(0));
