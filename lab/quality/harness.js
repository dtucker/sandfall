// Loads the game headless with a seedable Math.random, so every bot run can be repeated exactly.
const path = require('path');
require(path.join(__dirname, '..', 'stub.js'));
let rs = 1;
const rand = () => { rs |= 0; rs = (rs + 0x6D2B79F5) | 0; let t = Math.imul(rs ^ (rs >>> 15), 1 | rs); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
Math.random = rand;
require(path.join(__dirname, 'tq.js'));
module.exports = { seed(s) { rs = s | 0; }, T: globalThis.T, Q: globalThis.Q };
