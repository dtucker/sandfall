// Raw DEFLATE decoder (RFC 1951), synchronous. Used to unpack each world's pictures on first use.
function inflateRaw(src) {
  let pos = 0, bit = 0, out = new Uint8Array(src.length * 4), n = 0;
  const need = k => { if (n + k > out.length) { const o = new Uint8Array(Math.max(out.length * 2, n + k)); o.set(out); out = o; } };
  const bits = k => { let v = 0; for (let i = 0; i < k; i++) { v |= ((src[pos] >> bit) & 1) << i; if (++bit === 8) { bit = 0; pos++; } } return v; };
  const build = lens => {
    const count = new Uint16Array(16), offs = new Uint16Array(16), sym = new Uint16Array(lens.length);
    lens.forEach(l => count[l]++); count[0] = 0;
    for (let i = 1; i < 16; i++) offs[i] = offs[i - 1] + count[i - 1];
    lens.forEach((l, s) => { if (l) sym[offs[l]++] = s; });
    return { count, sym };
  };
  const decode = h => {
    let code = 0, first = 0, index = 0;
    for (let len = 1; len < 16; len++) {
      code |= bits(1); const c = h.count[len];
      if (code - c < first) return h.sym[index + (code - first)];
      index += c; first += c; first <<= 1; code <<= 1;
    }
    throw new Error('bad code');
  };
  const LB = [3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258];
  const LE = [0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0];
  const DB = [1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577];
  const DE = [0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13];
  let fixedL = null, fixedD = null, last = 0;
  do {
    last = bits(1); const type = bits(2);
    if (type === 0) {
      if (bit) { bit = 0; pos++; }
      const len = src[pos] | (src[pos + 1] << 8); pos += 4; need(len);
      out.set(src.subarray(pos, pos + len), n); n += len; pos += len; continue;
    }
    let lh, dh;
    if (type === 1) {
      if (!fixedL) { const l = []; for (let i = 0; i < 288; i++) l.push(i < 144 ? 8 : i < 256 ? 9 : i < 280 ? 7 : 8); fixedL = build(l); fixedD = build(new Array(30).fill(5)); }
      lh = fixedL; dh = fixedD;
    } else {
      const hl = bits(5) + 257, hd = bits(5) + 1, hc = bits(4) + 4;
      const ord = [16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15], cl = new Array(19).fill(0);
      for (let i = 0; i < hc; i++) cl[ord[i]] = bits(3);
      const ch = build(cl), lens = [];
      while (lens.length < hl + hd) {
        const s = decode(ch);
        if (s < 16) lens.push(s);
        else if (s === 16) { const p = lens[lens.length - 1], r = 3 + bits(2); for (let i = 0; i < r; i++) lens.push(p); }
        else if (s === 17) { const r = 3 + bits(3); for (let i = 0; i < r; i++) lens.push(0); }
        else { const r = 11 + bits(7); for (let i = 0; i < r; i++) lens.push(0); }
      }
      lh = build(lens.slice(0, hl)); dh = build(lens.slice(hl));
    }
    for (;;) {
      const s = decode(lh);
      if (s < 256) { need(1); out[n++] = s; }
      else if (s === 256) break;
      else {
        const li = s - 257, len = LB[li] + bits(LE[li]), di = decode(dh), dist = DB[di] + bits(DE[di]);
        need(len); for (let i = 0; i < len; i++) { out[n] = out[n - dist]; n++; }
      }
    }
  } while (!last);
  return out.subarray(0, n);
}
if (typeof module !== 'undefined') module.exports = inflateRaw;
