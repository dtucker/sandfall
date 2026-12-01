"""Q2: build the rating page for Dan: the full game plus a rating bar for the 30 picked levels.

    python3 quality/pick.py && python3 quality/mkrate.py   -> quality/out/rate/index.html (publish as an artifact)

The page plays each picked level in turn. A bar above the game shows "3 of 30", previous/next, and a Rate button;
the rating sheet also opens by itself when a level is won. Ratings go to the artifact's database (collection
`ratings`, one doc per level `L<n>`: fun, looks, note) and to localStorage as a fallback. The last screen asks
the slide end-sweep question (doc `answers/endsweep`). Read them back with the db tools (or `quality/fit.py`).
"""
import json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
LAB = os.path.dirname(HERE)
s = open(os.path.join(LAB, 'phone_header.html')).read() + '<title>Rate Sandfall levels</title>\n__RATE_UI__' + open(os.path.join(LAB, 'sandfall.html')).read()
levels = json.load(open(os.path.join(HERE, 'rate-levels.json')))
# the page only needs what Dan sees; scores stay out so they can't sway him
queue = [{'n': l['n'], 'mode': l['mode'], 'name': l['name']} for l in levels]

# room for the bar: every top safe-area inset grows by the bar's height
s = s.replace('env(safe-area-inset-top,0px)', 'calc(env(safe-area-inset-top,0px) + var(--rt,0px))')

CSS = r"""
<style>
:root{--rt:52px}
#rt{position:fixed;left:0;right:0;top:env(safe-area-inset-top,0px);height:52px;z-index:1001;display:flex;align-items:center;gap:6px;
  padding:0 max(10px,env(safe-area-inset-right,0px)) 0 max(10px,env(safe-area-inset-left,0px));background:#1d1b22;color:#f4f1ea;
  font:600 15px/1.2 system-ui,-apple-system,sans-serif}
#rt button{font:inherit;color:inherit;background:none;border:0;min-width:44px;height:44px;border-radius:10px;cursor:pointer}
#rt button:focus-visible,#rs button:focus-visible{outline:2px solid #f2b84b;outline-offset:2px}
#rtPos{flex:1;text-align:left;padding:0 6px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
#rtPos small{display:block;font-weight:400;font-size:13px;opacity:.7}
#rtRate{background:#f2b84b!important;color:#1d1b22!important;padding:0 16px}
#rtRate.done{background:#3d3a45!important;color:#f4f1ea!important}
#rsBack{position:fixed;inset:0;z-index:1002;background:rgba(10,8,14,.45)}
#rs{position:fixed;left:0;right:0;bottom:0;z-index:1003;max-height:92vh;overflow:auto;background:#fbf8f2;color:#1d1b22;
  border-radius:20px 20px 0 0;padding:20px max(20px,env(safe-area-inset-right,0px)) max(20px,env(safe-area-inset-bottom,0px)) max(20px,env(safe-area-inset-left,0px));
  font:16px/1.45 system-ui,-apple-system,sans-serif;box-shadow:0 -8px 30px rgba(0,0,0,.25)}
#rs[hidden],#rsBack[hidden]{display:none}
#rt button,#rs button{text-transform:none!important;letter-spacing:normal!important;font-family:system-ui,-apple-system,sans-serif!important;box-shadow:none!important;transform:none!important;transition:none!important}
#rs .scale button.on,#rs .opts button.on{background:#1d1b22!important;color:#fbf8f2!important;border-color:#1d1b22!important}
#rs .row button.pri{background:#1d1b22!important;color:#fbf8f2!important}
#rs .in{max-width:520px;margin:0 auto}
#rs .head{display:flex;gap:14px;align-items:center}#rs .head p{margin:0}#rs .pic{width:84px;height:84px;image-rendering:pixelated;border-radius:8px;flex:none}
#rs h2{font-size:22px;line-height:1.15;margin:0 0 4px}
#rs p{margin:0 0 14px;color:#4a4652}
#rs .q{font-weight:700;margin:14px 0 2px}
#rs .hint{font-size:14px;color:#6b6672;margin:0 0 8px}
#rs .scale{display:grid;grid-template-columns:repeat(5,1fr);gap:8px}
#rs .scale button{height:52px;border-radius:12px;border:1.5px solid #d8d1c4;background:#fff;font:700 19px system-ui,sans-serif;color:#1d1b22;cursor:pointer}
#rs .scale button.on{background:#1d1b22;color:#fbf8f2;border-color:#1d1b22}
#rs .ends{display:flex;justify-content:space-between;font-size:13px;color:#6b6672;margin-top:4px}
#rs textarea{width:100%;min-height:64px;font:16px/1.4 system-ui,sans-serif;border:1.5px solid #d8d1c4;border-radius:12px;padding:10px;background:#fff;color:#1d1b22;box-sizing:border-box}
#rs .row{display:flex;gap:10px;margin-top:16px;flex-wrap:wrap}
#rs .row button{flex:1 1 140px;height:50px;border-radius:12px;border:0;font:700 16px system-ui,sans-serif;cursor:pointer;background:#ebe5da;color:#1d1b22}
#rs .row button.pri{background:#1d1b22;color:#fbf8f2}
#rs .opts{display:grid;gap:8px}
#rs .opts button{text-align:left;min-height:50px;padding:10px 14px;border-radius:12px;border:1.5px solid #d8d1c4;background:#fff;font:600 16px system-ui,sans-serif;color:#1d1b22;cursor:pointer}
#rs .opts button.on{background:#1d1b22;color:#fbf8f2;border-color:#1d1b22}
#rs .save{font-size:13px;color:#6b6672;margin-top:12px}
#rs .grid{display:grid;grid-template-columns:repeat(6,1fr);gap:6px;margin:8px 0 4px}
#rs .grid button{height:40px;border-radius:9px;border:1.5px solid #d8d1c4;background:#fff;font:600 14px system-ui,sans-serif;color:#1d1b22;cursor:pointer}
#rs .grid button.ok{background:#e3efdd;border-color:#9cc08b}
</style>
"""

HTML = """
<div id="rt" role="toolbar" aria-label="Rating">
  <button id="rtPrev" aria-label="Previous level">&#8249;</button>
  <div id="rtPos"></div>
  <button id="rtNext" aria-label="Next level">&#8250;</button>
  <button id="rtRate">Rate</button>
</div>
<div id="rsBack" hidden></div>
<div id="rs" hidden role="dialog" aria-modal="true"><div class="in" id="rsIn"></div></div>
"""

JS = r"""
// ---- Q2 rating layer (quality/mkrate.py) ----
{
  const RQ = __QUEUE__;
  const R = {}; let pos = 0, sweep = null, db = null, chain = Promise.resolve(), saveNote = 'Saving on this device only.';
  try { Object.assign(R, JSON.parse(localStorage.getItem('sfrate-r') || '{}')); pos = +localStorage.getItem('sfrate-pos') || 0; sweep = localStorage.getItem('sfrate-sweep'); } catch (e) {}
  const keep = () => { try { localStorage.setItem('sfrate-r', JSON.stringify(R)); localStorage.setItem('sfrate-pos', String(pos)); if (sweep) localStorage.setItem('sfrate-sweep', sweep); } catch (e) {} };
  // every intro tip is old news to Dan
  INTROS.forEach(it => { seen[it.key] = true; });
  const el = id => document.getElementById(id);
  const esc = v => String(v).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
  const done = () => RQ.filter(q => R[q.n] && R[q.n].fun && R[q.n].looks).length;
  function bar() {
    const q = RQ[pos], r = R[q.n];
    el('rtPos').innerHTML = `${pos + 1} of ${RQ.length}<small>${done()} rated</small>`;
    el('rtRate').textContent = r && r.fun && r.looks ? `Fun ${r.fun} · Looks ${r.looks}` : 'Rate';
    el('rtRate').classList.toggle('done', !!(r && r.fun && r.looks));
    el('rtPrev').disabled = pos === 0;
  }
  function go(i) {
    pos = Math.max(0, Math.min(RQ.length - 1, i)); keep(); closeRate();
    const q = RQ[pos];
    el('title').hidden = true; closeMap();
    if (labOpen) closeLab();
    el('labResult').hidden = true;
    hideOverlay();
    if (q.mode === 'pour' || q.mode === 'tilt') openLab(-1, mapLabDef(q.n)); else startLevel(q.n);
    hideOverlay(); hideCoach();
    dispatchEvent(new Event('resize'));
    bar();
  }
  const sheet = h => { el('rsIn').innerHTML = h; el('rs').hidden = false; el('rsBack').hidden = false; el('rs').scrollTop = 0; };
  function closeRate() { el('rs').hidden = true; el('rsBack').hidden = true; }
  async function save(n) {
    keep(); bar();
    if (!db) return;
    // one write at a time per level; a quick run of taps ends with the latest values
    const body = () => JSON.parse(JSON.stringify(Object.assign({ n, at: Date.now(), order: RQ.findIndex(q => q.n === n) }, R[n])));
    chain = chain.then(() => db.doc('ratings/L' + n).set(body())).catch(() => { saveNote = 'Couldn’t reach the save just now; kept on this device.'; });
    await chain;
  }
  const scale = (key, v) => [1, 2, 3, 4, 5].map(k => `<button data-k="${key}" data-v="${k}" class="${v === k ? 'on' : ''}" aria-pressed="${v === k}">${k}</button>`).join('');
  function rate(fromWin) {
    const q = RQ[pos], r = R[q.n] || {};
    const what = q.mode === 'pour' || q.mode === 'tilt' ? 'bonus level' : 'level';
    let pic = ''; try { if (fromWin && startPic && !labOpen) pic = `<img class="pic" alt="The picture at the start" src="${startPic.toDataURL()}">`; } catch (e) {}
    sheet(`<div class="head">${pic}<div><h2>${fromWin ? 'Finished!' : 'Rate this ' + what}</h2>
      <p>${esc(q.name)} · ${pos + 1} of ${RQ.length}</p></div></div>
      <div class="q">Fun</div><div class="hint">How good was it to play? Quit early if it drags: that's an answer too.</div>
      <div class="scale">${scale('fun', r.fun)}</div><div class="ends"><span>a chore</span><span>loved it</span></div>
      <div class="q">Looks</div><div class="hint">How nice was the picture at the start, before any sand moved?</div>
      <div class="scale">${scale('looks', r.looks)}</div><div class="ends"><span>ugly</span><span>lovely</span></div>
      <div class="q">Note <span style="font-weight:400;color:#6b6672">(optional)</span></div>
      <textarea id="rsNote" placeholder="Anything that stood out">${esc(r.note || '')}</textarea>
      <div class="row"><button id="rsPlay">${fromWin ? 'Play again' : 'Keep playing'}</button><button class="pri" id="rsNext">${pos === RQ.length - 1 ? 'Save & finish' : 'Save & next'}</button></div>
      <div class="save">${esc(saveNote)}</div>`);
    el('rsIn').querySelectorAll('.scale button').forEach(b => b.onclick = () => {
      const cur = R[q.n] || (R[q.n] = {}); cur[b.dataset.k] = +b.dataset.v;
      b.parentNode.querySelectorAll('button').forEach(x => { x.classList.toggle('on', x === b); x.setAttribute('aria-pressed', x === b); });
      save(q.n);
    });
    el('rsNote').onchange = () => { (R[q.n] || (R[q.n] = {})).note = el('rsNote').value.slice(0, 500); save(q.n); };
    el('rsPlay').onclick = () => { if (fromWin) go(pos); else closeRate(); };
    el('rsNext').onclick = () => {
      (R[q.n] || (R[q.n] = {})).note = el('rsNote').value.slice(0, 500); save(q.n);
      const nx = RQ.findIndex((x, i) => i > pos && !(R[x.n] && R[x.n].fun && R[x.n].looks));
      const any = RQ.findIndex(x => !(R[x.n] && R[x.n].fun && R[x.n].looks));
      if (nx >= 0) go(nx); else if (pos < RQ.length - 1 && any < 0) go(pos + 1); else if (any >= 0 && any !== pos) go(any); else finish();
    };
  }
  function finish() {
    const SW = [['yes', 'Yes, sweep the last bit in by itself'], ['no', 'No, keep it as it is'], ['unsure', 'Not sure yet']];
    sheet(`<h2>${done() === RQ.length ? 'All 30 rated. Thank you!' : done() + ' of 30 rated'}</h2>
      <p>${done() === RQ.length ? 'That’s everything I need to tune the scores.' : 'Tap a number to go back to one you skipped.'}</p>
      <div class="grid">${RQ.map((x, i) => `<button data-i="${i}" class="${R[x.n] && R[x.n].fun && R[x.n].looks ? 'ok' : ''}">${i + 1}</button>`).join('')}</div>
      <div class="q">One more question: slide levels</div>
      <div class="hint">On many slide levels the last few grains sit between the pot spots, and only drain if you slide a pot back and forth along the top. Should the game sweep that last bit in by itself?</div>
      <div class="opts">${SW.map(([k, t]) => `<button data-s="${k}" class="${sweep === k ? 'on' : ''}">${t}</button>`).join('')}</div>
      <div class="row"><button class="pri" id="rsClose">Close</button></div>
      <div class="save">${esc(saveNote)}</div>`);
    el('rsIn').querySelectorAll('.grid button').forEach(b => b.onclick = () => go(+b.dataset.i));
    el('rsIn').querySelectorAll('.opts button').forEach(b => b.onclick = async () => {
      sweep = b.dataset.s; keep();
      el('rsIn').querySelectorAll('.opts button').forEach(x => x.classList.toggle('on', x === b));
      if (db) try { await db.doc('answers/endsweep').set({ answer: sweep, at: Date.now() }); } catch (e) {}
    });
    el('rsClose').onclick = closeRate;
  }
  function intro() {
    sheet(`<h2>Rate 30 levels</h2>
      <p>Play each one (or as much as you like) and give it two scores from 1 to 5: how fun it was, and how nice the picture looked at the start. Your ratings tune the scores that decide which levels get fixed.</p>
      <p>The scores are hidden so they can't sway you. The rating sheet pops up when you finish a level; the Rate button opens it any time. About 20 minutes.</p>
      <div class="row"><button class="pri" id="rsGo">Start with level 1</button></div>`);
    el('rsGo').onclick = () => { try { localStorage.setItem('sfrate-intro', '1'); } catch (e) {} closeRate(); };
  }
  // the rating sheet follows every finished level
  const _showWin = showWin; showWin = function () { _showWin.apply(this, arguments); setTimeout(() => { if (!custom && RQ[pos].n === level) rate(true); }, 1400); };
  const _labWin = labWin; labWin = function () { _labWin.apply(this, arguments); setTimeout(() => rate(true), 1400); };
  window.__rateTest = { win: () => showWin(), go };  // for the Playwright check
  el('rtPrev').onclick = () => go(pos - 1);
  el('rtNext').onclick = () => go(pos + 1);
  el('rtRate').onclick = () => rate(false);
  el('rtPos').onclick = () => finish();
  el('rsBack').onclick = closeRate;
  go(pos);
  let seenIntro = false; try { seenIntro = !!localStorage.getItem('sfrate-intro'); } catch (e) {}
  if (!seenIntro && !done()) intro();
  // ratings also go to the page's shared save, so Claude can read them
  (async () => {
    try {
      db = window.claude && window.claude.use ? await window.claude.use('db') : null;
      if (!db) return;
      saveNote = 'Saved. Claude can read your ratings.';
      const snap = await db.collection('ratings').get();
      const docs = snap && (snap.docs || snap);
      if (docs && docs.forEach) docs.forEach(d => { const v = d.data ? d.data() : d; if (v && v.n !== undefined) R[v.n] = Object.assign(R[v.n] || {}, { fun: v.fun, looks: v.looks, note: v.note }); });
      keep(); bar();
    } catch (e) { saveNote = 'Saving on this device only.'; }
  })();
}
"""

JS = JS.replace('__QUEUE__', json.dumps(queue).replace('<', '\\u003c'))
end = "openTitle();\nrequestAnimationFrame(frame);"
assert s.count(end) == 1
s = s.replace(end, end.replace('requestAnimationFrame', JS + '\nrequestAnimationFrame'))
s = s.replace('__RATE_UI__', CSS + HTML, 1)
os.makedirs(os.path.join(HERE, 'out', 'rate'), exist_ok=True)
open(os.path.join(HERE, 'out', 'rate', 'index.html'), 'w').write(s)
print('rate page', len(s), 'bytes,', len(queue), 'levels')
