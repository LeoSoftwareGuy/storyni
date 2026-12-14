/* First Snow — reference engine for the Storyni memory film template.
 * renderFrame(ctx, T, film) draws any moment of a film as a pure function of film time T (seconds).
 * All randomness comes from seeded hashes; ice cracks are pre-defined polylines revealed over time.
 * Logical frame 1080x1920; any canvas size with 9:16 aspect works (resolution-independent).
 */
(function (global) {
'use strict';
const W = 1080, H = 1920;

/* ------------------------------------------------------------------ utils */
function hash() { let h = 2166136261 >>> 0; for (let a = 0; a < arguments.length; a++) { const s = String(arguments[a]); for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619) >>> 0; } h ^= 0x2f; h = Math.imul(h, 16777619) >>> 0; } h ^= h >>> 15; h = Math.imul(h, 0x85ebca6b) >>> 0; h ^= h >>> 13; return h >>> 0; }
function rnd() { return hash.apply(null, arguments) / 4294967296; }
function rng(seed) { let a = hash(seed); return function () { a = (a + 0x6D2B79F5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
const clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
const lerp = (a, b, t) => a + (b - a) * t;
const seg = (t, a, b) => clamp((t - a) / (b - a));
const E = {
  out: t => 1 - Math.pow(1 - t, 3), in: t => t * t * t,
  inOut: t => t < .5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2,
  sine: t => -(Math.cos(Math.PI * t) - 1) / 2,
  back: t => { const c1 = 1.5, c3 = c1 + 1; return 1 + c3 * Math.pow(t - 1, 3) + c1 * Math.pow(t - 1, 2); }
};

/* --------------------------------------------------------------- palette */
const C = {
  snow: '#F6F9FC', snowShade: '#DCE6F1', ice: '#BFD8EA', iceDeep: '#7FA6C6', silver: '#C9D3DE',
  navy: '#14213D', navy2: '#1D3157', blueHour: '#2C4570', ink: '#22385F', inkSoft: '#3E5A86',
  dusk: '#D9A0AE', gold: '#EFC58C', amber: '#FFB45E', amberDeep: '#E6852F', cream: '#FBEAD0', paper: '#F4F1EA'
};
const SKY = {
  dawn:  [[0, '#1E3159'], [0.42, '#4E6EA3'], [0.66, '#A9C1E2'], [0.8, '#C9D8EE'], [1, '#8FA7CC']],
  noon:  [[0, '#9FB7D3'], [0.4, '#D3E1EE'], [0.7, '#F3F7FB'], [1, '#D2DEEB']],
  dusk:  [[0, '#16233F'], [0.38, '#30466F'], [0.58, '#B78C9F'], [0.68, '#E4B99A'], [0.75, '#E9C590'], [0.86, '#55688F'], [1, '#22355A']],
  night: [[0, '#070E1F'], [0.45, '#13234A'], [0.75, '#1F3563'], [1, '#162749']]
};
/* fonts: bundled, all with Latin + Cyrillic */
const F = {
  hand: s => `${s}px "Pangolin", "Caveat", cursive`,          // finger in frost / pressed into snow
  marker: s => `600 ${s}px "Caveat", "Pangolin", cursive`,     // captions on prints
  serif: s => `italic 500 ${s}px "Cormorant Garamond", Georgia, serif`,
  serifUp: s => `500 ${s}px "Cormorant Garamond", Georgia, serif`,
  caps: s => `500 ${s}px "Cormorant SC", "Cormorant Garamond", serif`,
  mono: s => `${s}px "PT Mono", "Courier New", monospace`,
  ui: s => `600 ${s}px "Manrope", system-ui, sans-serif`
};
const LABELS = {
  en: { day: n => `Day ${n}`, days: (a, b) => `Days ${a}–${b}`, cDays: n => n === 1 ? '1 day' : `${n} days`, cPhotos: n => `${n} photos`, cNotes: n => n === 1 ? '1 note' : `${n} notes`, cPlaces: n => `${n} places`, months: ['January','February','March','April','May','June','July','August','September','October','November','December'] },
  ru: { day: n => `День ${n}`, days: (a, b) => `Дни ${a}–${b}`, cDays: n => `${n} ${plRu(n, 'день', 'дня', 'дней')}`, cPhotos: n => `${n} ${plRu(n, 'фото', 'фото', 'фото')}`, cNotes: n => `${n} ${plRu(n, 'заметка', 'заметки', 'заметок')}`, cPlaces: n => `${n} ${plRu(n, 'место', 'места', 'мест')}`, months: ['январь','февраль','март','апрель','май','июнь','июль','август','сентябрь','октябрь','ноябрь','декабрь'] }
};
function plRu(n, a, b, c) { const m = n % 10, h = n % 100; if (m === 1 && h !== 11) return a; if (m >= 2 && m <= 4 && (h < 10 || h >= 20)) return b; return c; }

/* ------------------------------------------------------------ canvases */
const cache = new Map();
function mk(w, h) { const c = (typeof OffscreenCanvas !== 'undefined' && !global.document) ? new OffscreenCanvas(w, h) : document.createElement('canvas'); c.width = w; c.height = h; return c; }
function cached(key, w, h, draw) { let c = cache.get(key); if (!c) { c = mk(w, h); draw(c.getContext('2d'), w, h); cache.set(key, c); } return c; }
function scratch(key, ctx) { const cw = ctx.canvas.width, ch = ctx.canvas.height; let c = cache.get('scr:' + key); if (!c || c.width !== cw || c.height !== ch) { c = mk(cw, ch); cache.set('scr:' + key, c); } const x = c.getContext('2d'); x.setTransform(1, 0, 0, 1, 0, 0); x.globalAlpha = 1; x.globalCompositeOperation = 'source-over'; x.filter = 'none'; x.clearRect(0, 0, cw, ch); x.setTransform(cw / W, 0, 0, ch / H, 0, 0); return x; }
function blit(ctx, c) { ctx.save(); ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.drawImage(c, 0, 0); ctx.restore(); }

function gradV(ctx, y0, y1, stops) { const g = ctx.createLinearGradient(0, y0, 0, y1); stops.forEach(s => g.addColorStop(s[0], s[1])); return g; }
function rr(ctx, x, y, w, h, r) { ctx.beginPath(); ctx.moveTo(x + r, y); ctx.arcTo(x + w, y, x + w, y + h, r); ctx.arcTo(x + w, y + h, x, y + h, r); ctx.arcTo(x, y + h, x, y, r); ctx.arcTo(x, y, x + w, y, r); ctx.closePath(); }
function blobPath(ctx, cx, cy, rx, ry, seed, wob = 0.08) { ctx.beginPath(); const n = 48; for (let i = 0; i <= n; i++) { const a = i / n * Math.PI * 2; const k = 1 + wob * (Math.sin(a * 3 + rnd(seed, 1) * 6) * .6 + Math.sin(a * 5 + rnd(seed, 2) * 6) * .4); const x = cx + Math.cos(a) * rx * k, y = cy + Math.sin(a) * ry * k; i ? ctx.lineTo(x, y) : ctx.moveTo(x, y); } ctx.closePath(); }

/* --------------------------------------------------------------- images */
let IMG = {};
function img(key) { return IMG[key]; }
function cover(ctx, im, x, y, w, h, zoom = 1, fx = 0.5, fy = 0.45) {
  if (!im) { ctx.fillStyle = '#9fb3c8'; ctx.fillRect(x, y, w, h); return; }
  const iw = im.naturalWidth || im.width, ih = im.naturalHeight || im.height;
  const s = Math.max(w / iw, h / ih) * zoom; const sw = w / s, sh = h / s;
  ctx.drawImage(im, clamp((iw - sw) * fx, 0, iw - sw), clamp((ih - sh) * fy, 0, ih - sh), sw, sh, x, y, w, h);
}
function blurred(key, r) { const im = img(key); if (!im) return null; return cached('blur:' + key + ':' + r, 256, 256, (x, w, h) => { x.filter = `blur(${r}px)`; cover(x, im, -20, -20, w + 40, h + 40); }); }
function aspectOf(key) { const im = img(key); return im ? (im.naturalWidth || im.width) / (im.naturalHeight || im.height) : 1; }

/* ------------------------------------------------------------- textures */
function noiseTile(i) { return cached('grain' + i, 256, 256, (x, w, h) => { const d = x.createImageData(w, h); const r = rng('grain' + i); for (let p = 0; p < d.data.length; p += 4) { const v = 128 + (r() - .5) * 120; d.data[p] = d.data[p + 1] = d.data[p + 2] = v; d.data[p + 3] = 255; } x.putImageData(d, 0, 0); }); }
function grain(ctx, T, amt = 0.07) { const t = noiseTile(Math.floor(T * 24) % 4); ctx.save(); ctx.globalAlpha = amt; ctx.globalCompositeOperation = 'overlay'; const p = ctx.createPattern(t, 'repeat'); ctx.fillStyle = p; ctx.fillRect(0, 0, W, H); ctx.restore(); }

/* fern frost: segments with a growth order so it can be revealed over time */
function fernSegments(seed, mode, w, h) {
  const k = 'fseg:' + seed + mode + w + 'x' + h; if (cache.has(k)) return cache.get(k);
  const r = rng(k), segs = [];
  function grow(x, y, a, len, depth, t0, curl) {
    const step = depth === 0 ? 4.5 : 3.2; const n = Math.max(2, Math.floor(len / step));
    for (let i = 0; i < n; i++) {
      const nx = x + Math.cos(a) * step, ny = y + Math.sin(a) * step; const o = t0 + i / n * (0.5 / (depth + 1));
      segs.push([x, y, nx, ny, depth, o]);
      if (depth < 2 && i > 1 && r() < (depth === 0 ? .92 : .7)) { const s = i % 2 ? 1 : -1; const bl = len * (depth === 0 ? .34 : .4) * (1 - i / n) * (.6 + r() * .6); if (bl > 4) grow(nx, ny, a + s * (0.95 + r() * .35), bl, depth + 1, o, -s * .04); }
      x = nx; y = ny; a += curl;
    }
  }
  if (mode === 'full') { for (let i = 0; i < 90; i++) grow(r() * w, r() * h, r() * 6.28, 70 + r() * 170, 0, r() * .4, (r() - .5) * .05); }
  else { for (let i = 0; i < 150; i++) { let x, y, a; const e = Math.floor(r() * 4), u = r(); if (e === 0) { x = u * w; y = -4; a = Math.PI / 2; } else if (e === 1) { x = u * w; y = h + 4; a = -Math.PI / 2; } else if (e === 2) { x = -4; y = u * h; a = 0; } else { x = w + 4; y = u * h; a = Math.PI; } a += (r() - .5) * 1.4; const long = r() < .12; grow(x, y, a, long ? 120 + r() * 90 : 35 + r() * 75, 0, r() * .35, (r() - .5) * .06); } }
  cache.set(k, segs); return segs;
}
function drawFern(x, segs, p, alpha, scale) {
  x.lineCap = 'round';
  const pass = (wmul, amul) => { for (let d = 0; d < 3; d++) { x.beginPath(); x.lineWidth = (1.7 - d * .45) * scale * wmul; x.strokeStyle = `rgba(255,255,255,${alpha * amul * (0.9 - d * .18)})`; for (const s of segs) if (s[4] === d && s[5] <= p) { x.moveTo(s[0], s[1]); x.lineTo(s[2], s[3]); } x.stroke(); } };
  x.save(); x.filter = 'blur(2.5px)'; pass(2.6, .45); x.restore(); pass(1, 1);
}
/* frost layer (half res): mode 'border' (04), 'full' (09). haze 0..1 */
function frostCanvas(seed, mode, haze) {
  return cached(`frost:${seed}:${mode}:${haze}`, 540, 960, (x, w, h) => {
    if (mode === 'full') { x.fillStyle = `rgba(226,236,246,${haze})`; x.fillRect(0, 0, w, h); }
    else { // haze strongest at edges
      const g = x.createRadialGradient(w / 2, h / 2, w * .38, w / 2, h / 2, h * .6); g.addColorStop(0, `rgba(230,238,248,${haze * .12})`); g.addColorStop(1, `rgba(235,242,250,${haze})`); x.fillStyle = g; x.fillRect(0, 0, w, h);
    }
    const r = rng('fdots' + seed); for (let i = 0; i < 2600; i++) { x.fillStyle = `rgba(255,255,255,${r() * .35})`; x.fillRect(r() * w, r() * h, 1, 1); }
    drawFern(x, fernSegments(seed, mode, w, h), 1, mode === 'full' ? .5 : .62, 1);
  });
}
function frostGrow(ctx, seed, mode, p, alpha = 1) { // growing frost drawn live (for creeping frost)
  const x = scratch('fg', ctx); x.save(); x.scale(2, 2); drawFern(x, fernSegments(seed, mode, 540, 960), p, .7, 1); x.restore(); ctx.save(); ctx.globalAlpha = alpha; blit(ctx, x.canvas); ctx.restore();
}
/* snow surface, top-down; variant 'day' | 'sun' | 'blue' */
function snowSurface(ctx, variant, seed = 1) {
  const c = cached('snow:' + variant + seed, 540, 960, (x, w, h) => {
    const base = variant === 'blue' ? ['#9FB4D6', '#7E97C0'] : ['#F3F7FB', '#DDE7F1'];
    x.fillStyle = gradV(x, 0, h, [[0, base[0]], [1, base[1]]]); x.fillRect(0, 0, w, h);
    const r = rng('snow' + seed + variant);
    for (let i = 0; i < 40; i++) { const cx = r() * w, cy = r() * h, rad = 40 + r() * 160; const g = x.createRadialGradient(cx, cy, 0, cx, cy, rad); const dark = r() < .5; g.addColorStop(0, dark ? 'rgba(60,90,140,0.07)' : 'rgba(255,255,255,0.18)'); g.addColorStop(1, 'rgba(0,0,0,0)'); x.fillStyle = g; x.fillRect(cx - rad, cy - rad, rad * 2, rad * 2); }
    const d = x.getImageData(0, 0, w, h); for (let p = 0; p < d.data.length; p += 4) { const n = (r() - .5) * (variant === 'blue' ? 26 : 18); d.data[p] += n; d.data[p + 1] += n; d.data[p + 2] += n * .8; } x.putImageData(d, 0, 0);
    if (variant === 'sun') { x.save(); x.globalCompositeOperation = 'soft-light'; x.translate(w * .7, 0); x.rotate(.5); const g = x.createLinearGradient(-200, 0, 200, 0); g.addColorStop(0, 'rgba(255,255,255,0)'); g.addColorStop(.5, 'rgba(255,250,235,0.9)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(-200, -200, 400, 1600); x.restore(); x.fillStyle = 'rgba(90,120,170,0.10)'; x.beginPath(); x.moveTo(0, h * .55); x.bezierCurveTo(w * .3, h * .5, w * .6, h * .75, w, h * .7); x.lineTo(w, h); x.lineTo(0, h); x.fill(); }
  });
  ctx.drawImage(c, 0, 0, W, H);
}
function sparkle(ctx, T, seed, n = 60, area = [0, 0, W, H], col = '255,255,255') {
  for (let i = 0; i < n; i++) { const ph = rnd(seed, i, 'p') * 6.28, sp = 1.5 + rnd(seed, i, 's') * 2.5; const a = Math.pow(Math.max(0, Math.sin(T * sp + ph)), 12); if (a < .05) continue; const x = area[0] + rnd(seed, i, 'x') * area[2], y = area[1] + rnd(seed, i, 'y') * area[3], s = 2 + rnd(seed, i, 'r') * 5; ctx.fillStyle = `rgba(${col},${a})`; ctx.beginPath(); ctx.moveTo(x - s, y); ctx.lineTo(x, y - s * .25); ctx.lineTo(x + s, y); ctx.lineTo(x, y + s * .25); ctx.fill(); ctx.beginPath(); ctx.moveTo(x, y - s); ctx.lineTo(x + s * .25, y); ctx.lineTo(x, y + s); ctx.lineTo(x - s * .25, y); ctx.fill(); }
}

/* ---------------------------------------------------------- snowfall */
function dotSprite() { return cached('dot', 64, 64, (x) => { const g = x.createRadialGradient(32, 32, 0, 32, 32, 32); g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(.35, 'rgba(255,255,255,.8)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 64, 64); }); }
function crystal(x, cx, cy, R, lw) { x.lineCap = 'round'; x.lineWidth = lw; x.strokeStyle = '#fff'; x.beginPath(); for (let k = 0; k < 6; k++) { const a = k * Math.PI / 3; const ex = cx + Math.cos(a) * R, ey = cy + Math.sin(a) * R; x.moveTo(cx, cy); x.lineTo(ex, ey); for (const f of [.45, .7]) { const bx = cx + Math.cos(a) * R * f, by = cy + Math.sin(a) * R * f, l = R * (f === .45 ? .32 : .22); for (const s of [-1, 1]) { x.moveTo(bx, by); x.lineTo(bx + Math.cos(a + s * .8) * l, by + Math.sin(a + s * .8) * l); } } } x.stroke(); }
function flakeSprite(blur) { return cached('flake' + blur, 200, 200, (x) => { x.filter = `blur(${blur}px)`; crystal(x, 100, 100, 70, 9); }); }
/* layered snowfall, pure function of T. density 0..2, wind px/s */
function snowfall(ctx, T, o = {}) {
  const seed = o.seed || 'sf', dens = o.density == null ? 1 : o.density, wind = o.wind || 14, sp = o.speed || 1, al = o.alpha == null ? 1 : o.alpha;
  const dot = dotSprite();
  const layers = [ // far small sharp → near large blurred
    { n: 110, r: [2, 4], v: [55, 80], a: .85 }, { n: 55, r: [5, 9], v: [95, 140], a: .8 }, { n: o.bokeh === false ? 0 : 10, r: [26, 46], v: [190, 260], a: .35 }];
  ctx.save();
  layers.forEach((L, li) => {
    const n = Math.round(L.n * dens);
    for (let i = 0; i < n; i++) {
      const rr_ = lerp(L.r[0], L.r[1], rnd(seed, li, i, 'r')), v = lerp(L.v[0], L.v[1], rnd(seed, li, i, 'v')) * sp;
      const y = ((rnd(seed, li, i, 'y') * (H + 200) + v * T) % (H + 200)) - 100;
      const x = (((rnd(seed, li, i, 'x') * (W + 200) + wind * (li + 1) * .6 * T + Math.sin(T * (.6 + rnd(seed, li, i, 'w')) + i) * 18 * (li + 1)) % (W + 200)) + W + 200) % (W + 200) - 100;
      ctx.globalAlpha = L.a * al * (.6 + .4 * rnd(seed, li, i, 'a'));
      ctx.drawImage(dot, x - rr_, y - rr_, rr_ * 2, rr_ * 2);
    }
  });
  if (o.crystals) { // big soft foreground flakes (02, 04)
    const fs = flakeSprite(5);
    for (let i = 0; i < o.crystals; i++) { const s = 110 + rnd(seed, 'c', i) * 120, v = (40 + rnd(seed, 'cv', i) * 40) * sp; const y = ((rnd(seed, 'cy', i) * (H + 400) + v * T) % (H + 400)) - 200; const x = rnd(seed, 'cx', i) * W + Math.sin(T * .4 + i) * 30; ctx.globalAlpha = .38 * al; ctx.save(); ctx.translate(x, y); ctx.rotate(T * .15 * (i % 2 ? 1 : -1) + i); ctx.drawImage(fs, -s / 2, -s / 2, s, s); ctx.restore(); }
  }
  ctx.restore();
}
function bokeh(ctx, T, seed, n, col, rmin, rmax, area) {
  const dot = dotSprite(); ctx.save();
  for (let i = 0; i < n; i++) { const r = lerp(rmin, rmax, rnd(seed, i, 'r')); const x = area[0] + rnd(seed, i, 'x') * area[2] + Math.sin(T * .3 + i) * 8; const y = area[1] + rnd(seed, i, 'y') * area[3] + Math.cos(T * .25 + i) * 6; ctx.globalAlpha = .25 + .35 * rnd(seed, i, 'a'); if (col) { const g = ctx.createRadialGradient(x, y, 0, x, y, r); g.addColorStop(0, col.replace('A', '0.9')); g.addColorStop(.7, col.replace('A', '0.5')); g.addColorStop(1, col.replace('A', '0')); ctx.fillStyle = g; ctx.beginPath(); ctx.arc(x, y, r, 0, 7); ctx.fill(); } else ctx.drawImage(dot, x - r, y - r, r * 2, r * 2); }
  ctx.restore();
}

/* ------------------------------------------------------------ text */
function wrap(ctx, text, maxW) { const words = String(text).split(/\s+/); const lines = []; let cur = ''; for (const w of words) { const t = cur ? cur + ' ' + w : w; if (ctx.measureText(t).width > maxW && cur) { lines.push(cur); cur = w; } else cur = t; } if (cur) lines.push(cur); return lines; }
function fit(ctx, text, font, maxW, maxLines, size, minSize) { for (let s = size; s >= minSize; s -= 2) { ctx.font = font(s); const l = wrap(ctx, text, maxW); if (l.length <= maxLines) return { lines: l, size: s }; } ctx.font = font(minSize); return { lines: wrap(ctx, text, maxW), size: minSize }; }
/* text drawn line by line, revealed left→right like a finger writing (p 0..1) */
function revealText(ctx, fitted, font, x, y, lh, align, p, drawFn) {
  const tot = fitted.lines.reduce((a, l) => a + l.length, 0) || 1; let acc = 0;
  ctx.font = font(fitted.size);
  fitted.lines.forEach((l, i) => {
    const lp = clamp((p * tot - acc) / l.length); acc += l.length; if (lp <= 0) return;
    const w = ctx.measureText(l).width; const lx = align === 'center' ? x - w / 2 : align === 'right' ? x - w : x; const ly = y + i * lh;
    ctx.save(); ctx.beginPath(); ctx.rect(lx - 20, ly - fitted.size * 1.2, (w + 40) * lp, fitted.size * 1.8); ctx.clip(); ctx.textAlign = 'left'; drawFn(ctx, l, lx, ly); ctx.restore();
  });
}
/* finger in frost: cuts the frost layer and tints the letters */
function fingerCut(fx, l, x, y, size) { fx.save(); fx.globalCompositeOperation = 'destination-out'; fx.shadowColor = 'rgba(0,0,0,1)'; fx.shadowBlur = size * .12; fx.fillStyle = '#000'; fx.fillText(l, x, y); fx.lineWidth = size * .05; fx.strokeStyle = '#000'; fx.strokeText(l, x, y); fx.restore(); }
function fingerInk(ctx, l, x, y, size, ink, light) { ctx.save(); ctx.fillStyle = light ? 'rgba(10,20,40,0.5)' : 'rgba(255,255,255,0.35)'; ctx.fillText(l, x + size * .025, y + size * .03); ctx.fillStyle = ink; ctx.shadowColor = 'rgba(10,20,40,0.35)'; ctx.shadowBlur = size * .08; ctx.fillText(l, x, y); ctx.restore(); }
/* pressed into snow: an imprint lit from top-left */
function pressed(ctx, l, x, y, size, ink = 'rgba(46,74,120,0.92)') { ctx.save(); ctx.fillStyle = 'rgba(255,255,255,0.85)'; ctx.fillText(l, x + size * .035, y + size * .04); ctx.fillStyle = 'rgba(20,40,80,0.35)'; ctx.fillText(l, x - size * .02, y - size * .025); ctx.fillStyle = ink; ctx.fillText(l, x, y); ctx.restore(); }

/* ------------------------------------------------------------ balloon */
function balloonPath(ctx) { ctx.beginPath(); ctx.moveTo(0, -1.05); ctx.bezierCurveTo(.62, -1.05, .9, -.68, .86, -.3); ctx.bezierCurveTo(.82, .04, .42, .34, .2, .6); ctx.lineTo(-.2, .6); ctx.bezierCurveTo(-.42, .34, -.82, .04, -.86, -.3); ctx.bezierCurveTo(-.9, -.68, -.62, -1.05, 0, -1.05); ctx.closePath(); }
function balloonLines(ctx, s) { ctx.beginPath(); for (const k of [-.66, -.33, 0, .33, .66]) { ctx.moveTo(0, -1.05); ctx.bezierCurveTo(k * 1.25, -1.0, k * 1.45, -.25, k * .3, .6); } ctx.moveTo(-.2, .6); ctx.lineTo(-.15, .82); ctx.moveTo(.2, .6); ctx.lineTo(.15, .82); ctx.moveTo(-.07, .6); ctx.lineTo(-.06, .82); ctx.moveTo(.07, .6); ctx.lineTo(.06, .82); }
function flame(ctx, x, y, s, T, glow = 1) {
  const f = 1 + .08 * Math.sin(T * 13) + .05 * Math.sin(T * 21 + 1);
  const g = ctx.createRadialGradient(x, y, 0, x, y, s * 5 * glow); g.addColorStop(0, 'rgba(255,190,110,0.55)'); g.addColorStop(1, 'rgba(255,170,80,0)'); ctx.fillStyle = g; ctx.beginPath(); ctx.arc(x, y, s * 5 * glow, 0, 7); ctx.fill();
  ctx.save(); ctx.translate(x, y); ctx.scale(1, f); ctx.beginPath(); ctx.moveTo(0, -s * 1.6); ctx.bezierCurveTo(s * .7, -s * .6, s * .6, s * .5, 0, s * .55); ctx.bezierCurveTo(-s * .6, s * .5, -s * .7, -s * .6, 0, -s * 1.6); const fg = ctx.createLinearGradient(0, -s * 1.6, 0, s * .5); fg.addColorStop(0, '#FFF1C9'); fg.addColorStop(.6, C.amber); fg.addColorStop(1, C.amberDeep); ctx.fillStyle = fg; ctx.fill(); ctx.restore();
}
/* style: 'glass' (04 emblem), 'pressed' (05 imprint), 'mark' (small frost mark) */
function balloon(ctx, cx, cy, s, style, T = 0, o = {}) {
  ctx.save(); ctx.translate(cx, cy);
  const sc = s; // s = envelope radius in px
  if (style === 'glass') {
    ctx.save(); ctx.scale(sc, sc); balloonPath(ctx); ctx.restore();
    const g = ctx.createRadialGradient(-sc * .3, -sc * .55, sc * .1, 0, -sc * .2, sc * 1.1); g.addColorStop(0, 'rgba(240,248,255,0.55)'); g.addColorStop(.6, 'rgba(190,215,240,0.22)'); g.addColorStop(1, 'rgba(160,190,225,0.35)'); ctx.fillStyle = g; ctx.fill();
    ctx.save(); ctx.clip(); ctx.globalAlpha = .55; const fr = frostCanvas('balloon', 'full', 0); ctx.drawImage(fr, -sc, -sc * 1.1, sc * 2, sc * 3.6); ctx.restore();
    ctx.lineWidth = sc * .035; ctx.strokeStyle = 'rgba(255,255,255,0.85)'; ctx.stroke();
    ctx.save(); ctx.scale(sc, sc); balloonLines(ctx); ctx.restore(); ctx.lineWidth = sc * .022; ctx.strokeStyle = 'rgba(255,255,255,0.55)'; ctx.stroke();
    // frosted top powder
    for (let i = 0; i < 40; i++) { const a = -Math.PI / 2 + (rnd('bp', i) - .5) * 2; const rr2 = sc * (.92 + rnd('bpr', i) * .1); ctx.fillStyle = `rgba(255,255,255,${.5 + rnd('bpa', i) * .5})`; ctx.beginPath(); ctx.arc(Math.cos(a) * rr2 * .85, Math.sin(a) * rr2 - sc * .2, sc * (.015 + rnd('bps', i) * .02), 0, 7); ctx.fill(); }
    // basket
    ctx.fillStyle = 'rgba(220,235,250,0.55)'; rr(ctx, -sc * .17, sc * .82, sc * .34, sc * .2, sc * .04); ctx.fill(); ctx.strokeStyle = 'rgba(255,255,255,0.8)'; ctx.lineWidth = sc * .02; ctx.stroke();
    flame(ctx, 0, sc * .74, sc * .045, T, o.glow || 1);
  } else if (style === 'pressed') {
    ctx.save(); ctx.scale(sc, sc); balloonPath(ctx); ctx.restore();
    ctx.fillStyle = 'rgba(40,70,120,0.22)'; ctx.fill();
    ctx.save(); ctx.translate(sc * .03, sc * .035); ctx.strokeStyle = 'rgba(240,246,255,0.85)'; ctx.lineWidth = sc * .045; ctx.stroke(); ctx.restore();
    ctx.strokeStyle = 'rgba(25,45,90,0.6)'; ctx.lineWidth = sc * .035; ctx.stroke();
    ctx.save(); ctx.scale(sc, sc); balloonLines(ctx); ctx.restore(); ctx.strokeStyle = 'rgba(30,55,100,0.28)'; ctx.lineWidth = sc * .025; ctx.stroke();
    rr(ctx, -sc * .17, sc * .82, sc * .34, sc * .2, sc * .04); ctx.fillStyle = 'rgba(70,100,150,0.2)'; ctx.fill(); ctx.strokeStyle = 'rgba(30,55,100,0.45)'; ctx.stroke();
    if (o.sparkle) sparkle(ctx, T, 'bsp', 14, [-sc, -sc * 1.1, sc * 2, sc * 2]);
  } else { // 'mark' — frost line drawing
    ctx.save(); ctx.scale(sc, sc); balloonPath(ctx); ctx.restore(); ctx.strokeStyle = o.col || 'rgba(255,255,255,0.9)'; ctx.lineWidth = sc * .06; ctx.stroke();
    ctx.save(); ctx.scale(sc, sc); balloonLines(ctx); ctx.restore(); ctx.lineWidth = sc * .04; ctx.stroke(); rr(ctx, -sc * .17, sc * .82, sc * .34, sc * .2, sc * .04); ctx.lineWidth = sc * .05; ctx.stroke();
    if (o.flame) flame(ctx, 0, sc * .74, sc * .06, T, .8);
  }
  ctx.restore();
}

/* --------------------------------------------------------------- prints */
/* polaroid / print with caption on border. returns nothing. */
function print(ctx, key, cx, cy, w, rot, o = {}) {
  const style = o.style || 'polaroid';
  const b = style === 'polaroid' ? w * .06 : style === 'thin' ? w * .025 : 0;
  const pw = w - b * 2, ph = o.ph || (style === 'polaroid' ? pw * (o.ar ? 1 / o.ar : 0.92) : pw / (o.ar || aspectOf(key)));
  const bottom = style === 'polaroid' ? Math.max(w * .2, b) : b; const h = ph + b + bottom;
  ctx.save(); ctx.translate(cx, cy); ctx.rotate(rot); if (o.scale) ctx.scale(o.scale, o.scale); ctx.globalAlpha *= (o.alpha == null ? 1 : o.alpha);
  ctx.shadowColor = o.shadowCol || 'rgba(30,50,90,0.35)'; ctx.shadowBlur = o.shadow == null ? 28 : o.shadow; ctx.shadowOffsetY = (o.shadow == null ? 12 : o.shadow * .4);
  ctx.fillStyle = o.paper || '#F8F8F5'; ctx.fillRect(-w / 2, -h / 2, w, h); ctx.shadowColor = 'transparent';
  if (o.rim) { ctx.save(); ctx.shadowColor = o.rim; ctx.shadowBlur = 40; ctx.strokeStyle = o.rim; ctx.lineWidth = 3; ctx.strokeRect(-w / 2, -h / 2, w, h); ctx.restore(); }
  cover(ctx, img(key), -w / 2 + b, -h / 2 + b, pw, ph, o.zoom || 1);
  if (o.warm) { ctx.fillStyle = o.warm; ctx.fillRect(-w / 2 + b, -h / 2 + b, pw, ph); }
  if (o.flakes != null) meltFlakes(ctx, -w / 2 + b, -h / 2 + b, pw, ph, o.flakes, o.seed || key);
  if (o.caption) { const fsz = o.capSize || w * .11; const f = fit(ctx, o.caption, o.capFont || F.marker, w - b * 2.4, 1, fsz, fsz * .6); ctx.font = (o.capFont || F.marker)(f.size); ctx.fillStyle = o.capCol || '#2C3346'; ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; ctx.fillText(f.lines.join(' '), 0, h / 2 - bottom / 2 + 2); }
  ctx.restore();
  return h;
}
function meltFlakes(ctx, x, y, w, h, t, seed) { // flakes settle then melt into droplets
  for (let i = 0; i < 7; i++) { const t0 = rnd(seed, i, 't') * 2.5; const lt = t - t0; if (lt < 0) continue; const px = x + rnd(seed, i, 'x') * w, py = y + rnd(seed, i, 'y') * h, s = 5 + rnd(seed, i, 's') * 7; const m = seg(lt, .6, 1.8);
    if (m < 1) { ctx.save(); ctx.globalAlpha = (1 - m) * .95; ctx.translate(px, py); ctx.rotate(i); crystal(ctx, 0, 0, s, 1.6); ctx.restore(); }
    if (m > 0) { const dr = s * .45 * m; ctx.fillStyle = `rgba(255,255,255,${.15 * m})`; ctx.beginPath(); ctx.arc(px, py, dr, 0, 7); ctx.fill(); ctx.strokeStyle = `rgba(255,255,255,${.55 * m})`; ctx.lineWidth = 1.2; ctx.stroke(); ctx.fillStyle = `rgba(255,255,255,${.9 * m})`; ctx.beginPath(); ctx.arc(px - dr * .35, py - dr * .35, dr * .25, 0, 7); ctx.fill(); } }
}
function labelStrip(ctx, x, y, w, text, isTime) { const f = fit(ctx, text, F.mono, w - 44, 2, 30, 24); const h = 30 + f.lines.length * f.size * 1.25; ctx.save(); ctx.shadowColor = 'rgba(30,50,90,0.18)'; ctx.shadowBlur = 10; ctx.shadowOffsetY = 3; ctx.fillStyle = '#EFEEE8'; ctx.fillRect(x, y, w, h); ctx.shadowColor = 'transparent'; ctx.font = F.mono(f.size); ctx.fillStyle = '#2B2F3A'; ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; f.lines.forEach((l, i) => ctx.fillText(l, x + w / 2, y + 15 + f.size * .62 + i * f.size * 1.25)); ctx.restore(); return h; }

/* --------------------------------------------------------------- ice */
function crackSet(seed, cx, cy, R) {
  const k = 'crack:' + seed; if (cache.has(k)) return cache.get(k);
  const r = rng(k), rays = [], N = 11; const rings = [0, .16, .42, 1.0];
  for (let i = 0; i < N; i++) { const a = (i + r() * .6) / N * Math.PI * 2; const pts = []; let ang = a; for (let j = 0; j <= 14; j++) { const d = j / 14 * R * 1.5; ang += (r() - .5) * .18; pts.push([cx + Math.cos(ang) * d, cy + Math.sin(ang) * d]); } rays.push({ a, pts }); }
  const at = (ray, f) => ray.pts[Math.round(clamp(f / 1.5) * 14)];
  const shards = []; for (let i = 0; i < N; i++) for (let j = 0; j < rings.length - 1; j++) { const A = rays[i], B = rays[(i + 1) % N]; shards.push({ poly: [at(A, rings[j]), at(A, rings[j + 1]), at(B, rings[j + 1]), at(B, rings[j])], ring: j, i, vx: (r() - .5) * 2, vr: (r() - .5) * 2 }); }
  const ringLines = []; for (let j = 1; j < 3; j++) { const pl = []; for (let i = 0; i <= N; i++) pl.push(at(rays[i % N], rings[j])); ringLines.push(pl); }
  const res = { rays, shards, ringLines, cx, cy }; cache.set(k, res); return res;
}
function polyLen(pl, p) { const n = Math.max(1, Math.floor(p * (pl.length - 1))); return pl.slice(0, n + 1); }
function drawCracks(ctx, cs, p) { ctx.save(); ctx.lineJoin = 'round';
  const pass = (col, lw) => { ctx.strokeStyle = col; ctx.lineWidth = lw; ctx.beginPath(); cs.rays.forEach((ray, i) => { const pl = polyLen(ray.pts, clamp(p * 1.3 - i * .02)); pl.forEach((q, k) => k ? ctx.lineTo(q[0], q[1]) : ctx.moveTo(q[0], q[1])); }); cs.ringLines.forEach((pl, j) => { const rp = clamp(p * 2 - .5 - j * .3); if (rp > 0) polyLen(pl, rp).forEach((q, k) => k ? ctx.lineTo(q[0], q[1]) : ctx.moveTo(q[0], q[1])); }); ctx.stroke(); };
  pass('rgba(40,70,110,0.35)', 4); pass('rgba(255,255,255,0.95)', 1.8); ctx.restore(); }
/* ice slab over a rect: blurred photo + tint + frost; then shards fly on shatter (s 0..1) */
function iceSlab(ctx, key, x, y, w, h, T, o) {
  const cs = crackSet(o.seed, x + w * (o.ix || .55), y + h * (o.iy || .45), Math.max(w, h)); const shatter = o.shatter || 0, crack = o.crack || 0;
  const bl = blurred(key, 10);
  const drawIce = (c) => { if (bl) c.drawImage(bl, x - 10, y - 10, w + 20, h + 20); c.fillStyle = 'rgba(190,215,238,0.45)'; c.fillRect(x, y, w, h); const g = c.createLinearGradient(x, y, x + w, y + h); g.addColorStop(0, 'rgba(255,255,255,0.45)'); g.addColorStop(.45, 'rgba(255,255,255,0.05)'); g.addColorStop(1, 'rgba(255,255,255,0.3)'); c.fillStyle = g; c.fillRect(x, y, w, h); c.save(); c.beginPath(); c.rect(x, y, w, h); c.clip(); c.globalAlpha = .8 * (o.frost == null ? 1 : o.frost); c.drawImage(frostCanvas('ice' + o.seed, 'border', .55), x - w * .05, y - h * .05, w * 1.1, h * 1.1); c.restore(); };
  if (o.reduce) { ctx.save(); ctx.globalAlpha = 1 - shatter; drawIce(ctx); ctx.restore(); return; }
  if (shatter <= 0) { ctx.save(); ctx.beginPath(); ctx.rect(x, y, w, h); ctx.clip(); drawIce(ctx); drawCracks(ctx, cs, crack); ctx.restore(); ctx.strokeStyle = 'rgba(255,255,255,0.8)'; ctx.lineWidth = 3; ctx.strokeRect(x + 1.5, y + 1.5, w - 3, h - 3); return; }
  cs.shards.forEach((s, k) => { const d = clamp(shatter * 1.25 - s.ring * .12 - rnd(o.seed, k) * .1); if (d >= 1) return; const g = E.in(d); ctx.save(); const cx = (s.poly[0][0] + s.poly[2][0]) / 2, cy = (s.poly[0][1] + s.poly[2][1]) / 2; const dx = (cx - cs.cx) * .5 * g + s.vx * 80 * g, dy = (cy - cs.cy) * .3 * g + 900 * g * g; ctx.globalAlpha = 1 - d; ctx.translate(cx + dx, cy + dy); ctx.rotate(s.vr * g * 1.5); ctx.translate(-cx, -cy); ctx.beginPath(); s.poly.forEach((q, i) => i ? ctx.lineTo(q[0], q[1]) : ctx.moveTo(q[0], q[1])); ctx.closePath(); ctx.save(); ctx.clip(); ctx.beginPath(); ctx.rect(x, y, w, h); ctx.clip(); drawIce(ctx); ctx.restore(); ctx.strokeStyle = 'rgba(255,255,255,0.9)'; ctx.lineWidth = 2; ctx.stroke(); ctx.restore(); });
}
function shardsOnSnow(ctx, seed, x, y, w, t, T) { // little fragments that land and stay
  for (let i = 0; i < 16; i++) { const lt = clamp((t - rnd(seed, i, 'd') * .3) / .5); if (lt <= 0) continue; const px = x + rnd(seed, i, 'x') * w, py = y + 10 + rnd(seed, i, 'y') * 140 * E.out(lt) , s = 5 + rnd(seed, i, 's') * 12; ctx.save(); ctx.translate(px, py); ctx.rotate(rnd(seed, i, 'r') * 6); ctx.fillStyle = 'rgba(235,245,255,0.85)'; ctx.strokeStyle = 'rgba(120,150,190,0.5)'; ctx.beginPath(); ctx.moveTo(-s, 0); ctx.lineTo(0, -s * .6); ctx.lineTo(s * .8, s * .2); ctx.lineTo(-s * .2, s * .5); ctx.closePath(); ctx.fill(); ctx.stroke(); ctx.restore(); }
  sparkle(ctx, T, seed + 'ss', 10, [x, y, w, 150]);
}
function powder(ctx, seed, t, pts, n = 220, spread = 260) { // burst of powder snow (t 0..1)
  if (t <= 0 || t >= 1) return; const dot = dotSprite(); ctx.save();
  for (let i = 0; i < n; i++) { const p = pts(rnd(seed, i, 'p')); const a = rnd(seed, i, 'a') * 6.28, v = spread * (.3 + rnd(seed, i, 'v')); const e = E.out(t); const x = p[0] + (p[2] * .7 + Math.cos(a) * .5) * v * e, y = p[1] + (p[3] * .7 + Math.sin(a) * .5) * v * e + 60 * t * t; const r = 2 + rnd(seed, i, 'r') * 9; ctx.globalAlpha = (1 - t) * (.5 + .5 * rnd(seed, i, 'o')); ctx.drawImage(dot, x - r, y - r, r * 2, r * 2); }
  ctx.restore();
}
function rectPerim(x, y, w, h) { return u => { const per = 2 * (w + h); let d = u * per; if (d < w) return [x + d, y, 0, -1]; d -= w; if (d < h) return [x + w, y + d, 1, 0]; d -= h; if (d < w) return [x + w - d, y + h, 0, 1]; d -= w; return [x, y + h - d, -1, 0]; }; }
function iceFrame(ctx, x, y, w, h, b, p, seed) { // 02's ice frame; p = formation 0..1
  if (p <= 0) return; ctx.save(); ctx.globalAlpha = E.out(p);
  ctx.beginPath(); ctx.rect(x - b, y - b, w + 2 * b, h + 2 * b); ctx.rect(x, y, w, h); const g = ctx.createLinearGradient(x, y, x + w, y + h); g.addColorStop(0, 'rgba(235,245,255,0.95)'); g.addColorStop(.5, 'rgba(180,205,230,0.85)'); g.addColorStop(1, 'rgba(230,242,252,0.95)'); ctx.fillStyle = g; ctx.fill('evenodd');
  ctx.save(); ctx.clip('evenodd'); ctx.drawImage(frostCanvas('frame' + seed, 'full', .2), x - b, y - b, w + 2 * b, h + 2 * b); ctx.restore();
  ctx.strokeStyle = 'rgba(255,255,255,0.95)'; ctx.lineWidth = 2.5; ctx.strokeRect(x - b + 4, y - b + 4, w + 2 * b - 8, h + 2 * b - 8); ctx.strokeStyle = 'rgba(120,150,190,0.6)'; ctx.lineWidth = 2; ctx.strokeRect(x - 1, y - 1, w + 2, h + 2);
  const dot = dotSprite(); const per = rectPerim(x - b, y - b, w + 2 * b, h + 2 * b); // snow clumps on the frame
  for (let i = 0; i < 70; i++) { const u = rnd(seed, i, 'u'); const q = per(u); const top = q[3] < 0 || (q[2] !== 0 && rnd(seed, i, 'k') < .3); if (!top && rnd(seed, i, 'z') < .6) continue; const r = (10 + rnd(seed, i, 'r') * 26) * E.out(p); ctx.globalAlpha = .9 * E.out(p); ctx.drawImage(dot, q[0] - r + q[2] * 6, q[1] - r + q[3] * 6, r * 2, r * 2); }
  ctx.restore();
}

/* --------------------------------------------------------- backgrounds */
let PLATES = {};
function plate(ctx, name) { const p = PLATES[name]; if (p) { cover(ctx, p, 0, 0, W, H); return true; } return false; }
function sky(ctx, tod) { ctx.fillStyle = gradV(ctx, 0, H, SKY[tod] || SKY.dusk); ctx.fillRect(0, 0, W, H); }
function blueHourWindow(ctx, T, seed) { // 10: blue-hour window, amber lamp + bokeh
  if (plate(ctx, 'bluehour_window')) return;
  ctx.fillStyle = gradV(ctx, 0, H, [[0, '#0E1A38'], [.5, '#1C2F5E'], [1, '#14244A']]); ctx.fillRect(0, 0, W, H);
  const g = ctx.createRadialGradient(80, 1420, 10, 80, 1420, 760); g.addColorStop(0, 'rgba(255,176,90,0.95)'); g.addColorStop(.25, 'rgba(240,140,60,0.55)'); g.addColorStop(1, 'rgba(240,140,60,0)'); ctx.fillStyle = g; ctx.fillRect(0, 0, W, H);
  ctx.fillStyle = 'rgba(8,12,24,0.55)'; ctx.fillRect(0, 0, 70, H); ctx.fillRect(0, 1640, W, 280); // window frame & sill
  ctx.fillStyle = gradV(ctx, 1640, 1920, [[0, '#2a2420'], [1, '#120f0d']]); ctx.fillRect(0, 1660, W, 260);
  bokeh(ctx, T, seed + 'bk', 16, 'rgba(255,184,96,A)', 22, 60, [0, 1150, 520, 450]);
}
function steam(ctx, x, y, T, seed, a = .35) { ctx.save(); ctx.lineCap = 'round'; for (let i = 0; i < 4; i++) { ctx.beginPath(); const ph = rnd(seed, i) * 6; for (let k = 0; k <= 30; k++) { const u = k / 30; const yy = y - u * 300; const xx = x + (i - 1.5) * 22 + Math.sin(u * 5 + T * 1.3 + ph) * 26 * u; k ? ctx.lineTo(xx, yy) : ctx.moveTo(xx, yy); } ctx.strokeStyle = `rgba(255,240,225,${a * (.6 + .4 * Math.sin(T + i))})`; ctx.lineWidth = 16; ctx.filter = 'blur(8px)'; ctx.stroke(); } ctx.filter = 'none'; ctx.restore(); }
function mug(ctx, x, y, T) { ctx.save(); ctx.fillStyle = '#231c19'; rr(ctx, x - 150, y - 260, 300, 270, 30); ctx.fill(); ctx.lineWidth = 30; ctx.strokeStyle = '#231c19'; ctx.beginPath(); ctx.arc(x + 160, y - 130, 66, -1.25, 1.25); ctx.stroke(); const g = ctx.createLinearGradient(x - 150, 0, x + 150, 0); g.addColorStop(0, 'rgba(255,170,90,0.55)'); g.addColorStop(.28, 'rgba(255,170,90,0.04)'); g.addColorStop(.9, 'rgba(120,150,220,0.0)'); g.addColorStop(1, 'rgba(120,150,220,0.25)'); ctx.fillStyle = g; rr(ctx, x - 150, y - 260, 300, 270, 30); ctx.fill(); ctx.fillStyle = 'rgba(255,200,150,0.25)'; ctx.fillRect(x - 140, y - 258, 280, 6); ctx.restore(); steam(ctx, x, y - 270, T, 'mug', .5); }
function bokehSnowBg(ctx, T, seed, warm) { // 08: soft blue-white bokeh
  ctx.fillStyle = gradV(ctx, 0, H, [[0, '#B8CADB'], [.5, '#D7E2EC'], [1, '#EEF2F6']]); ctx.fillRect(0, 0, W, H);
  bokeh(ctx, T, seed, 26, null, 20, 70, [0, 0, W, H]); if (warm) bokeh(ctx, T, seed + 'w', 8, 'rgba(255,200,130,A)', 14, 30, [0, 400, W, 700]);
}

/* ======================================================================
 *  SCENES — each draw(ctx, sc, t, B, film, o) with t = local seconds, B = beat length
 * ==================================================================== */
const S = {};
const capOrTime = p => p.caption || p.time;

/* 1. Opening — 04 composition with the memory name */
S.opening = function (ctx, sc, t, B, film, o) {
  if (!plate(ctx, 'dusk_frost_window')) sky(ctx, 'dusk');
  snowfall(ctx, t + 3, { seed: 'op', density: .9, crystals: 5, speed: o.reduce ? .5 : 1 });
  // balloon rises in
  const bp = E.out(seg(t, 0, 2.5 * B)); const by = lerp(820, 700, bp) + (o.reduce ? 0 : Math.sin(t * .8) * 8);
  ctx.save(); ctx.globalAlpha = bp; balloon(ctx, W / 2, by, 230, 'glass', t, { glow: 1 + .5 * seg(t, 2 * B, 4 * B) }); ctx.restore();
  // frost + finger-written name
  const fx = scratch('frost', ctx); fx.drawImage(frostCanvas('op', 'border', .55), 0, 0, W, H);
  const hz = fx.createRadialGradient(W / 2, 1290, 60, W / 2, 1290, 520); hz.addColorStop(0, 'rgba(232,238,246,0.42)'); hz.addColorStop(1, 'rgba(232,238,246,0)'); fx.fillStyle = hz; fx.fillRect(0, 900, W, 800);
  const name = film.name; const ff = fit(ctx, name, F.hand, 880, 3, 176, 92); const lh = ff.size * 1.02; const y0 = 1270 - (ff.lines.length - 1) * lh / 2 + ff.size * .3;
  const wp = seg(t, 2 * B, 5 * B);
  revealText(fx, ff, F.hand, W / 2, y0, lh, 'center', wp, (c, l, x, y) => fingerCut(c, l, x, y, ff.size));
  blit(ctx, fx.canvas);
  ctx.textBaseline = 'alphabetic'; revealText(ctx, ff, F.hand, W / 2, y0, lh, 'center', wp, (c, l, x, y) => fingerInk(c, l, x, y, ff.size, 'rgba(18,34,66,0.62)'));
  ctx.save(); ctx.globalAlpha = seg(t, 5 * B, 6 * B); ctx.font = F.serif(64); ctx.textAlign = 'center'; ctx.fillStyle = C.cream; ctx.shadowColor = 'rgba(10,20,40,0.6)'; ctx.shadowBlur = 18; ctx.fillText(film.dateLabel, W / 2, y0 + (ff.lines.length - 1) * lh + 150); ctx.restore();
};
/* 3b. Day transition — snowfall variant (04) */
S.snowday = function (ctx, sc, t, B, film, o) {
  if (!plate(ctx, 'dusk_frost_window')) sky(ctx, sc.tod);
  snowfall(ctx, t + sc.idx * 7, { seed: 'sd' + sc.idx, density: .9, crystals: 4, speed: o.reduce ? .5 : 1 });
  balloon(ctx, W / 2, 690 + (o.reduce ? 0 : Math.sin(t) * 8), 210, 'glass', t);
  const fx = scratch('frost', ctx); fx.drawImage(frostCanvas('sd', 'border', .55), 0, 0, W, H);
  const hz = fx.createRadialGradient(W / 2, 1290, 60, W / 2, 1290, 520); hz.addColorStop(0, 'rgba(232,238,246,0.4)'); hz.addColorStop(1, 'rgba(232,238,246,0)'); fx.fillStyle = hz; fx.fillRect(0, 900, W, 800);
  const big = sc.big; const ff = fit(ctx, big, F.hand, 860, 2, 210, 110); const lh = ff.size; const y0 = 1300 - (ff.lines.length - 1) * lh / 2;
  const wp = seg(t, .3 * B, 2 * B);
  revealText(fx, ff, F.hand, W / 2, y0, lh, 'center', wp, (c, l, x, y) => fingerCut(c, l, x, y, ff.size)); blit(ctx, fx.canvas);
  const ink = sc.tod === 'night' ? 'rgba(236,242,250,0.88)' : sc.tod === 'noon' ? 'rgba(20,40,80,0.72)' : 'rgba(18,34,66,0.62)';
  revealText(ctx, ff, F.hand, W / 2, y0, lh, 'center', wp, (c, l, x, y) => fingerInk(c, l, x, y, ff.size, ink, sc.tod === 'night'));
  if (sc.small) { ctx.save(); ctx.globalAlpha = seg(t, 1.5 * B, 2.5 * B); const f2 = fit(ctx, sc.small, F.serif, 820, 2, 76, 52); ctx.font = F.serif(f2.size); ctx.textAlign = 'center'; const lightSky = sc.tod === 'noon' || sc.tod === 'dawn'; ctx.fillStyle = lightSky ? C.ink : C.cream; ctx.shadowColor = lightSky ? 'rgba(255,255,255,0.8)' : 'rgba(10,20,40,0.6)'; ctx.shadowBlur = 16; f2.lines.forEach((l, i) => ctx.fillText(l, W / 2, y0 + (ff.lines.length - 1) * lh + 170 + i * f2.size * 1.1)); ctx.restore(); }
};
/* 3a. Day transition — footprints variant (05) */
function routePath(seed, n) { const k = 'route:' + seed + n; if (cache.has(k)) return cache.get(k); const r = rng(k); const pts = [[110 + r() * 60, 1990]]; for (let i = 1; i <= n; i++) { const u = i / n; pts.push([lerp(330, 700, u) + (i < n ? (i % 2 ? -1 : 1) * (120 + r() * 120) : 0), lerp(1640, 520, u)]); }
  // Catmull-Rom sample, equal-step footprints
  const samp = []; const P = [pts[0]].concat(pts, [pts[pts.length - 1]]); for (let i = 1; i < P.length - 2; i++) for (let s = 0; s < 40; s++) { const u = s / 40, p0 = P[i - 1], p1 = P[i], p2 = P[i + 1], p3 = P[i + 2]; const f = (a, b, c, d) => .5 * ((2 * b) + (-a + c) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (-a + 3 * b - 3 * c + d) * u * u * u); samp.push([f(p0[0], p1[0], p2[0], p3[0]), f(p0[1], p1[1], p2[1], p3[1])]); } samp.push(pts[pts.length - 1]);
  const steps = []; let acc = 0, side = 1; for (let i = 1; i < samp.length; i++) { const dx = samp[i][0] - samp[i - 1][0], dy = samp[i][1] - samp[i - 1][1], d = Math.hypot(dx, dy); acc += d; if (acc > 70) { acc = 0; const a = Math.atan2(dy, dx); steps.push([samp[i][0] + Math.cos(a + Math.PI / 2) * 17 * side, samp[i][1] + Math.sin(a + Math.PI / 2) * 17 * side, a, side]); side = -side; } }
  const res = { pts, steps }; cache.set(k, res); return res; }
function foot(ctx, x, y, a, side) { ctx.save(); ctx.translate(x, y); ctx.rotate(a + Math.PI / 2); const sole = (ox, oy, rx, ry) => { ctx.beginPath(); ctx.ellipse(ox, oy, rx, ry, 0, 0, 7); }; [[0, -16, 15, 24], [side * 1, 22, 13, 14]].forEach(s => { sole(s[0] + 3, s[1] + 3, s[2] + 1, s[3] + 1); ctx.fillStyle = 'rgba(235,242,252,0.75)'; ctx.fill(); sole(s[0], s[1], s[2], s[3]); const g = ctx.createLinearGradient(-s[2], s[1] - s[3], s[2], s[1] + s[3]); g.addColorStop(0, 'rgba(25,45,85,0.8)'); g.addColorStop(1, 'rgba(70,100,150,0.45)'); ctx.fillStyle = g; ctx.fill(); }); ctx.restore(); }
S.footprints = function (ctx, sc, t, B, film, o) {
  if (!plate(ctx, 'snow_topdown_bluehour')) snowSurface(ctx, 'blue', 5);
  const names = sc.places; const route = routePath('fp' + sc.idx, Math.max(1, names.length - 1));
  const drawP = seg(t, .3 * B, (sc.beats - 1.6) * B); const nShow = Math.floor(route.steps.length * drawP);
  route.steps.slice(0, nShow).forEach(s => foot(ctx, s[0], s[1], s[2], s[3]));
  // place names pressed into snow beside the route
  route.pts.forEach((p, i) => { if (i === 0 && !names[0]) return; const nm = names[i]; if (!nm) return; const reached = i === 0 ? 1 : seg(drawP, (i - .15) / (route.pts.length - 1), i / (route.pts.length - 1)); if (reached <= 0) return; ctx.save(); ctx.globalAlpha = reached; const last = i === route.pts.length - 1; const sz = last ? 92 : 68; ctx.font = F.hand(sz); ctx.textAlign = 'left'; const px = i === 0 ? 170 : p[0] + (last ? -40 : 60), py = i === 0 ? 1850 : p[1] + (last ? 210 : 24); pressed(ctx, nm, Math.min(px, W - ctx.measureText(nm).width - 40), py, sz); ctx.restore(); });
  const end = route.pts[route.pts.length - 1]; const bp = E.back(seg(drawP, .92, 1) || 0) * (drawP >= .92 ? 1 : 0);
  if (bp > 0) { ctx.save(); ctx.globalAlpha = clamp(bp); balloon(ctx, end[0] + 30, end[1] - 70, 140 * (.8 + .2 * clamp(bp)), 'pressed', t, { sparkle: true }); ctx.restore(); }
  ctx.font = F.hand(96); ctx.textAlign = 'left'; pressed(ctx, sc.dayLabel, 80, 200, 96, 'rgba(26,48,90,0.95)');
  if (sc.small) { ctx.globalAlpha = seg(t, 1 * B, 2 * B); const f = fit(ctx, sc.small, F.serif, 600, 2, 54, 40); ctx.font = F.serif(f.size); ctx.fillStyle = C.ink; f.lines.forEach((l, i) => ctx.fillText(l, 84, 280 + i * f.size * 1.1)); ctx.globalAlpha = 1; }
  sparkle(ctx, t, 'fps', 50);
};
/* 2. The list — written in window frost, wiped when done */
S.list = function (ctx, sc, t, B, film, o) {
  ctx.fillStyle = gradV(ctx, 0, H, [[0, '#2A4166'], [1, '#536E92']]); ctx.fillRect(0, 0, W, H);
  bokeh(ctx, t, 'lb', 10, 'rgba(255,190,110,A)', 10, 26, [0, 1300, W, 600]);
  const fx = scratch('frost', ctx); fx.drawImage(frostCanvas('list', 'full', .62), 0, 0, W, H);
  const q = sc.quests, n = q.length; const top = 560, gap = Math.min(220, 1100 / n);
  const items = q.map((it, i) => ({ it, ff: fit(ctx, it.text, F.hand, 760, 2, 82, 54), y: top + i * gap, wp: seg(t, (1 + i * 1.5) * B, (2 + i * 1.5) * B), dp: it.done ? seg(t, (2 + i * 1.5) * B, (2.6 + i * 1.5) * B) : 0 }));
  items.forEach(m => { if (m.dp > 0) { fx.save(); fx.globalCompositeOperation = 'destination-out'; fx.filter = 'blur(10px)'; fx.fillStyle = 'rgba(0,0,0,0.5)'; blobPath(fx, 170 + 380 * m.dp, m.y - m.ff.size * .32, 400 * m.dp + 40, m.ff.size * .55 * m.ff.lines.length, 'w' + m.y, .12); fx.fill(); fx.restore(); }
    revealText(fx, m.ff, F.hand, 210, m.y, m.ff.size * 1.05, 'left', m.wp, (c, l, x, y) => fingerCut(c, l, x, y, m.ff.size)); });
  blit(ctx, fx.canvas);
  balloon(ctx, W / 2, 300, 95, 'mark', t, { col: 'rgba(255,255,255,0.85)', flame: true });
  items.forEach(m => { revealText(ctx, m.ff, F.hand, 210, m.y, m.ff.size * 1.05, 'left', m.wp, (c, l, x, y) => fingerInk(c, l, x, y, m.ff.size, 'rgba(14,28,56,0.7)'));
    const cx = 130, cy = m.y - m.ff.size * .3; ctx.save(); ctx.strokeStyle = 'rgba(14,28,56,0.55)'; ctx.lineWidth = 5; ctx.globalAlpha = m.wp; ctx.beginPath(); ctx.arc(cx, cy, 28, 0, 7); ctx.stroke(); if (m.dp > 0) { ctx.globalAlpha = 1; ctx.strokeStyle = C.amber; ctx.lineWidth = 9; ctx.lineCap = 'round'; ctx.shadowColor = C.amber; ctx.shadowBlur = 14; ctx.beginPath(); const a = clamp(m.dp * 2), b2 = clamp(m.dp * 2 - 1); ctx.moveTo(cx - 14, cy); ctx.lineTo(cx - 14 + 10 * a, cy + 12 * a); if (b2 > 0) ctx.lineTo(cx - 4 + 26 * b2, cy + 12 - 30 * b2); ctx.stroke(); } ctx.restore(); });
};
/* 4. Frozen photo — 1 photo (03 single version) */
S.frozen = function (ctx, sc, t, B, film, o) {
  if (!plate(ctx, 'snow_sunlit')) snowSurface(ctx, 'sun', 3);
  const p = sc.photos[0]; const ar = aspectOf(p.img); const w = ar > 1 ? 840 : 640, h = Math.min(1000, w / ar); const x = (W - w) / 2, y = 330 + (1000 - h) / 2;
  ctx.save(); ctx.shadowColor = 'rgba(40,60,100,0.35)'; ctx.shadowBlur = 40; ctx.shadowOffsetY = 18; ctx.fillStyle = '#F8F8F5'; ctx.fillRect(x - 16, y - 16, w + 32, h + 32); ctx.restore();
  const push = o.reduce ? 1 : 1 + .04 * seg(t, 3 * B, sc.beats * B);
  ctx.save(); ctx.beginPath(); ctx.rect(x, y, w, h); ctx.clip(); cover(ctx, img(p.img), x, y, w, h, push); ctx.restore();
  const crackAt = 3 * B; const frost = seg(t, 0, 2.2 * B);
  iceSlab(ctx, p.img, x, y, w, h, t, { seed: 'fz' + sc.idx, crack: seg(t, 2.2 * B, crackAt), shatter: seg(t, crackAt, crackAt + 1.1 * B), frost, reduce: o.reduce });
  if (t < crackAt && !o.reduce) { ctx.save(); ctx.beginPath(); ctx.rect(x, y, w, h); ctx.clip(); ctx.translate(x, y); ctx.scale(w / W, h / H); frostGrow(ctx, 'fzg' + sc.idx, 'border', frost, .9); ctx.restore(); }
  if (t > crackAt) shardsOnSnow(ctx, 'fs' + sc.idx, x, y + h + 10, w, (t - crackAt) / B, t);
  const lab = capOrTime(p); ctx.save(); ctx.globalAlpha = seg(t, crackAt, crackAt + B); labelStrip(ctx, x - 16, y + h + 50, w + 32, lab, !p.caption); ctx.restore();
  if (sc.line) lineBand(ctx, sc.line, seg(t, crackAt + .5 * B, crackAt + 1.5 * B), 'snow', y + h + 170);
};
/* pair / frozen reveal — 2 photos (03) */
S.pair = function (ctx, sc, t, B, film, o) {
  if (!plate(ctx, 'snow_sunlit')) snowSurface(ctx, 'sun', 4);
  const w = 440, h = 760, y = 520, xs = [80, 560];
  const crackAt = 3.5 * B;
  sc.photos.forEach((p, i) => { const x = xs[i]; const inp = E.out(seg(t, i * .5 * B, (i * .5 + 1) * B)); ctx.save(); ctx.globalAlpha = inp; ctx.translate(0, (1 - inp) * 40);
    ctx.save(); ctx.shadowColor = 'rgba(40,60,100,0.3)'; ctx.shadowBlur = 30; ctx.shadowOffsetY = 14; ctx.fillStyle = '#F8F8F5'; ctx.fillRect(x - 14, y - 14, w + 28, h + 28); ctx.restore();
    cover(ctx, img(p.img), x, y, w, h);
    if (i === sc.frozenIdx) { iceSlab(ctx, p.img, x - 14, y - 14, w + 28, h + 28, t, { seed: 'pr' + sc.idx, crack: seg(t, 1.5 * B, crackAt), shatter: seg(t, crackAt, crackAt + 1.1 * B), reduce: o.reduce, ix: .5, iy: .5 }); if (t > crackAt) shardsOnSnow(ctx, 'ps' + sc.idx, x, y + h + 20, w, (t - crackAt) / B, t); }
    ctx.restore();
    ctx.save(); ctx.globalAlpha = i === sc.frozenIdx ? seg(t, crackAt, crackAt + B) : seg(t, B, 2 * B); labelStrip(ctx, x - 14, y + h + 60, w + 28, capOrTime(p), !p.caption); ctx.restore(); });
  if (sc.line) lineBand(ctx, sc.line, seg(t, crackAt + .6 * B, crackAt + 1.6 * B), 'snow', 1500);
};
/* 5. Hero — ice frame forms with powder burst (02) + under-the-ice reveal */
S.hero = function (ctx, sc, t, B, film, o) {
  if (!plate(ctx, 'ice_blue_haze')) { ctx.fillStyle = gradV(ctx, 0, H, [[0, '#7C93B3'], [.5, '#A3B7CF'], [1, '#8EA4C2']]); ctx.fillRect(0, 0, W, H); }
  snowfall(ctx, t + 11, { seed: 'hero', density: .7, crystals: 0, speed: o.reduce ? .5 : 1, bokeh: false });
  const p = sc.photos[0]; const ar = aspectOf(p.img); const w = ar >= 1 ? 820 : 740, h = Math.min(980, w / Math.max(ar, .72)); const x = (W - w) / 2, y = 1010 - h - 0 + (980 - h) / 2 - 20 + 20;
  const yy = 140 + (1000 - h) / 2 + 100; const burst = 2 * B;
  const push = o.reduce ? 1 : 1 + .06 * seg(t, burst, sc.beats * B);
  ctx.save(); ctx.beginPath(); ctx.rect(x, yy, w, h); ctx.clip(); cover(ctx, img(p.img), x, yy, w, h, push); ctx.restore();
  iceSlab(ctx, p.img, x, yy, w, h, t, { seed: 'he' + sc.idx, crack: seg(t, .6 * B, burst), shatter: seg(t, burst, burst + B), reduce: o.reduce });
  iceFrame(ctx, x, yy, w, h, 30, seg(t, burst - .2 * B, burst + .6 * B), 'hf' + sc.idx);
  if (!o.reduce) powder(ctx, 'pw' + sc.idx, seg(t, burst, burst + 1.6 * B), rectPerim(x - 30, yy - 30, w + 60, h + 60), 260, 300);
  snowfall(ctx, t + 4, { seed: 'herofg', density: 0, crystals: 4, speed: o.reduce ? .4 : .8 });
  const ty = yy + h + 150; ctx.save(); ctx.globalAlpha = seg(t, burst + .5 * B, burst + 1.5 * B); const title = p.caption || sc.title || p.time; const f = fit(ctx, title.toUpperCase(), F.caps, 900, 2, 64, 44); ctx.font = F.caps(f.size); ctx.textAlign = 'center'; ctx.fillStyle = '#FFFFFF'; ctx.shadowColor = 'rgba(20,35,70,0.55)'; ctx.shadowBlur = 16; if ('letterSpacing' in ctx) ctx.letterSpacing = f.size * .14 + 'px'; f.lines.forEach((l, i) => ctx.fillText(l, W / 2, ty + i * f.size * 1.25));
  if ('letterSpacing' in ctx) ctx.letterSpacing = '6px'; ctx.font = F.mono(28); ctx.globalAlpha *= .85; ctx.fillText(sc.counter, W / 2, ty + (f.lines.length - 1) * f.size * 1.25 + 80); if ('letterSpacing' in ctx) ctx.letterSpacing = '0px'; ctx.restore();
  if (sc.line) lineBand(ctx, sc.line, seg(t, burst + 1.2 * B, burst + 2.2 * B), 'blue', ty + 200);
};
/* 6. Scattered on snow (07) */
const SCAT = { 4: [[300, 560, -.06], [770, 600, .05], [310, 1130, .04], [770, 1160, -.05]], 5: [[290, 470, -.06], [770, 520, .05], [300, 990, .04], [780, 1030, -.04], [530, 1500, .03]], 6: [[300, 420, -.06], [775, 450, .05], [290, 900, .04], [780, 930, -.04], [300, 1380, -.03], [780, 1400, .05]] };
S.scattered = function (ctx, sc, t, B, film, o) {
  if (!plate(ctx, 'snow_fresh_topdown')) snowSurface(ctx, 'day', 2);
  sparkle(ctx, t, 'scs', 70);
  const n = sc.photos.length, L = SCAT[n] || SCAT[6]; const w = n >= 5 ? 440 : 470;
  sc.photos.forEach((p, i) => { const t0 = (1 + i) * B * (sc.step || 1); const lt = t - t0 + .4 * B; if (lt < 0) return; const land = E.out(clamp(lt / (.45 * B))); const [cx, cy, r] = L[i];
    print(ctx, p.img, cx, cy - (1 - land) * 60, w, r * (o.reduce ? 1 : (1 + (1 - land) * 2)), { scale: 1 + (1 - land) * .18, alpha: land, caption: capOrTime(p), capSize: 54, shadow: 10 + 22 * (1 - land) + 8, flakes: o.reduce ? null : lt, seed: 'sc' + sc.idx + i });
    if (!o.reduce) powder(ctx, 'scp' + sc.idx + i, clamp((lt - .35 * B) / (1.2 * B)), rectPerim(cx - w / 2, cy - w / 2, w, w * 1.15), 70, 140); });
  if (sc.line) lineBand(ctx, sc.line, seg(t, (n + 1) * B * (sc.step || 1), (n + 2) * B * (sc.step || 1)), 'snow', 1760);
};
/* 7a. Icicle line (08) — pan along a line of pegged prints */
function icicles(ctx, T, seed, off) { const n = 18; for (let i = 0; i < n; i++) { const x = ((((i + .2 + rnd(seed, i) * .6) * (W + 200) / n - off * .6) % (W + 200)) + (W + 200)) % (W + 200) - 100; const len = 160 + rnd(seed, i, 'l') * 480, w = 26 + rnd(seed, i, 'w') * 36; const g = ctx.createLinearGradient(x - w / 2, 0, x + w / 2, 0); g.addColorStop(0, 'rgba(210,228,245,0.75)'); g.addColorStop(.35, 'rgba(255,255,255,0.95)'); g.addColorStop(.6, 'rgba(170,198,226,0.6)'); g.addColorStop(1, 'rgba(235,245,255,0.85)'); ctx.fillStyle = g; ctx.beginPath(); ctx.moveTo(x - w / 2, 40); ctx.bezierCurveTo(x - w * .4, len * .45, x - w * .12, len * .8, x + (rnd(seed, i, 'k') - .5) * 6, len); ctx.bezierCurveTo(x + w * .12, len * .8, x + w * .4, len * .45, x + w / 2, 40); ctx.fill(); ctx.strokeStyle = 'rgba(110,145,185,0.55)'; ctx.lineWidth = 2.5; ctx.stroke(); ctx.strokeStyle = 'rgba(255,255,255,0.9)'; ctx.lineWidth = 3; ctx.beginPath(); ctx.moveTo(x - w * .15, 60); ctx.quadraticCurveTo(x - w * .08, len * .5, x, len * .9); ctx.stroke();
    // drops
    const per = 2.2 + rnd(seed, i, 'per') * 3, ph = (T + rnd(seed, i, 'ph') * per) % per; if (ph < 1.2) { const dy = len + 4 + 900 * ph * ph * .5; ctx.fillStyle = `rgba(235,245,255,${clamp(1 - ph / 1.2) * .9})`; ctx.beginPath(); ctx.ellipse(x, dy, 6, 10, 0, 0, 7); ctx.fill(); } }
  ctx.fillStyle = gradV(ctx, 0, 60, [[0, 'rgba(240,247,255,0.95)'], [1, 'rgba(210,228,245,0.9)']]); ctx.fillRect(0, 0, W, 60); sparkle(ctx, T, seed + 'sp', 22, [0, 30, W, 600]); }
S.icicle = function (ctx, sc, t, B, film, o) {
  if (!plate(ctx, 'icicle_row')) bokehSnowBg(ctx, t, 'ic', true);
  snowfall(ctx, t + 20, { seed: 'ics', density: .4, bokeh: false });
  const n = sc.photos.length, pw = 500, gap = 60, lineY = 860; const total = n * (pw + gap) + 160; const travel = Math.max(0, total - W);
  const off = o.reduce ? travel * clamp(Math.floor(t / (sc.beats * B / 3)) / 2) : travel * E.sine(seg(t, .5 * B, (sc.beats - 1) * B));
  ctx.save(); ctx.translate(-off, 0);
  ctx.strokeStyle = '#8B6B4A'; ctx.lineWidth = 5; ctx.beginPath(); ctx.moveTo(-200, lineY - 20); for (let i = 0; i <= n; i++) { const x = 80 + i * (pw + gap) - gap / 2; ctx.quadraticCurveTo(x - (pw + gap) / 2, lineY + 26, x, lineY); } ctx.lineTo(total + 400, lineY - 10); ctx.stroke();
  sc.photos.forEach((p, i) => { const cx = 80 + pw / 2 + i * (pw + gap); const sway = o.reduce ? 0 : Math.sin(t * 1.4 + i) * .02; const ap = seg(t, i * .5 * B, (i * .5 + .8) * B); ctx.save(); ctx.translate(cx, lineY + 10); ctx.rotate(sway + (rnd('icr', sc.idx, i) - .5) * .06); ctx.globalAlpha = ap; print(ctx, p.img, 0, 300, pw, 0, { caption: capOrTime(p), capSize: 56, shadow: 20 });
    ctx.fillStyle = '#A88560'; rr(ctx, -16, -60, 32, 110, 5); ctx.fill(); ctx.fillStyle = 'rgba(0,0,0,0.2)'; ctx.fillRect(-2, -55, 4, 100); ctx.restore(); });
  ctx.restore();
  icicles(ctx, t, 'ice' + sc.idx, off);
  if (sc.line) lineBand(ctx, sc.line, seg(t, 1.5 * B, 2.5 * B), 'blue', 1640);
};
/* 7b. Film strip (01) */
S.strip = function (ctx, sc, t, B, film, o) {
  if (!plate(ctx, 'ice_blue_haze')) bokehSnowBg(ctx, t, 'fsb', false);
  snowfall(ctx, t + 30, { seed: 'fsn', density: .6, bokeh: true });
  const n = sc.photos.length, fw = 560, fh = 420, sw = 700, pitch = fh + 50; const len = n * pitch + 200;
  const ang = -1.32; // ~ -75deg: runs bottom-left to top-right
  const prog = o.reduce ? .5 : E.sine(seg(t, 0, sc.beats * B)); const slide = lerp(len * .5 + 400, -len * .5 - 100 + Math.min(0, 0), prog) * .55;
  ctx.save(); ctx.translate(W / 2, H / 2); ctx.rotate(0.26); ctx.translate(0, slide - len / 2 + 300);
  ctx.save(); ctx.shadowColor = 'rgba(20,40,70,0.4)'; ctx.shadowBlur = 40; ctx.fillStyle = 'rgba(28,34,44,0.93)'; ctx.fillRect(-sw / 2, -100, sw, len); ctx.restore();
  ctx.fillStyle = 'rgba(235,240,248,0.85)'; for (let y = -80; y < len - 120; y += 44) { rr(ctx, -sw / 2 + 16, y, 30, 22, 5); ctx.fill(); rr(ctx, sw / 2 - 46, y, 30, 22, 5); ctx.fill(); }
  sc.photos.forEach((p, i) => { const y = i * pitch; cover(ctx, img(p.img), -fw / 2, y, fw, fh); ctx.fillStyle = 'rgba(200,220,240,0.12)'; ctx.fillRect(-fw / 2, y, fw, fh); ctx.fillStyle = 'rgba(230,220,180,0.55)'; for (let k = 0; k < 4; k++) ctx.fillRect(fw / 2 - 30 - k * 14, y + fh + 12, 8, 14); if (p.caption) { ctx.save(); ctx.translate(sw / 2 - 64, y + fh / 2); ctx.rotate(Math.PI / 2); ctx.font = F.marker(36); ctx.textAlign = 'center'; ctx.fillStyle = 'rgba(245,240,225,0.95)'; const f = fit(ctx, p.caption, F.marker, fh - 20, 1, 36, 24); ctx.font = F.marker(f.size); ctx.fillText(f.lines.join(' '), 0, 12); ctx.restore(); } });
  // frosted edges with growing crystals
  ctx.save(); ctx.beginPath(); ctx.rect(-sw / 2 - 40, -100, sw + 80, len); ctx.clip(); const fr = frostCanvas('strip', 'border', .5); const gp = .4 + .6 * seg(t, 0, sc.beats * B); ctx.globalAlpha = gp; for (let y = -100; y < len; y += 900) ctx.drawImage(fr, -sw / 2 - 60, y, sw + 120, 960); ctx.restore();
  ctx.restore();
  // light leak
  ctx.save(); ctx.globalCompositeOperation = 'screen'; const lg = ctx.createRadialGradient(980, 820, 200, 980, 820, 520); lg.addColorStop(0, 'rgba(255,200,140,0)'); lg.addColorStop(.85, 'rgba(255,210,150,0.10)'); lg.addColorStop(.92, 'rgba(180,220,255,0.12)'); lg.addColorStop(1, 'rgba(255,255,255,0)'); ctx.fillStyle = lg; ctx.fillRect(0, 0, W, H); ctx.restore();
  if (sc.line) lineBand(ctx, sc.line, seg(t, 1.5 * B, 2.5 * B), 'blue', 1720);
};
/* 8. Frosted window — multi (09) and note page */
const WIN = { 1: [[540, 640, 400, 330]], 2: [[540, 520, 380, 280], [540, 1150, 380, 280]], 3: [[300, 520, 230, 190], [780, 760, 230, 190], [320, 1180, 240, 190]], 4: [[290, 470, 230, 190], [790, 560, 230, 190], [290, 1100, 230, 190], [790, 1200, 230, 190]], 5: [[290, 420, 225, 180], [790, 480, 225, 180], [290, 960, 225, 180], [790, 1030, 225, 180], [520, 1500, 230, 180]], 6: [[285, 400, 220, 170], [795, 410, 220, 170], [285, 900, 220, 170], [795, 920, 220, 170], [285, 1400, 220, 170], [795, 1420, 220, 170]] };
S.window = function (ctx, sc, t, B, film, o) {
  const note = sc.type === 'note'; const n = sc.photos.length; const L = note ? [[540, 640, 430, 360]] : WIN[n];
  if (!plate(ctx, 'frosted_window')) { ctx.fillStyle = gradV(ctx, 0, H, [[0, '#3C5577'], [1, '#27395A']]); ctx.fillRect(0, 0, W, H); bokeh(ctx, t, 'wb', 12, 'rgba(255,196,120,A)', 8, 22, [0, 0, W, H]); }
  // photos behind the glass
  L.forEach((b, i) => { const p = sc.photos[i]; ctx.save(); blobPath(ctx, b[0], b[1], b[2] * 1.05, b[3] * 1.05, 'wp' + i); ctx.clip(); cover(ctx, img(p.img), b[0] - b[2] * 1.15, b[1] - b[3] * 1.15, b[2] * 2.3, b[3] * 2.3, o.reduce ? 1 : 1 + .03 * seg(t, 0, sc.beats * B)); ctx.restore(); });
  const fx = scratch('frost', ctx); fx.drawImage(frostCanvas('win', 'full', .7), 0, 0, W, H);
  const step = note ? 1 : (sc.step || 1.25);
  L.forEach((b, i) => { const t0 = (.6 + i * step) * B; const wp = E.out(seg(t, t0, t0 + .7 * B)); if (wp <= 0) return; fx.save(); fx.globalCompositeOperation = 'destination-out'; fx.filter = 'blur(6px)'; fx.beginPath(); blobPath(fx, b[0], b[1], b[2], b[3], 'wp' + i); fx.save(); fx.clip(); fx.fillStyle = '#000'; const sx = b[0] - b[2] * 1.1; fx.fillRect(sx, b[1] - b[3] * 1.2, b[2] * 2.2 * wp, b[3] * 2.4); fx.restore(); fx.restore();
    // drips under the patch
    for (let d = 0; d < 2; d++) { const dl = seg(t, t0 + .5 * B, t0 + 3 * B) * (60 + rnd('dr', i, d) * 160); const dx = b[0] + (d ? .55 : -.75) * b[2] + rnd('dx', i, d) * 30; fx.save(); fx.globalCompositeOperation = 'destination-out'; fx.strokeStyle = 'rgba(0,0,0,0.8)'; fx.lineWidth = 5 + rnd('dw', i, d) * 4; fx.lineCap = 'round'; fx.beginPath(); fx.moveTo(dx, b[1] + b[3] * .85); fx.lineTo(dx + 2, b[1] + b[3] * .85 + dl); fx.stroke(); fx.restore(); } });
  // words in the condensation
  const texts = []; if (note) { const ff = fit(ctx, sc.line, F.hand, 900, 3, 104, 64); texts.push({ ff, x: W / 2, y: 1220, lh: ff.size * 1.1, wp: seg(t, 1.6 * B, 1.6 * B + Math.max(2 * B, sc.line.length * .045)) }); }
  else L.forEach((b, i) => { const p = sc.photos[i]; if (!p.caption) return; const ff = fit(ctx, p.caption, F.hand, b[2] * 2.1, 2, 60, 44); texts.push({ ff, x: b[0], y: b[1] + b[3] + 95, lh: ff.size, wp: seg(t, (1.1 + i * step) * B, (1.9 + i * step) * B) }); });
  texts.forEach(m => revealText(fx, m.ff, F.hand, m.x, m.y, m.lh, 'center', m.wp, (c, l, x, y) => fingerCut(c, l, x, y, m.ff.size)));
  blit(ctx, fx.canvas);
  texts.forEach(m => revealText(ctx, m.ff, F.hand, m.x, m.y, m.lh, 'center', m.wp, (c, l, x, y) => fingerInk(c, l, x, y, m.ff.size, 'rgba(16,30,58,0.5)')));
  if (!note && sc.line) lineBand(ctx, sc.line, seg(t, 1.6 * B, 2.6 * B), 'blue', 1700);
  if (note) { ctx.save(); ctx.globalAlpha = seg(t, 1.2 * B, 2 * B) * .9; balloon(ctx, 930, 1700, 52, 'mark', t, { col: 'rgba(255,255,255,0.8)', flame: true }); ctx.restore(); }
};
S.note = S.window;
/* 9. Warm evening (10) */
const WARM = [[330, 640, -.12], [770, 520, .08], [740, 1010, -.07], [360, 1180, .1]];
S.warm = function (ctx, sc, t, B, film, o) {
  blueHourWindow(ctx, t, 'we' + sc.idx);
  snowfall(ctx, t + 40, { seed: 'wes', density: .55, bokeh: false, speed: .7 });
  const n = sc.photos.length; const dur = sc.beats * B;
  sc.photos.forEach((p, i) => { const L = WARM[i % 4]; const t0 = i * 1.2 * B; const lt = t - t0; if (lt < 0) return; const ar = aspectOf(p.img); const w = 420;
    const drift = o.reduce ? 0 : (lt * 22); const enter = E.out(clamp(lt / (1.2 * B))); const y = L[1] - (1 - enter) * 300 + drift; const rot = L[2] + (o.reduce ? 0 : Math.sin(lt * .6 + i) * .03);
    print(ctx, p.img, L[0], y, w, rot, { style: 'thin', ar: clamp(ar, .75, 1.4), alpha: enter, paper: '#EFE6D8', rim: 'rgba(255,180,100,0.5)', shadow: 30, shadowCol: 'rgba(0,0,0,0.5)', warm: 'rgba(255,170,90,0.08)' });
    if (p.caption) { ctx.save(); ctx.globalAlpha = enter; ctx.font = F.marker(46); ctx.fillStyle = C.cream; ctx.textAlign = 'center'; ctx.shadowColor = 'rgba(0,0,0,0.6)'; ctx.shadowBlur = 10; const f = fit(ctx, p.caption, F.marker, 440, 1, 46, 32); ctx.font = F.marker(f.size); ctx.fillText(f.lines[0], L[0], y + w / clamp(ar, .75, 1.4) / 2 + 70); ctx.restore(); } });
  mug(ctx, 540, 1860, t);
  flame(ctx, 70, 1330, 18, t, 2.2);
  if (sc.line) { ctx.save(); ctx.globalAlpha = seg(t, 1.5 * B, 2.5 * B); const f = fit(ctx, sc.line, F.serif, 900, 3, 70, 48); ctx.font = F.serif(f.size); ctx.fillStyle = C.cream; ctx.textAlign = 'center'; ctx.shadowColor = 'rgba(0,0,0,0.65)'; ctx.shadowBlur = 20; f.lines.forEach((l, i) => ctx.fillText(l, W / 2, 150 + i * f.size * 1.15)); ctx.restore(); }
};
/* 11. Finale — snowflake of prints (06) */
function flakeLayout(N) {
  const k = 'flake' + N; if (cache.has(k)) return cache.get(k);
  const per = Math.floor(N / 6); const stray = N - per * 6;
  // fill order inside one arm: spine nodes and side branches (unit: print size)
  const order = [[1, 0], [2, 0], [3, 0], [2.75, -.95], [2.75, .95], [4, 0], [3.85, -1.05], [3.85, 1.05], [5, 0], [1.95, -.92], [1.95, .92], [6, 0]];
  const arm = order.slice(0, Math.min(per, order.length)); const maxR = Math.max.apply(null, arm.map(a => Math.hypot(a[0] + .55, a[1] * .92))); const unit = Math.min(250, 515 / (maxR + .55));
  const items = []; for (let a = 0; a < 6; a++) { const ang = -Math.PI / 2 + a * Math.PI / 3; arm.forEach((q, j) => { const along = (q[0] + .55) * unit * 1.0, side = q[1] * unit * .92; const x = Math.cos(ang) * along - Math.sin(ang) * side, y = Math.sin(ang) * along + Math.cos(ang) * side; items.push({ x, y, rot: ang + Math.PI / 2 + (q[1] ? (q[1] > 0 ? .35 : -.35) : 0), size: unit * (q[1] ? .86 : (per <= 3 ? 1.08 : .98)), arm: a, j }); }); }
  
  const strays = []; for (let s = 0; s < stray; s++) { const L = [[150, 360, -.3], [930, 330, .25], [100, 1520, .3], [960, 1640, -.2], [930, 1130, .15]][s]; strays.push({ x: L[0], y: L[1], rot: L[2], size: 200 }); }
  const res = { items, strays, unit }; cache.set(k, res); return res;
}
S.finale = function (ctx, sc, t, B, film, o) {
  if (!plate(ctx, 'snow_bokeh_soft')) { ctx.fillStyle = gradV(ctx, 0, H, [[0, '#C3D3E3'], [.55, '#E3EBF3'], [.62, '#F4F7FA'], [1, '#FFFFFF']]); ctx.fillRect(0, 0, W, H); bokeh(ctx, t, 'fnb', 18, null, 30, 80, [0, 0, W, H]); }
  const all = sc.photos, L = flakeLayout(all.length); const cx = W / 2, cy = 900; const spin = o.reduce ? 0 : seg(t, 3 * B, sc.beats * B) * .12;
  ctx.save(); ctx.translate(cx, cy); ctx.rotate(spin);
  // center hexagon with glowing balloon
  const hp = E.out(seg(t, 2.5 * B, 4 * B)); const hr = L.unit * .62; ctx.save(); ctx.globalAlpha = hp; const hg = ctx.createRadialGradient(0, 0, 0, 0, 0, hr * 2.2); hg.addColorStop(0, 'rgba(255,240,215,0.9)'); hg.addColorStop(1, 'rgba(255,240,215,0)'); ctx.fillStyle = hg; ctx.beginPath(); ctx.arc(0, 0, hr * 2.2, 0, 7); ctx.fill(); ctx.beginPath(); for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3 + Math.PI / 6; ctx.lineTo(Math.cos(a) * hr, Math.sin(a) * hr); } ctx.closePath(); ctx.fillStyle = 'rgba(210,228,245,0.85)'; ctx.fill(); ctx.strokeStyle = 'rgba(255,255,255,0.95)'; ctx.lineWidth = 5; ctx.stroke(); ctx.rotate(-spin); balloon(ctx, 0, -hr * .08, hr * .55, 'glass', t, { glow: 1.4 }); ctx.restore();
  const flyDur = 3 * B;
  L.items.forEach((it, i) => { const p = all[i]; const d0 = (i / L.items.length) * flyDur * .7; const fp = E.out(seg(t, d0, d0 + 1.1 * B)); if (fp <= 0) return; const sx = (rnd('fx', i) - .5) * 2600, sy = (rnd('fy', i) - .5) * 3400; const x = lerp(sx, it.x, fp), y = lerp(sy, it.y, fp); print(ctx, p.img, x, y, it.size, lerp(rnd('fr', i) * 3 - 1.5, it.rot, fp), { shadow: 12, alpha: fp }); });
  ctx.restore();
  L.strays.forEach((s, j) => { const p = all[L.items.length + j]; const d0 = (j * .3) * B; const fp = E.out(seg(t, d0, d0 + 1.6 * B)); const dr = o.reduce ? 0 : t * 14; print(ctx, p.img, s.x + (1 - fp) * (s.x < W / 2 ? -500 : 500), s.y + dr, s.size, s.rot + (o.reduce ? 0 : Math.sin(t * .5 + j) * .05), { shadow: 30, alpha: fp }); });
  snowfall(ctx, t + 50, { seed: 'fin', density: .4 + 1.0 * seg(t, 5 * B, 8 * B), crystals: 0, speed: o.reduce ? .5 : 1 });
};
/* 12. Ending — name and dates pressed into snow, counts, signature */
S.ending = function (ctx, sc, t, B, film, o) {
  if (!plate(ctx, 'snow_topdown_bluehour')) snowSurface(ctx, 'blue', 9);
  sparkle(ctx, t, 'ens', 60);
  const bp = seg(t, 0, 1.2 * B); ctx.save(); ctx.globalAlpha = bp; balloon(ctx, W / 2, 470, 130, 'pressed', t, { sparkle: true }); ctx.restore();
  const ff = fit(ctx, film.name, F.hand, 900, 3, 140, 84); ctx.font = F.hand(ff.size); ctx.textAlign = 'left'; const y0 = 880; const np = seg(t, .6 * B, 2.6 * B);
  revealText(ctx, ff, F.hand, W / 2, y0, ff.size * 1.05, 'center', np, (c, l, x, y) => pressed(c, l, x, y, ff.size, 'rgba(26,48,90,0.95)'));
  const yd = y0 + (ff.lines.length - 1) * ff.size * 1.05 + 120; ctx.save(); ctx.globalAlpha = seg(t, 2.4 * B, 3.2 * B); ctx.font = F.hand(64); ctx.textAlign = 'center'; pressed(ctx, film.dateLabel, W / 2, yd, 64, 'rgba(30,55,100,0.9)'); ctx.restore();
  ctx.save(); ctx.globalAlpha = seg(t, 3.2 * B, 4.2 * B); ctx.font = F.mono(34); ctx.textAlign = 'center'; ctx.fillStyle = 'rgba(20,38,72,0.92)'; ctx.shadowColor = 'rgba(255,255,255,0.6)'; ctx.shadowBlur = 8; ctx.fillText(film.countsLabel, W / 2, yd + 130); ctx.restore();
  ctx.save(); ctx.globalAlpha = seg(t, 4.2 * B, 5.2 * B); ctx.fillStyle = 'rgba(14,26,52,0.35)'; ctx.fillRect(0, 1640, W, 280); balloon(ctx, W / 2 - 150, 1752, 28, 'mark', t, { col: C.cream, flame: true }); ctx.font = F.serifUp(56); ctx.fillStyle = C.cream; ctx.textAlign = 'left'; ctx.fillText('Storyni', W / 2 - 108, 1772); ctx.font = F.serif(38); ctx.textAlign = 'center'; ctx.fillText(film.signature, W / 2, 1838); ctx.restore();
  snowfall(ctx, t + 60, { seed: 'end', density: .25 * (1 - seg(t, 4 * B, sc.beats * B) * .7), crystals: 2, speed: .6, bokeh: false });
};
/* line band used by snow scenes: soft band for ≥4.5:1 contrast */
function lineBand(ctx, line, a, kind, y) {
  if (a <= 0) return; ctx.save(); ctx.globalAlpha = a; const f = fit(ctx, line, F.serif, 900, 3, 62, 44); const h = f.lines.length * f.size * 1.2 + 70; const top = Math.min(y - 40, H - h - 60);
  const g = ctx.createLinearGradient(0, top, 0, top + h); const c = kind === 'snow' ? '240,245,250' : '20,34,62'; g.addColorStop(0, `rgba(${c},0)`); g.addColorStop(.25, `rgba(${c},${kind === 'snow' ? .82 : .55})`); g.addColorStop(.75, `rgba(${c},${kind === 'snow' ? .82 : .55})`); g.addColorStop(1, `rgba(${c},0)`); ctx.fillStyle = g; ctx.fillRect(0, top - 30, W, h + 60);
  ctx.font = F.serif(f.size); ctx.textAlign = 'center'; ctx.fillStyle = kind === 'snow' ? C.ink : C.cream; f.lines.forEach((l, i) => ctx.fillText(l, W / 2, top + 50 + f.size * .8 + i * f.size * 1.2)); ctx.restore();
}

/* ======================================================================
 *  PLATE SCENES — the reference frames as clean backgrounds, photos in their slots.
 *  Fallback: the procedural versions above when a plate is not loaded.
 * ==================================================================== */
const SLOTS = {"trail": [[7.0, 1940.199951171875], [63.29999923706055, 1806.5999755859375], [126.5999984741211, 1651.9000244140625], [189.8000030517578, 1483.0999755859375], [246.10000610351562, 1342.5], [302.29998779296875, 1201.9000244140625], [351.6000061035156, 1075.300048828125], [400.79998779296875, 976.9000244140625], [450.0, 892.5], [520.2999877929688, 801.0999755859375], [590.5999755859375, 730.7999877929688], [660.9000244140625, 667.5], [731.2000122070312, 614.0999755859375]], "hero": [[261.6000061035156, 608.4000244140625], [819.7999877929688, 608.4000244140625], [819.7999877929688, 1310.199951171875], [261.6000061035156, 1310.199951171875]], "pair": [[[87.19999694824219, 538.0999755859375], [521.7000122070312, 538.0999755859375], [521.7000122070312, 1350.9000244140625], [87.19999694824219, 1350.9000244140625]], [[554.0999755859375, 532.5], [1002.7000122070312, 532.5], [1002.7000122070312, 1358.0], [554.0999755859375, 1358.0]]], "pairStrips": [[[87.19999694824219, 1403.0], [520.2999877929688, 1403.0], [520.2999877929688, 1456.4000244140625], [87.19999694824219, 1456.4000244140625]], [[559.7000122070312, 1403.0], [994.2000122070312, 1403.0], [994.2000122070312, 1456.4000244140625], [559.7000122070312, 1456.4000244140625]]], "icicle": [[[0.0, 819.4000244140625], [171.60000610351562, 840.5], [154.6999969482422, 1134.4000244140625], [0.0, 1117.5]], [[187.0, 875.5999755859375], [421.8999938964844, 898.0999755859375], [412.0, 1170.9000244140625], [177.1999969482422, 1154.0999755859375]], [[451.3999938964844, 906.5999755859375], [672.2000122070312, 906.5999755859375], [675.0, 1176.5999755859375], [452.79998779296875, 1176.5999755859375]], [[696.0999755859375, 889.7000122070312], [922.5, 875.5999755859375], [930.9000244140625, 1159.699951171875], [717.2000122070312, 1165.300048828125]], [[933.7999877929688, 836.2000122070312], [1080.0, 825.0], [1080.0, 1117.5], [954.7999877929688, 1128.800048828125]]], "window": [[302.34375, 445.3125, 180.0, 151.875, -6], [787.5, 449.53125, 180.0, 151.875, 6], [309.375, 945.9375, 180.0, 165.9375, -4], [787.5, 943.125, 194.0625, 165.9375, -6], [295.3125, 1466.25, 180.0, 171.5625, 0], [787.5, 1476.09375, 187.03125, 168.75, 4]], "strip": [[[670.2000122070312, 63.400001525878906], [990.7000122070312, 149.3000030517578], [904.7999877929688, 469.8999938964844], [584.2999877929688, 384.0]], [[561.5, 417.70001220703125], [882.0999755859375, 503.5], [796.2000122070312, 824.0999755859375], [475.6000061035156, 738.2000122070312]], [[452.8999938964844, 771.9000244140625], [773.5, 857.7999877929688], [687.5999755859375, 1178.300048828125], [367.0, 1092.5]], [[344.29998779296875, 1126.0999755859375], [664.7999877929688, 1212.0], [578.9000244140625, 1532.5999755859375], [258.3999938964844, 1446.699951171875]], [[235.60000610351562, 1480.4000244140625], [556.2000122070312, 1566.300048828125], [470.29998779296875, 1886.800048828125], [149.6999969482422, 1800.9000244140625]]]};
const S0 = Object.assign({}, S);
const has = n => !!PLATES[n];
const full = (ctx, n) => ctx.drawImage(PLATES[n], 0, 0, W, H);
function quad(q) { const cx = (q[0][0] + q[1][0] + q[2][0] + q[3][0]) / 4, cy = (q[0][1] + q[1][1] + q[2][1] + q[3][1]) / 4; return { cx, cy, a: Math.atan2(q[1][1] - q[0][1], q[1][0] - q[0][0]), w: Math.hypot(q[1][0] - q[0][0], q[1][1] - q[0][1]), h: Math.hypot(q[3][0] - q[0][0], q[3][1] - q[0][1]) }; }
function polyClip(ctx, q, grow = 0) { const Q = quad(q); ctx.beginPath(); q.forEach((p, i) => { const x = p[0] + Math.sign(p[0] - Q.cx) * grow, y = p[1] + Math.sign(p[1] - Q.cy) * grow; i ? ctx.lineTo(x, y) : ctx.moveTo(x, y); }); ctx.closePath(); }
function inQuad(ctx, key, q, zoom = 1, alpha = 1, fill) { const Q = quad(q); ctx.save(); polyClip(ctx, q, 3); ctx.clip(); ctx.translate(Q.cx, Q.cy); ctx.rotate(Q.a); if (fill) { ctx.fillStyle = fill; ctx.fillRect(-Q.w / 2 - 6, -Q.h / 2 - 6, Q.w + 12, Q.h + 12); } ctx.globalAlpha *= alpha; if (key) cover(ctx, img(key), -Q.w / 2 - 6, -Q.h / 2 - 6, Q.w + 12, Q.h + 12, zoom); ctx.restore(); return Q; }
function trailPts(p) { const T = SLOTS.trail; const L = []; let tot = 0; for (let i = 1; i < T.length; i++) { const d = Math.hypot(T[i][0] - T[i - 1][0], T[i][1] - T[i - 1][1]); L.push(d); tot += d; } let rem = tot * p; const out = [T[0]]; for (let i = 1; i < T.length; i++) { if (rem >= L[i - 1]) { out.push(T[i]); rem -= L[i - 1]; } else { const f = rem / L[i - 1]; out.push([lerp(T[i - 1][0], T[i][0], f), lerp(T[i - 1][1], T[i][1], f)]); break; } } return out; }
function pressedBlock(ctx, text, x, y, maxW, size, minSize, maxLines, align, p = 1, ink) { const f = fit(ctx, text, F.hand, maxW, maxLines, size, minSize); ctx.font = F.hand(f.size); ctx.textAlign = 'left'; revealText(ctx, f, F.hand, x, y, f.size * 1.05, align, p, (c, l, xx, yy) => pressed(c, l, xx, yy, f.size, ink || 'rgba(26,48,90,0.95)')); return f; }

/* opening on frame 04 */
S.opening = function (ctx, sc, t, B, film, o) {
  if (!has('p04')) return S0.opening(ctx, sc, t, B, film, o);
  const push = o.reduce ? 1 : 1 + .03 * seg(t, 0, sc.beats * B); ctx.save(); ctx.translate(W / 2, H / 2); ctx.scale(push, push); ctx.translate(-W / 2, -H / 2); full(ctx, 'p04'); ctx.restore();
  const fl = .55 + .25 * Math.sin(t * 9) + .2 * Math.sin(t * 23); const g = ctx.createRadialGradient(540, 955, 0, 540, 955, 120); g.addColorStop(0, `rgba(255,190,110,${.35 * fl})`); g.addColorStop(1, 'rgba(255,170,80,0)'); ctx.fillStyle = g; ctx.fillRect(400, 820, 280, 280);
  snowfall(ctx, t + 3, { seed: 'op', density: .55, bokeh: false, speed: o.reduce ? .5 : 1 });
  const ff = fit(ctx, film.name, F.hand, 880, 3, 200, 96); const lh = ff.size * 1.0; const y0 = 1420 - (ff.lines.length - 1) * lh / 2 + ff.size * .3;
  revealText(ctx, ff, F.hand, W / 2, y0, lh, 'center', seg(t, 1.5 * B, 4.5 * B), (c, l, x, y) => fingerInk(c, l, x, y, ff.size, 'rgba(16,30,60,0.78)'));
  ctx.save(); ctx.globalAlpha = seg(t, 4.5 * B, 5.5 * B); ctx.font = F.serif(66); ctx.textAlign = 'center'; ctx.fillStyle = C.cream; ctx.shadowColor = 'rgba(10,20,40,0.6)'; ctx.shadowBlur = 16; ctx.fillText(film.dateLabel, W / 2, Math.max(1690, y0 + (ff.lines.length - 1) * lh + 150)); ctx.restore();
};
/* day transitions on frame 05 */
function dayBase(ctx, sc, t, B, o, reveal) {
  const push = o.reduce ? 1 : 1 + .025 * seg(t, 0, sc.beats * B); ctx.save(); ctx.translate(W / 2, H / 2); ctx.scale(push, push); ctx.translate(-W / 2, -H / 2);
  if (reveal == null || !has('p05_clean')) full(ctx, 'p05_trail');
  else { full(ctx, 'p05_clean'); const pts = trailPts(reveal); ctx.save(); ctx.beginPath(); pts.forEach((q, i) => i ? ctx.lineTo(q[0], q[1]) : ctx.moveTo(q[0], q[1])); ctx.lineWidth = 120; ctx.lineCap = 'round'; ctx.lineJoin = 'round'; ctx.strokeStyle = '#000'; const m = scratch('trail', ctx); m.beginPath(); pts.forEach((q, i) => i ? m.lineTo(q[0], q[1]) : m.moveTo(q[0], q[1])); m.lineWidth = 120; m.lineCap = 'round'; m.lineJoin = 'round'; m.stroke(); m.globalCompositeOperation = 'source-in'; m.drawImage(PLATES.p05_trail, 0, 0, W, H); blit(ctx, m.canvas); ctx.restore(); }
  ctx.restore(); sparkle(ctx, t, 'd5', 40);
}
S.snowday = function (ctx, sc, t, B, film, o) {
  if (!has('p05_trail')) return S0.snowday(ctx, sc, t, B, film, o);
  dayBase(ctx, sc, t, B, o, null);
  const isDay = /\d/.test(sc.big) && sc.small !== undefined && sc.small !== null || /\d/.test(sc.big);
  pressedBlock(ctx, sc.big, 98, 240, isDay ? 560 : 900, isDay ? 124 : 104, 64, 2, 'left', seg(t, .2 * B, 1.2 * B));
  if (sc.small) pressedBlock(ctx, sc.small, 600, 800, 440, 68, 44, 2, 'left', seg(t, 1.0 * B, 1.9 * B));
};
S.footprints = function (ctx, sc, t, B, film, o) {
  if (!has('p05_trail')) return S0.footprints(ctx, sc, t, B, film, o);
  const p = seg(t, .3 * B, (sc.beats - 1.2) * B); dayBase(ctx, sc, t, B, o, has('p05_clean') ? p : null);
  pressedBlock(ctx, sc.dayLabel, 98, 240, 600, 124, 70, 1, 'left', seg(t, 0, 1 * B));
  const names = sc.places.filter(Boolean); const first = sc.places[0];
  if (first) pressedBlock(ctx, first, 180, 1812, 600, 78, 48, 1, 'left', 1);
  const mids = names.slice(first ? 1 : 0, -1), last = names[names.length - 1];
  mids.forEach((nm, i) => { const f = (i + 1) / (mids.length + 1); const pts = trailPts(f * .9); const q = pts[pts.length - 1]; ctx.save(); ctx.globalAlpha = seg(p, f * .9 - .05, f * .9); pressedBlock(ctx, nm, q[0] + 70, q[1] + 20, 520, 62, 40, 1, 'left', 1); ctx.restore(); });
  if (last && last !== first) { ctx.save(); ctx.globalAlpha = seg(p, .85, 1); pressedBlock(ctx, last, 760, 790, 300, 80, 44, 2, 'left', 1); ctx.restore(); }
  if (sc.small) { ctx.save(); ctx.globalAlpha = seg(t, 1 * B, 2 * B); const f = fit(ctx, sc.small, F.serif, 560, 2, 56, 40); ctx.font = F.serif(f.size); ctx.fillStyle = C.ink; ctx.textAlign = 'left'; f.lines.forEach((l, i) => ctx.fillText(l, 104, 330 + i * f.size * 1.1)); ctx.restore(); }
};
/* hero on frame 02 */
S.hero = function (ctx, sc, t, B, film, o) {
  if (!has('p02')) return S0.hero(ctx, sc, t, B, film, o);
  const p = sc.photos[0]; const q = SLOTS.hero; const Q = quad(q); const x = Q.cx - Q.w / 2, y = Q.cy - Q.h / 2; const burst = 2 * B;
  ctx.fillStyle = '#7d93b0'; ctx.fillRect(0, 0, W, H);
  const push = o.reduce ? 1 : 1 + .06 * seg(t, burst, sc.beats * B);
  ctx.save(); ctx.beginPath(); ctx.rect(x - 4, y - 4, Q.w + 8, Q.h + 8); ctx.clip(); cover(ctx, img(p.img), x - 4, y - 4, Q.w + 8, Q.h + 8, push);
  iceSlab(ctx, p.img, x - 4, y - 4, Q.w + 8, Q.h + 8, t, { seed: 'he' + sc.idx, crack: seg(t, .6 * B, burst), shatter: seg(t, burst, burst + B), reduce: o.reduce }); ctx.restore();
  full(ctx, 'p02');
  if (!o.reduce) powder(ctx, 'pw' + sc.idx, seg(t, burst, burst + 1.6 * B), rectPerim(x - 40, y - 40, Q.w + 80, Q.h + 80), 260, 300);
  snowfall(ctx, t + 4, { seed: 'herofg', density: .35, bokeh: false, speed: o.reduce ? .4 : .8 });
  ctx.save(); ctx.globalAlpha = seg(t, burst + .5 * B, burst + 1.5 * B); const title = p.caption || sc.title || p.time; const f = fit(ctx, title.toUpperCase(), F.caps, 900, 2, 50, 36); ctx.font = F.caps(f.size); ctx.textAlign = 'center'; ctx.fillStyle = '#FFFFFF'; ctx.shadowColor = 'rgba(20,35,70,0.5)'; ctx.shadowBlur = 10; if ('letterSpacing' in ctx) ctx.letterSpacing = f.size * .12 + 'px'; f.lines.forEach((l, i) => ctx.fillText(l, W / 2, 1512 + i * f.size * 1.3));
  if ('letterSpacing' in ctx) ctx.letterSpacing = '4px'; ctx.font = F.mono(24); ctx.fillText(sc.counter, W / 2, 1585 + (f.lines.length - 1) * f.size * 1.3); if ('letterSpacing' in ctx) ctx.letterSpacing = '0px'; ctx.restore();
  if (sc.line) lineBand(ctx, sc.line, seg(t, burst + 1.2 * B, burst + 2.2 * B), 'blue', 1680);
};
/* pair on frame 03 */
S.pair = function (ctx, sc, t, B, film, o) {
  if (!has('p03_pair')) return S0.pair(ctx, sc, t, B, film, o);
  full(ctx, 'p03_pair'); const crackAt = 3.5 * B;
  sc.photos.forEach((p, i) => { const Q = quad(SLOTS.pair[i]); const x = Q.cx - Q.w / 2, y = Q.cy - Q.h / 2; const ice = i === sc.frozenIdx;
    ctx.save(); ctx.shadowColor = 'rgba(40,60,100,0.28)'; ctx.shadowBlur = 26; ctx.shadowOffsetY = 12; ctx.fillStyle = '#F6F5F0'; ctx.fillRect(x, y, Q.w, Q.h); ctx.restore();
    const b = 14; cover(ctx, img(p.img), x + b, y + b, Q.w - 2 * b, Q.h - 2 * b);
    if (ice) { iceSlab(ctx, p.img, x, y, Q.w, Q.h, t, { seed: 'pr' + sc.idx, crack: seg(t, 1.5 * B, crackAt), shatter: seg(t, crackAt, crackAt + 1.1 * B), reduce: o.reduce, ix: .5, iy: .5 }); if (t > crackAt) shardsOnSnow(ctx, 'ps' + sc.idx, x, y + Q.h + 80, Q.w, (t - crackAt) / B, t); }
    const st = quad(SLOTS.pairStrips[i]); ctx.save(); ctx.globalAlpha = ice ? seg(t, crackAt, crackAt + B) : seg(t, .5 * B, 1.5 * B); const f = fit(ctx, capOrTime(p), F.mono, st.w - 30, 1, 30, 20); ctx.font = F.mono(f.size); ctx.fillStyle = '#2B2F3A'; ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; ctx.fillText(f.lines.join(' '), st.cx, st.cy + 1); ctx.restore(); });
  if (sc.line) lineBand(ctx, sc.line, seg(t, crackAt + .6 * B, crackAt + 1.6 * B), 'snow', 1560);
};
/* frozen photo on clean frame 03 */
S.frozen = function (ctx, sc, t, B, film, o) {
  if (!has('p03_single')) return S0.frozen(ctx, sc, t, B, film, o);
  const saved = PLATES.snow_sunlit; PLATES.snow_sunlit = PLATES.p03_single; S0.frozen(ctx, sc, t, B, film, o); if (saved) PLATES.snow_sunlit = saved; else delete PLATES.snow_sunlit;
};
/* icicle line on frame 08 */
const TIPS = [[30, 240], [78, 215], [163, 570], [238, 360], [298, 262], [357, 338], [425, 205], [482, 215], [556, 442], [653, 568], [705, 190]].map(p => [p[0] * 1.40625, p[1] * 1.40625 - 7.5]);
S.icicle = function (ctx, sc, t, B, film, o) {
  const n = sc.photos.length; const pn = n >= 5 ? 'p08_5' : n === 4 ? 'p08_4' : 'p08_3'; if (!has(pn)) return S0.icicle(ctx, sc, t, B, film, o);
  const slots = n >= 5 ? SLOTS.icicle : n === 4 ? SLOTS.icicle.slice(0, 4) : SLOTS.icicle.slice(1, 4);
  const push = o.reduce ? 1 : 1 + .035 * seg(t, 0, sc.beats * B); ctx.save(); ctx.translate(W / 2, 1000); ctx.scale(push, push); ctx.translate(-W / 2, -1000);
  sc.photos.slice(0, slots.length).forEach((p, i) => { const dev = seg(t, (.3 + i * .9) * B, (1.3 + i * .9) * B); inQuad(ctx, p.img, slots[i], 1, o.reduce ? Math.min(1, dev * 2) : E.inOut(dev), '#C7CDD3'); });
  full(ctx, pn);
  ctx.strokeStyle = '#9A7B58'; ctx.lineWidth = 3.2; ctx.beginPath(); if (n <= 3) { ctx.moveTo(-10, 806); ctx.quadraticCurveTo(150, 828, 312, 836); } if (n <= 4) { ctx.moveTo(800, 828); ctx.quadraticCurveTo(950, 815, 1090, 798); } ctx.stroke();
  sc.photos.slice(0, slots.length).forEach((p, i) => { const Q = quad(slots[i]); ctx.save(); ctx.globalAlpha = seg(t, (.8 + i * .9) * B, (1.5 + i * .9) * B); ctx.translate(Q.cx, Q.cy + Q.h / 2 + 34); ctx.rotate(Q.a); const f = fit(ctx, capOrTime(p), F.marker, Q.w - 16, 1, 46, 30); ctx.font = F.marker(f.size); ctx.fillStyle = '#23262E'; ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; ctx.fillText(f.lines.join(' '), 0, 0); ctx.restore(); });
  TIPS.forEach((tp, i) => { const per = 1.8 + rnd('tip', i) * 2.6, ph = (t + rnd('tph', i) * per) % per; if (ph < 1.1) { const dy = tp[1] + 6 + 1100 * ph * ph * .5; ctx.fillStyle = `rgba(235,245,255,${clamp(1 - ph / 1.1) * .85})`; ctx.beginPath(); ctx.ellipse(tp[0], dy, 6, 11, 0, 0, 7); ctx.fill(); } });
  ctx.restore();
  if (sc.line) lineBand(ctx, sc.line, seg(t, 1.5 * B, 2.5 * B), 'blue', 1520);
};
/* film strip on frame 01 — also the montage: sets of 5, swapped on the beat */
S.strip = function (ctx, sc, t, B, film, o) {
  if (!has('p01')) return S0.strip(ctx, sc, t, B, film, o);
  const n = sc.photos.length, sets = Math.ceil(n / 5), setB = (sc.beats - 1) / sets; const k = Math.min(sets - 1, Math.floor(t / (setB * B))); const lt = t - k * setB * B;
  const drift = o.reduce ? 0 : seg(t, 0, sc.beats * B); ctx.save(); ctx.translate(W / 2, H / 2); ctx.scale(1 + .03 * drift, 1 + .03 * drift); ctx.translate(-W / 2 - 14 * drift, -H / 2 + 40 * drift);
  ctx.fillStyle = '#c9d6e3'; ctx.fillRect(0, 0, W, H);
  const order = [2, 3, 1, 4, 0];
  SLOTS.strip.forEach((q, fi) => { const pi = k * 5 + order.indexOf(fi); const p = pi < n && order.indexOf(fi) < Math.min(5, n - k * 5) ? sc.photos[pi] : null; const appear = seg(lt, order.indexOf(fi) * .35 * B, (order.indexOf(fi) * .35 + .7) * B);
    inQuad(ctx, null, q, 1, 1, '#DCE6F0'); if (p) inQuad(ctx, p.img, q, 1.04 - .04 * appear, appear);
    const Q = quad(q); ctx.save(); polyClip(ctx, q, 3); ctx.clip(); ctx.translate(Q.cx, Q.cy); ctx.rotate(Q.a); ctx.globalAlpha = p ? (1 - appear) * .9 : .85; ctx.drawImage(frostCanvas('stripf' + fi, 'full', .55), -Q.w / 2, -Q.h / 2, Q.w, Q.h); ctx.restore(); });
  full(ctx, 'p01'); ctx.restore();
  // frost flash on each set change
  if (sets > 1 && k > 0 && lt < .5 * B) { ctx.fillStyle = `rgba(235,243,250,${(1 - lt / (.5 * B)) * .45})`; ctx.fillRect(0, 0, W, H); }
  ctx.save(); ctx.globalCompositeOperation = 'screen'; const lg = ctx.createRadialGradient(900, 900, 250, 900, 900, 560); lg.addColorStop(0, 'rgba(255,200,140,0)'); lg.addColorStop(.85, `rgba(255,210,150,${.08 + .04 * Math.sin(t)})`); lg.addColorStop(1, 'rgba(255,255,255,0)'); ctx.fillStyle = lg; ctx.fillRect(0, 0, W, H); ctx.restore();
  snowfall(ctx, t + 30, { seed: 'fsn', density: .35, bokeh: false });
  const cp = sc.photos.slice(k * 5, k * 5 + 5).find(p => p.caption); if (cp) { ctx.save(); ctx.globalAlpha = seg(lt, B, 1.6 * B); const f = fit(ctx, cp.caption, F.marker, 520, 2, 58, 40); ctx.font = F.marker(f.size); ctx.fillStyle = C.ink; ctx.textAlign = 'right'; ctx.shadowColor = 'rgba(255,255,255,0.9)'; ctx.shadowBlur = 12; f.lines.forEach((l, i) => ctx.fillText(l, 1020, 1500 + i * f.size * 1.1)); ctx.restore(); }
  if (sc.line) lineBand(ctx, sc.line, seg(t, 1.5 * B, 2.5 * B), 'snow', 1700);
};
/* frosted window on frame 09: photos behind wiped patches */
const WIN_ORDER = { 1: [0], 2: [0, 3], 3: [0, 3, 4], 4: [0, 1, 2, 3], 5: [0, 1, 2, 3, 4], 6: [0, 1, 2, 3, 4, 5] };
S.window = function (ctx, sc, t, B, film, o) {
  if (sc.type === 'note') return S.note(ctx, sc, t, B, film, o);
  if (!has('p09') || !has('p09_frost')) return S0.window(ctx, sc, t, B, film, o);
  full(ctx, 'p09_frost'); const n = Math.min(6, sc.photos.length); const step = 1.25;
  WIN_ORDER[n].forEach((bi, i) => { const e = SLOTS.window[bi]; const p = sc.photos[i]; const t0 = (.6 + i * step) * B; const wp = E.out(seg(t, t0, t0 + .7 * B)); if (wp <= 0) return;
    const rx = e[2] * 1.45, ry = e[3] * 1.5; ctx.save(); ctx.beginPath(); ctx.rect(e[0] - rx, e[1] - ry, rx * 2 * wp, ry * 2 + 260); ctx.clip();
    ctx.save(); ctx.beginPath(); ctx.ellipse(e[0], e[1], e[2] + 6, e[3] + 6, e[4] * Math.PI / 180, 0, 7); ctx.clip(); cover(ctx, img(p.img), e[0] - e[2] - 8, e[1] - e[3] - 8, e[2] * 2 + 16, e[3] * 2 + 16, o.reduce ? 1 : 1 + .03 * seg(t, t0, sc.beats * B)); ctx.restore();
    ctx.beginPath(); ctx.ellipse(e[0], e[1], rx, ry + 130, 0, 0, 7); ctx.clip(); full(ctx, 'p09'); ctx.restore();
    if (p.caption) { const f = fit(ctx, p.caption, F.hand, e[2] * 2.2, 2, 64, 44); ctx.font = F.hand(f.size); revealText(ctx, f, F.hand, e[0], e[1] + e[3] + 105, f.size * 1.02, 'center', seg(t, t0 + .5 * B, t0 + 1.4 * B), (c, l, x, y) => fingerInk(c, l, x, y, f.size, 'rgba(38,58,88,0.72)')); } });
  if (sc.line) lineBand(ctx, sc.line, seg(t, 1.6 * B, 2.6 * B), 'blue', 1720);
};
S.note = function (ctx, sc, t, B, film, o) {
  if (!has('p09_frost')) return S0.window(ctx, sc, t, B, film, o);
  full(ctx, 'p09_frost'); const p = sc.photos[0]; const cx = 540, cy = 660, rx = 400, ry = 330;
  const wp = E.out(seg(t, .5 * B, 1.4 * B)); if (wp > 0) { ctx.save(); ctx.beginPath(); ctx.rect(cx - rx - 60, cy - ry - 60, (rx * 2 + 120) * wp, ry * 2 + 120); ctx.clip();
    ctx.save(); blobPath(ctx, cx, cy, rx, ry, 'note', .06); ctx.clip(); cover(ctx, img(p.img), cx - rx - 20, cy - ry - 20, rx * 2 + 40, ry * 2 + 40, o.reduce ? 1 : 1 + .03 * seg(t, B, sc.beats * B)); ctx.restore();
    ctx.save(); blobPath(ctx, cx, cy, rx, ry, 'note', .06); ctx.lineWidth = 26; ctx.strokeStyle = 'rgba(30,42,60,0.55)'; ctx.filter = 'blur(9px)'; ctx.stroke(); ctx.filter = 'none'; ctx.lineWidth = 6; ctx.strokeStyle = 'rgba(230,240,250,0.35)'; ctx.stroke(); ctx.restore();
    for (let d = 0; d < 4; d++) { const dl = seg(t, 1.2 * B, 3.5 * B) * (90 + rnd('nd', d) * 240); const dx = cx - rx * .7 + d * rx * .45 + rnd('ndx', d) * 30; ctx.strokeStyle = 'rgba(40,60,90,0.35)'; ctx.lineWidth = 7; ctx.lineCap = 'round'; ctx.beginPath(); ctx.moveTo(dx, cy + ry * .9); ctx.lineTo(dx + 3, cy + ry * .9 + dl); ctx.stroke(); }
    ctx.restore(); }
  const ff = fit(ctx, sc.line, F.hand, 920, 3, 108, 64); ctx.font = F.hand(ff.size);
  revealText(ctx, ff, F.hand, W / 2, 1240, ff.size * 1.08, 'center', seg(t, 1.6 * B, 1.6 * B + Math.max(2 * B, sc.line.length * .045)), (c, l, x, y) => fingerInk(c, l, x, y, ff.size, 'rgba(30,48,78,0.78)'));
};
S.list = function (ctx, sc, t, B, film, o) {
  if (!has('p09_frost')) return S0.list(ctx, sc, t, B, film, o);
  full(ctx, 'p09_frost'); ctx.fillStyle = 'rgba(225,235,245,0.25)'; ctx.fillRect(0, 0, W, H);
  balloon(ctx, W / 2, 300, 95, 'mark', t, { col: 'rgba(40,60,90,0.6)', flame: true });
  const q = sc.quests, n = q.length; const top = 560, gap = Math.min(220, 1100 / n);
  q.forEach((it, i) => { const ff = fit(ctx, it.text, F.hand, 760, 2, 82, 54); const y = top + i * gap; const wp = seg(t, (1 + i * 1.5) * B, (2 + i * 1.5) * B), dp = it.done ? seg(t, (2 + i * 1.5) * B, (2.6 + i * 1.5) * B) : 0;
    if (dp > 0) { ctx.save(); ctx.globalAlpha = .45; ctx.filter = 'blur(10px)'; ctx.fillStyle = '#4A6283'; blobPath(ctx, 170 + 380 * dp, y - ff.size * .32, 400 * dp + 40, ff.size * .5 * ff.lines.length, 'w' + i, .12); ctx.fill(); ctx.restore(); }
    ctx.font = F.hand(ff.size); revealText(ctx, ff, F.hand, 210, y, ff.size * 1.05, 'left', wp, (c, l, x, yy) => fingerInk(c, l, x, yy, ff.size, 'rgba(20,34,62,0.8)'));
    const cx = 130, cy = y - ff.size * .3; ctx.save(); ctx.strokeStyle = 'rgba(20,34,62,0.55)'; ctx.lineWidth = 5; ctx.globalAlpha = wp; ctx.beginPath(); ctx.arc(cx, cy, 28, 0, 7); ctx.stroke(); if (dp > 0) { ctx.globalAlpha = 1; ctx.strokeStyle = C.amberDeep; ctx.lineWidth = 9; ctx.lineCap = 'round'; ctx.beginPath(); const a = clamp(dp * 2), b2 = clamp(dp * 2 - 1); ctx.moveTo(cx - 14, cy); ctx.lineTo(cx - 14 + 10 * a, cy + 12 * a); if (b2 > 0) ctx.lineTo(cx - 4 + 26 * b2, cy + 12 - 30 * b2); ctx.stroke(); } ctx.restore(); });
};
/* warm evening on frame 10 */
const WARM_SLOTS = [[285, 528, -.277, 410], [700, 306, .17, 300], [752, 724, .165, 380], [333, 1034, -.37, 330]];
S.warm = function (ctx, sc, t, B, film, o) {
  if (!has('p10')) return S0.warm(ctx, sc, t, B, film, o);
  full(ctx, 'p10'); steam(ctx, 548, 1560, t, 'mug10', .28);
  snowfall(ctx, t + 40, { seed: 'wes', density: .4, bokeh: false, speed: .7 });
  sc.photos.forEach((p, i) => { const L = WARM_SLOTS[i % 4]; const t0 = i * 1.1 * B; const lt = t - t0; if (lt < 0) return; const ar = clamp(aspectOf(p.img), .75, 1.45);
    const enter = E.out(clamp(lt / (1.2 * B))); const drift = o.reduce ? 0 : lt * 18; const y = L[1] - (1 - enter) * 260 + drift; const rot = L[2] + (o.reduce ? 0 : Math.sin(lt * .6 + i) * .025);
    print(ctx, p.img, L[0], y, L[3], rot, { style: 'thin', ar, alpha: enter, paper: '#D9CBB6', rim: 'rgba(255,180,100,0.45)', shadow: 30, shadowCol: 'rgba(0,0,0,0.55)', warm: 'rgba(255,160,80,0.10)' });
    if (p.caption) { ctx.save(); ctx.globalAlpha = enter; const f = fit(ctx, p.caption, F.marker, 420, 1, 46, 32); ctx.font = F.marker(f.size); ctx.fillStyle = C.cream; ctx.textAlign = 'center'; ctx.shadowColor = 'rgba(0,0,0,0.7)'; ctx.shadowBlur = 10; ctx.fillText(f.lines[0], L[0], y + L[3] / ar / 2 + 66); ctx.restore(); } });
  if (sc.line) { ctx.save(); ctx.globalAlpha = seg(t, 1.5 * B, 2.5 * B); const f = fit(ctx, sc.line, F.serif, 900, 3, 66, 46); ctx.font = F.serif(f.size); ctx.fillStyle = C.cream; ctx.textAlign = 'center'; ctx.shadowColor = 'rgba(0,0,0,0.7)'; ctx.shadowBlur = 20; f.lines.forEach((l, i) => ctx.fillText(l, W / 2, 130 + i * f.size * 1.15)); ctx.restore(); }
};
/* finale on frame 06 */
S.finale = function (ctx, sc, t, B, film, o) {
  if (!has('p06')) return S0.finale(ctx, sc, t, B, film, o);
  const saved = PLATES.snow_bokeh_soft; PLATES.snow_bokeh_soft = PLATES.p06; S0.finale(ctx, sc, t, B, film, o); if (saved) PLATES.snow_bokeh_soft = saved; else delete PLATES.snow_bokeh_soft;
};
/* ending on frame 05 */
S.ending = function (ctx, sc, t, B, film, o) {
  if (!has('p05_trail')) return S0.ending(ctx, sc, t, B, film, o);
  dayBase(ctx, sc, t, B, { reduce: true }, null);
  const f = pressedBlock(ctx, film.name, 640, 1060, 760, 132, 80, 3, 'center', seg(t, .4 * B, 2.4 * B));
  const yd = 1060 + (f.lines.length - 1) * f.size * 1.05 + 110; ctx.save(); ctx.globalAlpha = seg(t, 2.2 * B, 3 * B); pressedBlock(ctx, film.dateLabel, 640, yd, 760, 60, 40, 1, 'center', 1, 'rgba(30,55,100,0.9)'); ctx.restore();
  ctx.save(); ctx.globalAlpha = seg(t, 3 * B, 4 * B); const fc = fit(ctx, film.countsLabel, F.mono, 820, 2, 34, 24); ctx.font = F.mono(fc.size); ctx.textAlign = 'center'; ctx.fillStyle = 'rgba(16,32,64,0.95)'; ctx.shadowColor = 'rgba(255,255,255,0.7)'; ctx.shadowBlur = 8; fc.lines.forEach((l, i) => ctx.fillText(l, 620, yd + 120 + i * fc.size * 1.4)); ctx.restore();
  ctx.save(); ctx.globalAlpha = seg(t, 4 * B, 5 * B); const g = ctx.createLinearGradient(0, 1600, 0, 1920); g.addColorStop(0, 'rgba(14,26,52,0)'); g.addColorStop(.35, 'rgba(14,26,52,0.55)'); g.addColorStop(1, 'rgba(14,26,52,0.7)'); ctx.fillStyle = g; ctx.fillRect(0, 1600, W, 320); balloon(ctx, W / 2 - 150, 1772, 28, 'mark', t, { col: C.cream, flame: true }); ctx.font = F.serifUp(56); ctx.fillStyle = C.cream; ctx.textAlign = 'left'; ctx.fillText('Storyni', W / 2 - 108, 1792); ctx.font = F.serif(38); ctx.textAlign = 'center'; ctx.fillText(film.signature, W / 2, 1856); ctx.restore();
  snowfall(ctx, t + 60, { seed: 'end', density: .25 * (1 - seg(t, 4 * B, sc.beats * B) * .7), crystals: 2, speed: .6, bokeh: false });
};

/* ======================================================================
 *  V2 MOTION — always-on ambient layer, camera on every plate, photos that
 *  travel in, the balloon as a recurring character, themed transitions.
 *  Still a pure function of film time: o.T is the film time of the frame.
 *  Reduce motion: every scene falls back to its v1 version (S1) and
 *  transitions become half-beat fades.
 * ==================================================================== */
const S1 = Object.assign({}, S);
const LIGHT = { opening: false, snowday: true, footprints: true, list: true, hero: false, frozen: true, pair: true, scattered: true, icicle: true, strip: true, window: true, note: true, warm: false, finale: true, ending: true };
const BAL0 = [540, 690];

/* --- beat clock --- */
const beatF = (T, B) => T / B - Math.floor(T / B + 1e-6);
const pulse = (T, B, k = 5) => Math.exp(-beatF(T, B) * k);
const barPulse = (T, B) => (Math.floor(T / B + 1e-6) % 4 === 0 ? pulse(T, B, 4) : 0);

/* --- gusts (film.gusts from finish): wind offset is the integral of a sin² velocity bump --- */
function windX(film, T) { let x = 0; for (const g of film.gusts || []) { if (T <= g.t0) break; const u = clamp((T - g.t0) / g.d); x += g.dir * g.A * g.d * (u / 2 - Math.sin(2 * Math.PI * u) / (4 * Math.PI)); } return x; }
function gustEnv(film, T) { for (const g of film.gusts || []) { if (T > g.t0 && T < g.t0 + g.d) { const u = (T - g.t0) / g.d; return { e: Math.pow(Math.sin(Math.PI * u), 2), dir: g.dir, t0: g.t0 }; } } return null; }

/* --- sprites --- */
function shadeSprite() { return cached('shade', 64, 64, (x) => { const g = x.createRadialGradient(32, 32, 0, 32, 32, 32); g.addColorStop(0, 'rgba(58,82,122,0.95)'); g.addColorStop(.45, 'rgba(58,82,122,0.55)'); g.addColorStop(1, 'rgba(58,82,122,0)'); x.fillStyle = g; x.fillRect(0, 0, 64, 64); }); }
function streakSprite(shade) { return cached('streak' + (shade ? 's' : 'w'), 512, 32, (x) => { const g = x.createLinearGradient(0, 0, 512, 0); const c = shade ? '60,85,125' : '255,255,255'; g.addColorStop(0, `rgba(${c},0)`); g.addColorStop(.7, `rgba(${c},0.9)`); g.addColorStop(1, `rgba(${c},0)`); x.fillStyle = g; x.filter = 'blur(3px)'; x.beginPath(); x.ellipse(256, 16, 250, 5, 0, 0, 7); x.fill(); }); }
function fogSprite() { return cached('fog', 512, 512, (x) => { const r = rng('fog'); for (let i = 0; i < 60; i++) { const cx = 256 + (r() - .5) * 300, cy = 256 + (r() - .5) * 300, rad = 60 + r() * 150; const g = x.createRadialGradient(cx, cy, 0, cx, cy, rad); g.addColorStop(0, `rgba(238,243,248,${.18 + r() * .2})`); g.addColorStop(1, 'rgba(238,243,248,0)'); x.fillStyle = g; x.fillRect(0, 0, 512, 512); } const m = x.createRadialGradient(256, 256, 120, 256, 256, 256); m.addColorStop(0, 'rgba(0,0,0,1)'); m.addColorStop(1, 'rgba(0,0,0,0)'); x.globalCompositeOperation = 'destination-in'; x.fillStyle = m; x.fillRect(0, 0, 512, 512); }); }
function drawStar(ctx, s) { ctx.beginPath(); ctx.moveTo(-s, 0); ctx.lineTo(-s * .12, -s * .12); ctx.lineTo(0, -s); ctx.lineTo(s * .12, -s * .12); ctx.lineTo(s, 0); ctx.lineTo(s * .12, s * .12); ctx.lineTo(0, s); ctx.lineTo(-s * .12, s * .12); ctx.closePath(); ctx.fill(); }

/* --- 1. ambient layer --- */
function snow2(ctx, T, film, o = {}) {
  const light = o.tone === 'light', seed = o.seed || 'sn', den = o.density == null ? 1 : o.density; const cx = o.cam ? o.cam.x : 0, cy = o.cam ? o.cam.y : 0;
  const dot = dotSprite(), sh = shadeSprite(); const wx = film ? windX(film, T) : 0;
  const L = [{ n: 90, r: [2.5, 4.5], v: [50, 75], f: .35, a: .8 }, { n: 46, r: [6, 10], v: [95, 140], f: .7, a: .9 }, { n: 9, r: [26, 44], v: [190, 260], f: 1.45, a: light ? .45 : .32 }];
  ctx.save();
  L.forEach((l, li) => { const n = Math.round(l.n * den); for (let i = 0; i < n; i++) {
    const r = lerp(l.r[0], l.r[1], rnd(seed, li, i, 'r')), v = lerp(l.v[0], l.v[1], rnd(seed, li, i, 'v'));
    const sy = H + 240, sx = W + 240;
    const y = (((rnd(seed, li, i, 'y') * sy + v * T - cy * l.f * 2) % sy) + sy) % sy - 120;
    const x = (((rnd(seed, li, i, 'x') * sx + (14 * T + wx) * l.f + Math.sin(T * (.5 + rnd(seed, li, i, 'w')) + i) * 16 * (li + 1) - cx * l.f * 2) % sx) + sx) % sx - 120;
    const a = l.a * (.6 + .4 * rnd(seed, li, i, 'a'));
    if (light) { ctx.globalAlpha = a * (li === 0 ? .85 : .6); ctx.drawImage(sh, x - r * .85, y - r * .7, r * 2.2, r * 2.2); if (li > 0) { ctx.globalAlpha = a; ctx.drawImage(dot, x - r * .8, y - r * .8, r * 1.6, r * 1.6); } }
    else { ctx.globalAlpha = a; ctx.drawImage(dot, x - r, y - r, r * 2, r * 2); }
  } });
  const g = film ? gustEnv(film, T) : null; if (g && g.e > .03) gustStreaks(ctx, T - g.t0, g.dir, g.e, light, 'gs' + g.t0.toFixed(2));
  ctx.restore();
}
function gustStreaks(ctx, lt, dir, e, light, seed, n = 16) {
  const ws = streakSprite(false), ss = streakSprite(true);
  for (let i = 0; i < n; i++) { const len = 220 + rnd(seed, i, 'l') * 360, y = rnd(seed, i, 'y') * H, sp = 2200 + rnd(seed, i, 's') * 1200; const span = W + len * 2; const x0 = rnd(seed, i, 'x') * span; const x = dir > 0 ? ((x0 + sp * lt) % span) - len : W + len - ((x0 + sp * lt) % span); const th = 8 + rnd(seed, i, 't') * 14;
    ctx.save(); ctx.translate(x, y); if (dir < 0) ctx.scale(-1, 1); ctx.rotate(.05); if (light) { ctx.globalAlpha = e * .5; ctx.drawImage(ss, -len / 2, -th / 2 + 3, len, th); } ctx.globalAlpha = e * (light ? .8 : .55); ctx.drawImage(ws, -len / 2, -th / 2, len, th); ctx.restore(); }
}
function lightSweep(ctx, T, B, light) { const ph = (((T / B - 1) % 8) + 8) % 8; if (ph > 2.5) return; const u = E.inOut(ph / 2.5); ctx.save(); ctx.globalCompositeOperation = 'screen'; ctx.translate(lerp(-600, W + 600, u), H / 2); ctx.rotate(.35); const g = ctx.createLinearGradient(-200, 0, 200, 0); g.addColorStop(0, 'rgba(255,250,240,0)'); g.addColorStop(.5, `rgba(255,250,240,${light ? .2 : .14})`); g.addColorStop(1, 'rgba(255,250,240,0)'); ctx.fillStyle = g; ctx.fillRect(-200, -H * 1.2, 400, H * 2.4); ctx.restore(); }
function beatGlints(ctx, T, B, area, light, n = 3) { const b = Math.floor(T / B + 1e-6); for (let k = b - 1; k <= b; k++) { if (k < 0) continue; const lt = (T - k * B) / (.45 * B); if (lt < 0 || lt > 1) continue; for (let j = 0; j < n; j++) { const x = area[0] + rnd('gl', k, j, 'x') * area[2], y = area[1] + rnd('gl', k, j, 'y') * area[3]; const s = (14 + rnd('gl', k, j, 's') * 22) * Math.sin(Math.PI * lt); if (s < 1) continue; ctx.save(); ctx.translate(x, y); ctx.rotate(rnd('gl', k, j) * .6); if (light) { ctx.globalAlpha = .55; ctx.fillStyle = 'rgba(90,130,195,0.7)'; drawStar(ctx, s * 1.35); } ctx.globalAlpha = 1; ctx.fillStyle = '#fff'; drawStar(ctx, s); ctx.restore(); } } }
function breathBloom(ctx, T, B, seed, area) { const P = 8; const k = Math.floor(T / B / P); for (let m = k - 1; m <= k; m++) { const t0 = (m * P + 2) * B; const lt = (T - t0) / (3 * B); if (lt < 0 || lt > 1) continue; const x = area[0] + rnd(seed, m, 'x') * area[2], y = area[1] + rnd(seed, m, 'y') * area[3]; const r = 150 + 200 * E.out(clamp(lt * 2.5)); ctx.save(); ctx.globalAlpha = Math.sin(Math.PI * Math.pow(lt, .55)) * .55; ctx.drawImage(fogSprite(), x - r, y - r * .8, r * 2, r * 1.6); ctx.restore(); } }
function puff(ctx, seed, lt, x, y, r, light, dirx = 0) { if (lt <= 0 || lt >= 1) return; const dot = dotSprite(), sh = shadeSprite(); for (let i = 0; i < 26; i++) { const a = rnd(seed, i, 'a') * 6.28; const d = r * (.3 + .7 * rnd(seed, i, 'd')) * E.out(lt); const px = x + Math.cos(a) * d * 1.5 + dirx * r * lt, py = y + Math.sin(a) * d * .55 - 20 * lt; const s = 3 + rnd(seed, i, 's') * 8; if (light) { ctx.globalAlpha = (1 - lt) * .45; ctx.drawImage(sh, px - s, py - s * .6, s * 2, s * 2); } ctx.globalAlpha = (1 - lt) * .9; ctx.drawImage(dot, px - s, py - s, s * 2, s * 2); } ctx.globalAlpha = 1; }
function ambient(ctx, sc, t, B, film, o, cam, opt = {}) {
  const light = LIGHT[sc.type]; const T = o.T;
  snow2(ctx, T, film, { tone: light ? 'light' : 'dark', cam, density: opt.density == null ? 1 : opt.density, seed: 'amb' });
  if (opt.sweep !== false) lightSweep(ctx, T, B, light);
  beatGlints(ctx, T, B, opt.glint || [60, 220, W - 120, H - 440], light);
  if (opt.breath) breathBloom(ctx, T, B, 'br' + sc.type, opt.breath);
}

/* --- 2. camera: every scene moves; plate f=1, free photos f≈1.3, near snow ≈1.45 --- */
const CAM = { opening: [1.04, 1.12, 0, 0, 10, -40, 0, 0], snowday: [1.1, 1.16, -25, 25, 50, -60, -.01, .01], footprints: [1.1, 1.16, -25, 25, 50, -60, -.01, .01], list: [1.06, 1.11, 25, -25, 0, -20, 0, 0], hero: [1.16, 1.06, 0, 0, 30, 0, .015, 0], frozen: [1.07, 1.14, -40, 40, 20, -20, 0, 0], pair: [1.07, 1.13, 40, -40, -10, 10, 0, 0], scattered: [1.12, 1.04, 0, 0, -30, 20, .015, -.01], icicle: [1.12, 1.12, 0, 0, 0, 0, 0, 0], strip: [1.08, 1.14, 30, -30, -50, 50, 0, 0], window: [1.06, 1.12, 0, 0, 25, -25, 0, 0], note: [1.04, 1.16, 0, 0, 0, -30, 0, 0], warm: [1.08, 1.12, 30, -30, 0, 0, 0, 0], finale: [1.18, 1.04, 0, 0, 0, 0, 0, 0], ending: [1.06, 1.14, -20, 20, 40, -20, 0, 0] };
function camOf(sc, t, B, o) { const c = CAM[sc.type] || [1.05, 1.1, 0, 0, 0, 0, 0, 0]; const u = E.sine(clamp(t / sc.dur)); const bump = 1 + .008 * barPulse(o.T, B); return { s: lerp(c[0], c[1], u) * bump, x: lerp(c[2], c[3], u), y: lerp(c[4], c[5], u), r: lerp(c[6], c[7], u) }; }
function withCam(ctx, c, f, fn) { ctx.save(); ctx.translate(W / 2 + c.x * f, H / 2 + c.y * f); ctx.rotate(c.r * f); const s = 1 + (c.s - 1) * f; ctx.scale(s, s); ctx.translate(-W / 2, -H / 2); fn(); ctx.restore(); }
const v1 = (type) => (ctx, sc, t, B, film, o) => S1[type](ctx, sc, t, B, film, o);

/* --- trail stamping (05): footsteps land in pairs on every half beat --- */
function trailProgress(t, B, beats) { const hb = Math.max(0, t / (B / 2) - 1); const k = Math.floor(hb); const n = Math.max(1, (beats - 1.5) * 2); return clamp((k + E.out(clamp((hb - k) / .35))) / n); }
function drawTrail(ctx, p) { full(ctx, 'p05_clean'); if (p <= 0) return; const pts = trailPts(p); const m = scratch('trail', ctx); m.beginPath(); pts.forEach((q, i) => i ? m.lineTo(q[0], q[1]) : m.moveTo(q[0], q[1])); m.lineWidth = 120; m.lineCap = 'round'; m.lineJoin = 'round'; m.stroke(); m.globalCompositeOperation = 'source-in'; m.drawImage(PLATES.p05_trail, 0, 0, W, H); ctx.drawImage(m.canvas, 0, 0, W, H); }
function popText(ctx, lt, x, y, fn) { if (lt <= 0) return; const s = 1 + .18 * (1 - E.out(clamp(lt / .5))); ctx.save(); ctx.globalAlpha *= clamp(lt * 3); ctx.translate(x, y); ctx.scale(s, s); ctx.translate(-x, -y); fn(); ctx.restore(); }
function dayScene(ctx, sc, t, B, film, o, multi) {
  const c = camOf(sc, t, B, o); const p = trailProgress(t, B, sc.beats); const T = o.T;
  withCam(ctx, c, 1, () => {
    if (has('p05_clean')) drawTrail(ctx, p); else full(ctx, 'p05_trail');
    const head = trailPts(Math.max(.001, p)); const hq = head[head.length - 1]; const hb = t / (B / 2) - 1; if (hb > 0) puff(ctx, 'tp' + Math.floor(hb), clamp((hb - Math.floor(hb)) / .8), hq[0], hq[1], 50, true);
    sparkle(ctx, T, 'd5', 50);
    const lab = multi ? sc.dayLabel : sc.big; const isDay = /\d/.test(lab);
    popText(ctx, (t - .5 * B) / B, 260, 280, () => pressedBlock(ctx, lab, 120, 320, isDay ? 600 : 860, isDay ? 124 : 104, 64, 2, 'left', 1)); puff(ctx, 'dl' + sc.idx, (t - .5 * B) / B, 280, 300, 160, true);
    if (multi) {
      const names = sc.places.filter(Boolean), first = sc.places[0];
      if (first) pressedBlock(ctx, first, 180, 1812, 600, 78, 48, 1, 'left', 1);
      const mids = names.slice(first ? 1 : 0, -1), last = names[names.length - 1];
      mids.forEach((nm, i) => { const f = (i + 1) / (mids.length + 1) * .9; if (p < f) return; const q = trailPts(f); const qq = q[q.length - 1]; const lt = (p - f) * 6; popText(ctx, lt, qq[0] + 70, qq[1], () => pressedBlock(ctx, nm, qq[0] + 70, qq[1] + 20, 520, 62, 40, 1, 'left', 1)); });
      if (last && last !== first && p > .85) popText(ctx, (p - .85) * 5, 760, 790, () => pressedBlock(ctx, last, 760, 790, 300, 80, 44, 2, 'left', 1));
      if (sc.small) popText(ctx, (t - 1.3 * B) / B, 124, 410, () => { const f = fit(ctx, sc.small, F.serif, 560, 2, 56, 40); ctx.font = F.serif(f.size); ctx.fillStyle = C.ink; ctx.textAlign = 'left'; f.lines.forEach((l, i) => ctx.fillText(l, 124, 410 + i * f.size * 1.1)); });
    } else if (sc.small) { popText(ctx, (t - 1.3 * B) / B, 600, 800, () => pressedBlock(ctx, sc.small, 600, 800, 440, 68, 44, 2, 'left', 1)); puff(ctx, 'ds' + sc.idx, (t - 1.3 * B) / B, 700, 790, 140, true); }
  });
  ambient(ctx, sc, t, B, film, o, c);
}
S.snowday = (ctx, sc, t, B, film, o) => (o.reduce || !has('p05_trail')) ? S1.snowday(ctx, sc, t, B, film, o) : dayScene(ctx, sc, t, B, film, o, false);
S.footprints = (ctx, sc, t, B, film, o) => (o.reduce || !has('p05_trail')) ? S1.footprints(ctx, sc, t, B, film, o) : dayScene(ctx, sc, t, B, film, o, true);

/* opening — the balloon is drawn here until its first flight takes over */
S.opening = function (ctx, sc, t, B, film, o) {
  if (o.reduce || !has('p04_clean')) return S1.opening(ctx, sc, t, B, film, o);
  const c = camOf(sc, t, B, o); const T = o.T; withCam(ctx, c, 1, () => full(ctx, 'p04_clean'));
  const fl = (film.flights || [])[0]; const flyAt = fl ? fl.t0 - sc.start : 1e9;
  if (t < flyAt) { const bp = E.out(seg(t, 0, 2 * B)); ctx.save(); ctx.globalAlpha = bp; balloon(ctx, BAL0[0], BAL0[1] + (1 - bp) * 160 + Math.sin(T * 1.1) * 14, 210, 'glass', T, { glow: 1 + .7 * pulse(T, B, 3) }); ctx.restore(); }
  ambient(ctx, sc, t, B, film, o, c, { glint: [80, 160, 920, 560] });
  const ff = fit(ctx, film.name, F.hand, 880, 3, 200, 96); const lh = ff.size; const y0 = 1420 - (ff.lines.length - 1) * lh / 2 + ff.size * .3;
  revealText(ctx, ff, F.hand, W / 2, y0, lh, 'center', seg(t, 1 * B, 1 * B + Math.min(1.4, film.name.length * .07)), (cc, l, x, y) => fingerInk(cc, l, x, y, ff.size, 'rgba(16,30,60,0.8)'));
  const dt = seg(t, 2.5 * B, 3.3 * B); ctx.save(); ctx.globalAlpha = dt; ctx.font = F.serif(66); ctx.textAlign = 'center'; ctx.fillStyle = C.cream; ctx.shadowColor = 'rgba(10,20,40,0.6)'; ctx.shadowBlur = 16; ctx.fillText(film.dateLabel, W / 2, Math.max(1690, y0 + (ff.lines.length - 1) * lh + 150) + (1 - E.out(dt)) * 30); ctx.restore();
};

/* the list — one line lands per 1.5 beats */
S.list = function (ctx, sc, t, B, film, o) {
  if (o.reduce || !has('p09_frost')) return S1.list(ctx, sc, t, B, film, o);
  const c = camOf(sc, t, B, o); withCam(ctx, c, 1, () => { full(ctx, 'p09_frost'); ctx.fillStyle = 'rgba(225,235,245,0.22)'; ctx.fillRect(0, 0, W, H); });
  ambient(ctx, sc, t, B, film, o, c, { density: .6, breath: [120, 500, 840, 900] });
  balloon(ctx, W / 2, 300 + Math.sin(o.T * 1.2) * 8, 95, 'mark', o.T, { col: 'rgba(40,60,90,0.6)', flame: true });
  const q = sc.quests, n = q.length; const top = 560, gap = Math.min(220, 1100 / n);
  q.forEach((it, i) => { const ff = fit(ctx, it.text, F.hand, 760, 2, 82, 54); const y = top + i * gap; const t0 = (1 + i * 1.5) * B; const wp = seg(t, t0, t0 + .7 * B), dp = it.done ? seg(t, t0 + B, t0 + 1.4 * B) : 0;
    if (dp > 0) { ctx.save(); ctx.globalAlpha = .45; ctx.filter = 'blur(10px)'; ctx.fillStyle = '#4A6283'; blobPath(ctx, 170 + 380 * dp, y - ff.size * .32, 400 * dp + 40, ff.size * .5 * ff.lines.length, 'w' + i, .12); ctx.fill(); ctx.restore(); }
    ctx.font = F.hand(ff.size); revealText(ctx, ff, F.hand, 210, y, ff.size * 1.05, 'left', wp, (cc, l, x, yy) => fingerInk(cc, l, x, yy, ff.size, 'rgba(20,34,62,0.8)'));
    const cx = 130, cy = y - ff.size * .3; ctx.save(); ctx.strokeStyle = 'rgba(20,34,62,0.55)'; ctx.lineWidth = 5; ctx.globalAlpha = wp; ctx.beginPath(); ctx.arc(cx, cy, 28, 0, 7); ctx.stroke(); if (dp > 0) { ctx.globalAlpha = 1; const pop = 1 + .4 * (1 - E.out(clamp(dp * 2))); ctx.translate(cx, cy); ctx.scale(pop, pop); ctx.strokeStyle = C.amberDeep; ctx.lineWidth = 9; ctx.lineCap = 'round'; ctx.shadowColor = C.amber; ctx.shadowBlur = 16; ctx.beginPath(); const a = clamp(dp * 2), b2 = clamp(dp * 2 - 1); ctx.moveTo(-14, 0); ctx.lineTo(-14 + 10 * a, 12 * a); if (b2 > 0) ctx.lineTo(-4 + 26 * b2, 12 - 30 * b2); ctx.stroke(); } ctx.restore(); });
};

/* hero — shorter reveal: crack b1–1.5, shatter b1.5–2.1 */
S.hero = function (ctx, sc, t, B, film, o) {
  if (o.reduce || !has('p02')) return S1.hero(ctx, sc, t, B, film, o);
  const c = camOf(sc, t, B, o); const p = sc.photos[0]; const Q = quad(SLOTS.hero); const x = Q.cx - Q.w / 2, y = Q.cy - Q.h / 2; const crack = 1 * B, burst = 1.5 * B;
  ctx.fillStyle = '#7d93b0'; ctx.fillRect(0, 0, W, H);
  withCam(ctx, c, 1, () => {
    ctx.save(); ctx.beginPath(); ctx.rect(x - 4, y - 4, Q.w + 8, Q.h + 8); ctx.clip(); cover(ctx, img(p.img), x - 4, y - 4, Q.w + 8, Q.h + 8, 1.12 - .08 * E.out(seg(t, burst, burst + 2 * B)) + .03 * seg(t, burst, sc.beats * B));
    iceSlab(ctx, p.img, x - 4, y - 4, Q.w + 8, Q.h + 8, t, { seed: 'he' + sc.idx, crack: seg(t, crack, burst), shatter: seg(t, burst, burst + .6 * B) }); ctx.restore();
    full(ctx, 'p02');
    powder(ctx, 'pw' + sc.idx, seg(t, burst, burst + 1.6 * B), rectPerim(x - 40, y - 40, Q.w + 80, Q.h + 80), 300, 340);
  });
  ambient(ctx, sc, t, B, film, o, c);
  const tp = seg(t, 2.2 * B, 3 * B); ctx.save(); ctx.globalAlpha = tp; const title = p.caption || sc.title || p.time; const f = fit(ctx, title.toUpperCase(), F.caps, 900, 2, 50, 36); ctx.font = F.caps(f.size); ctx.textAlign = 'center'; ctx.fillStyle = '#FFFFFF'; ctx.shadowColor = 'rgba(20,35,70,0.5)'; ctx.shadowBlur = 10; if ('letterSpacing' in ctx) ctx.letterSpacing = f.size * lerp(.45, .12, E.out(tp)) + 'px'; f.lines.forEach((l, i) => ctx.fillText(l, W / 2, 1512 + i * f.size * 1.3));
  ctx.globalAlpha = seg(t, 3 * B, 3.6 * B); if ('letterSpacing' in ctx) ctx.letterSpacing = '4px'; ctx.font = F.mono(24); ctx.fillText(sc.counter, W / 2, 1585 + (f.lines.length - 1) * f.size * 1.3); if ('letterSpacing' in ctx) ctx.letterSpacing = '0px'; ctx.restore();
  if (sc.line) lineBand(ctx, sc.line, seg(t, burst + 1.2 * B, burst + 2.2 * B), 'blue', 1680);
};

/* a print that slides in across the snow and lands with a puff */
function slideIn(t, t0, dur, from, to) { const u = clamp((t - t0) / dur); const e = E.out(u); return { x: lerp(from[0], to[0], e), y: lerp(from[1], to[1], e), r: lerp(from[2], to[2], e), u }; }
function groove(ctx, from, pos, lt, w) { if (lt <= 0 || lt > 3) return; ctx.save(); ctx.globalAlpha = .22 * (1 - lt / 3); ctx.strokeStyle = 'rgba(70,95,140,1)'; ctx.lineWidth = w; ctx.lineCap = 'round'; ctx.filter = 'blur(14px)'; ctx.beginPath(); ctx.moveTo(lerp(from[0], pos.x, .35), lerp(from[1], pos.y, .35)); ctx.lineTo(pos.x, pos.y); ctx.stroke(); ctx.restore(); }
function paperPrint(ctx, key, w, h, b) { ctx.save(); ctx.shadowColor = 'rgba(40,60,100,0.3)'; ctx.shadowBlur = 26; ctx.shadowOffsetY = 12; ctx.fillStyle = '#F6F5F0'; ctx.fillRect(-w / 2, -h / 2, w, h); ctx.restore(); cover(ctx, img(key), -w / 2 + b, -h / 2 + b, w - 2 * b, h - 2 * b); }
function strip2(ctx, q, text, a) { if (a <= 0) return; const st = quad(q); ctx.save(); ctx.globalAlpha = a; ctx.translate(0, (1 - E.out(a)) * 30); ctx.shadowColor = 'rgba(30,50,90,0.18)'; ctx.shadowBlur = 10; ctx.shadowOffsetY = 3; ctx.fillStyle = '#EFEEE8'; ctx.fillRect(st.cx - st.w / 2, st.cy - st.h / 2, st.w, st.h); ctx.shadowColor = 'transparent'; const f = fit(ctx, text, F.mono, st.w - 30, 1, 30, 20); ctx.font = F.mono(f.size); ctx.fillStyle = '#2B2F3A'; ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; ctx.fillText(f.lines.join(' '), st.cx, st.cy + 1); ctx.restore(); }

/* pair on 03 — both prints slide in, the frozen one cracks on b2.5 and is clear by b3.1 */
S.pair = function (ctx, sc, t, B, film, o) {
  if (o.reduce || !has('p03_single')) return S1.pair(ctx, sc, t, B, film, o);
  const c = camOf(sc, t, B, o); const crack = 2.5 * B, sh = 2.9 * B;
  withCam(ctx, c, 1, () => full(ctx, 'p03_single'));
  withCam(ctx, c, 1.12, () => sc.photos.forEach((p, i) => { const Q = quad(SLOTS.pair[i]); const land = (.75 + i * .75) * B; const from = i ? [W + 420, Q.cy + 180, .45] : [-420, Q.cy + 140, -.5]; const pos = slideIn(t, land - .7 * B, .7 * B, from, [Q.cx, Q.cy, i ? .012 : -.012]); if (pos.u <= 0) return;
    groove(ctx, from, pos, (t - land + .7 * B) / B, Q.w * .8);
    ctx.save(); ctx.translate(pos.x, pos.y); ctx.rotate(pos.r); paperPrint(ctx, p.img, Q.w, Q.h, 14);
    if (i === sc.frozenIdx) { iceSlab(ctx, p.img, -Q.w / 2, -Q.h / 2, Q.w, Q.h, t, { seed: 'pr' + sc.idx, crack: seg(t, crack, sh), shatter: seg(t, sh, sh + .6 * B), ix: .5, iy: .5 }); }
    ctx.restore();
    if (i === sc.frozenIdx && t > sh) shardsOnSnow(ctx, 'ps' + sc.idx, Q.cx - Q.w / 2, Q.cy + Q.h / 2 + 70, Q.w, (t - sh) / B, o.T);
    puff(ctx, 'pp' + sc.idx + i, (t - land) / (1.1 * B), Q.cx + (i ? -1 : 1) * Q.w * .3, Q.cy + Q.h / 2, 170, true, i ? -1 : 1);
    strip2(ctx, SLOTS.pairStrips[i], capOrTime(p), i === sc.frozenIdx ? seg(t, sh, sh + .5 * B) : seg(t, land, land + .5 * B)); }));
  ambient(ctx, sc, t, B, film, o, c);
  if (sc.line) lineBand(ctx, sc.line, seg(t, sh + .6 * B, sh + 1.6 * B), 'snow', 1560);
};
/* frozen photo — slides in (lands b1), frost b1–1.8, crack b1.8–2.2, clear by b2.8 */
S.frozen = function (ctx, sc, t, B, film, o) {
  if (o.reduce || !has('p03_single')) return S1.frozen(ctx, sc, t, B, film, o);
  const c = camOf(sc, t, B, o); const p = sc.photos[0]; const ar = aspectOf(p.img); const w = ar > 1 ? 840 : 640, h = Math.min(1000, w / ar); const pw = w + 32, ph = h + 32; const cx = W / 2, cy = 330 + 500;
  const land = 1 * B, crack = 1.8 * B, sh = 2.2 * B;
  withCam(ctx, c, 1, () => full(ctx, 'p03_single'));
  withCam(ctx, c, 1.12, () => {
    const from = [W + 520, cy + 420, .55]; const pos = slideIn(t, 0, land, from, [cx, cy, -.015]);
    groove(ctx, from, pos, t / B, pw * .8);
    ctx.save(); ctx.translate(pos.x, pos.y); ctx.rotate(pos.r); paperPrint(ctx, p.img, pw, ph, 16);
    ctx.save(); ctx.beginPath(); ctx.rect(-w / 2, -h / 2, w, h); ctx.clip(); ctx.translate(-w / 2, -h / 2); ctx.scale(w / W, h / H); if (t < crack) frostGrow(ctx, 'fzg' + sc.idx, 'border', seg(t, land, crack), .95); ctx.restore();
    iceSlab(ctx, p.img, -w / 2, -h / 2, w, h, t, { seed: 'fz' + sc.idx, crack: seg(t, crack, sh), shatter: seg(t, sh, sh + .6 * B), frost: seg(t, land * .6, crack) });
    ctx.restore();
    puff(ctx, 'fzp' + sc.idx, (t - land) / (1.1 * B), cx + pw * .3, cy + ph / 2, 220, true, -1);
    if (t > sh) shardsOnSnow(ctx, 'fs' + sc.idx, cx - w / 2, cy + ph / 2 + 10, w, (t - sh) / B, o.T);
    // label strip lands with the reveal; its text is the caption, or the time when uncaptioned (never empty)
    const la = seg(t, sh + .2 * B, sh + .7 * B); if (la > 0) { ctx.save(); ctx.globalAlpha = la; ctx.translate(0, (1 - E.out(la)) * 40); labelStrip(ctx, cx - pw / 2, cy + ph / 2 + 50, pw, capOrTime(p) || p.time || '', !p.caption); ctx.restore(); }
  });
  ambient(ctx, sc, t, B, film, o, c);
  if (sc.line) lineBand(ctx, sc.line, seg(t, sh + .6 * B, sh + 1.6 * B), 'snow', cy + ph / 2 + 170);
};

/* scattered — prints fly in from the edges and slide across the snow, one landing per beat */
S.scattered = function (ctx, sc, t, B, film, o) {
  if (o.reduce) return S1.scattered(ctx, sc, t, B, film, o);
  const c = camOf(sc, t, B, o); withCam(ctx, c, 1, () => { if (!plate(ctx, 'snow_fresh_topdown')) snowSurface(ctx, 'day', 2); sparkle(ctx, o.T, 'scs', 70); });
  const n = sc.photos.length, L = SCAT[n] || SCAT[6]; const w = n >= 5 ? 440 : 470;
  withCam(ctx, c, 1.3, () => sc.photos.forEach((p, i) => { const land = (1 + i) * B; const [tx, ty, tr] = L[i]; const side = i % 3 === 0 ? -1 : i % 3 === 1 ? 1 : 0; const from = side ? [tx + side * 900, ty + 260, tr + side * .7] : [tx + 200, H + 450, tr - .6];
    const pos = slideIn(t, land - .8 * B, .8 * B, from, [tx, ty, tr]); if (pos.u <= 0) return; groove(ctx, from, pos, (t - land + .8 * B) / B, w * .7);
    print(ctx, p.img, pos.x, pos.y, w, pos.r, { caption: capOrTime(p), capSize: 54, shadow: 18 + 18 * (1 - pos.u), flakes: t - land, seed: 'sc' + sc.idx + i });
    puff(ctx, 'scp' + sc.idx + i, (t - land) / (1.1 * B), tx - side * w * .4, ty + w * .5, 150, true, -side); }));
  ambient(ctx, sc, t, B, film, o, c);
  if (sc.line) lineBand(ctx, sc.line, seg(t, (n + 1) * B, (n + 2) * B), 'snow', 1760);
};

/* icicle line — prints drop onto their pegs and swing like pendulums (gusts push them) */
S.icicle = function (ctx, sc, t, B, film, o) {
  if (o.reduce || !has('p08_bare')) return S1.icicle(ctx, sc, t, B, film, o);
  const c = camOf(sc, t, B, o); const n = sc.photos.length; const sp = 340, lineY = 823; const amp = n >= 5 ? 190 : n === 4 ? 110 : 40; const u = E.sine(clamp(t / sc.dur)); const panX = lerp(amp, -amp, u);
  const cP = Object.assign({}, c, { x: panX * .35 }), cL = Object.assign({}, c, { x: panX });
  withCam(ctx, cP, 1, () => { full(ctx, 'p08_bare'); { const mg = ctx.createLinearGradient(0, 560, 0, 760); mg.addColorStop(0, 'rgba(214,228,240,0)'); mg.addColorStop(.5, 'rgba(214,228,240,0.55)'); mg.addColorStop(1, 'rgba(214,228,240,0)'); ctx.fillStyle = mg; ctx.fillRect(-200, 560, W + 400, 200); } TIPS.forEach((tp, i) => { const per = 1.8 + rnd('tip', i) * 2.6, ph = (o.T + rnd('tph', i) * per) % per; if (ph < 1.1) { const dy = tp[1] + 6 + 1100 * ph * ph * .5; ctx.fillStyle = `rgba(235,245,255,${clamp(1 - ph / 1.1) * .85})`; ctx.beginPath(); ctx.ellipse(tp[0], dy, 6, 11, 0, 0, 7); ctx.fill(); } }); sparkle(ctx, o.T, 'ics', 24, [0, 30, W, 620]); });
  const g = gustEnv(film, o.T);
  withCam(ctx, cL, 1, () => {
    const x0 = W / 2 - (n - 1) * sp / 2; const px = i => x0 + i * sp; const sag = 26;
    ctx.strokeStyle = '#9A7B58'; ctx.lineWidth = 3.4; ctx.beginPath(); ctx.moveTo(-600, lineY - 30); for (let i = 0; i < n; i++) ctx.quadraticCurveTo(px(i) - sp / 2, lineY + sag, px(i), lineY); ctx.quadraticCurveTo(px(n - 1) + sp / 2, lineY + sag, W + 600, lineY - 30); ctx.stroke();
    sc.photos.forEach((p, i) => { const land = (.5 + i * .75) * B; const lt = t - land; const drop = lt < 0 ? -1 : 1; if (lt < -.45 * B) return;
      let yoff = 0, ang; if (lt < 0) { const u2 = 1 + lt / (.45 * B); yoff = -520 * (1 - E.in(u2)); ang = (i % 2 ? .2 : -.2); }
      else { const th0 = (i % 2 ? .3 : -.3); ang = th0 * Math.exp(-.9 * lt) * Math.cos(2 * Math.PI * lt / 1.15) + .035 * Math.sin(o.T * 1.3 + i * 1.7) + (g ? .14 * g.e * g.dir : 0); }
      ctx.save(); ctx.translate(px(i), lineY + yoff); ctx.rotate(ang); print(ctx, p.img, 0, 268, 300, 0, { caption: capOrTime(p), capSize: 44, shadow: 18 });
      ctx.fillStyle = '#A88560'; rr(ctx, -14, -50, 28, 92, 5); ctx.fill(); ctx.fillStyle = 'rgba(0,0,0,0.22)'; ctx.fillRect(-2, -46, 4, 84); ctx.restore(); });
  });
  ambient(ctx, sc, t, B, film, o, c);
  if (sc.line) lineBand(ctx, sc.line, seg(t, 1.5 * B, 2.5 * B), 'blue', 1520);
};

/* film strip — the film runs through the strip's windows, advancing on the beat */
function stripStep(n) { return n > 8 ? .5 : .75; }
S.strip = function (ctx, sc, t, B, film, o) {
  if (o.reduce || !has('p01')) return S1.strip(ctx, sc, t, B, film, o);
  const c = camOf(sc, t, B, o); const n = sc.photos.length; const sB = stripStep(n) * B; const st = Math.max(0, t / sB - 1); const k = Math.floor(st); const off = -5 + k + E.out(clamp((st - k) / .4));
  const Qs = SLOTS.strip.map(quad); const c0 = [Qs[0].cx, Qs[0].cy], d = [Qs[1].cx - Qs[0].cx, Qs[1].cy - Qs[0].cy]; const a = Qs[0].a, fw = Qs[0].w + 12;
  withCam(ctx, c, 1, () => {
    ctx.fillStyle = '#c9d6e3'; ctx.fillRect(0, 0, W, H);
    ctx.save(); ctx.beginPath(); SLOTS.strip.forEach(q => { q.forEach((pt, i) => i ? ctx.lineTo(pt[0], pt[1]) : ctx.moveTo(pt[0], pt[1])); ctx.closePath(); }); ctx.clip();
    for (let j = Math.floor(off) - 1; j <= Math.ceil(off) + 6; j++) { const kk = j - off; const x = c0[0] + d[0] * kk, y = c0[1] + d[1] * kk; ctx.save(); ctx.translate(x, y); ctx.rotate(a);
      if (j >= 0 && j < n) cover(ctx, img(sc.photos[j].img), -fw / 2, -fw / 2, fw, fw, 1.04); else { ctx.fillStyle = '#DCE6F0'; ctx.fillRect(-fw / 2, -fw / 2, fw, fw); ctx.globalAlpha = .85; ctx.drawImage(frostCanvas('stripf' + (((j % 5) + 5) % 5), 'full', .55), -fw / 2, -fw / 2, fw, fw); }
      ctx.restore(); }
    ctx.restore();
    full(ctx, 'p01');
  });
  const lp = .08 + .1 * pulse(o.T, B, 3); ctx.save(); ctx.globalCompositeOperation = 'screen'; const lg = ctx.createRadialGradient(900, 900, 250, 900, 900, 560); lg.addColorStop(0, 'rgba(255,200,140,0)'); lg.addColorStop(.85, `rgba(255,210,150,${lp})`); lg.addColorStop(1, 'rgba(255,255,255,0)'); ctx.fillStyle = lg; ctx.fillRect(0, 0, W, H); ctx.restore();
  ambient(ctx, sc, t, B, film, o, c);
  const mid = Math.round(off + 2); const cp = sc.photos[mid]; if (cp && cp.caption) { ctx.save(); ctx.globalAlpha = clamp(1 - Math.abs(off + 2 - mid) * 3); const f = fit(ctx, cp.caption, F.marker, 520, 2, 58, 40); ctx.font = F.marker(f.size); ctx.fillStyle = C.ink; ctx.textAlign = 'right'; ctx.shadowColor = 'rgba(255,255,255,0.9)'; ctx.shadowBlur = 12; f.lines.forEach((l, i) => ctx.fillText(l, 1020, 1500 + i * f.size * 1.1)); ctx.restore(); }
  if (sc.line) lineBand(ctx, sc.line, seg(t, 1.5 * B, 2.5 * B), 'snow', 1700);
};

/* frosted window — a finger wipes each patch in three strokes; the photo slides in behind the glass */
function wipePath(cx, cy, rx, ry) { return [[cx - rx * 1.15, cy - ry * .55], [cx + rx * 1.1, cy - ry * .5], [cx - rx * 1.05, cy], [cx + rx * 1.05, cy + ry * .05], [cx - rx * .95, cy + ry * .55], [cx + rx * .95, cy + ry * .6]]; }
function partial(path, p) { const L = []; let tot = 0; for (let i = 1; i < path.length; i++) { const d = Math.hypot(path[i][0] - path[i - 1][0], path[i][1] - path[i - 1][1]); L.push(d); tot += d; } let rem = tot * p; const out = [path[0]]; for (let i = 1; i < path.length; i++) { if (rem >= L[i - 1]) { out.push(path[i]); rem -= L[i - 1]; } else { const f = rem / L[i - 1]; out.push([lerp(path[i - 1][0], path[i][0], f), lerp(path[i - 1][1], path[i][1], f)]); break; } } return out; }
function wipedPatch(ctx, key, e, wp, t, lt, seed, big) {
  const [cx, cy, rx, ry, rot] = e; const R = rot * Math.PI / 180; const dx = (1 - E.out(clamp(wp * 1.2))) * 90;
  const draw = (x) => { x.save(); if (big) blobPath(x, cx, cy, rx, ry, 'note', .06); else { x.beginPath(); x.ellipse(cx, cy, rx + 6, ry + 6, R, 0, 7); } x.clip(); cover(x, img(key), cx - rx - 20 + dx, cy - ry - 20, rx * 2 + 40, ry * 2 + 40, 1.04 + .08 * clamp(lt / 6)); x.restore();
    if (big) { x.save(); blobPath(x, cx, cy, rx, ry, 'note', .06); x.lineWidth = 26; x.strokeStyle = 'rgba(30,42,60,0.55)'; x.filter = 'blur(9px)'; x.stroke(); x.filter = 'none'; x.restore(); }
    else { x.save(); x.beginPath(); x.ellipse(cx, cy, rx * 1.45, ry * 1.5 + 130, 0, 0, 7); x.clip(); x.drawImage(PLATES.p09, 0, 0, W, H); x.restore(); } };
  if (wp >= 1) { draw(ctx); }
  else if (wp > 0) { const m = scratch('wipe', ctx); draw(m); const pts = partial(wipePath(cx, cy, rx, ry), wp); const mk = scratch('wipem', ctx); mk.lineCap = 'round'; mk.lineJoin = 'round'; mk.lineWidth = ry * .95; mk.beginPath(); pts.forEach((q, i) => i ? mk.lineTo(q[0], q[1]) : mk.moveTo(q[0], q[1])); mk.stroke(); m.globalCompositeOperation = 'destination-in'; m.setTransform(1, 0, 0, 1, 0, 0); m.drawImage(mk.canvas, 0, 0); ctx.drawImage(m.canvas, 0, 0, W, H);
    const h = pts[pts.length - 1]; const g = ctx.createRadialGradient(h[0], h[1], 0, h[0], h[1], ry * .55); g.addColorStop(0, 'rgba(255,255,255,0.28)'); g.addColorStop(.6, 'rgba(40,60,90,0.18)'); g.addColorStop(1, 'rgba(40,60,90,0)'); ctx.fillStyle = g; ctx.beginPath(); ctx.arc(h[0], h[1], ry * .55, 0, 7); ctx.fill(); }
  if (wp > .6) for (let d = 0; d < 3; d++) { const per = 2.4 + rnd(seed, d) * 2; const ph = ((lt + rnd(seed, d, 'p') * per) % per) / per; const dx2 = cx + (d - 1) * rx * .55 + rnd(seed, d, 'x') * 20; const y0 = cy + ry * .9, y1 = y0 + 60 + ph * (180 + rnd(seed, d, 'l') * 200); ctx.strokeStyle = 'rgba(40,60,90,0.28)'; ctx.lineWidth = 5; ctx.lineCap = 'round'; ctx.beginPath(); ctx.moveTo(dx2, y0); ctx.lineTo(dx2 + 2, y1); ctx.stroke(); ctx.fillStyle = 'rgba(230,240,250,0.7)'; ctx.beginPath(); ctx.ellipse(dx2 + 2, y1, 6, 9, 0, 0, 7); ctx.fill(); }
}
S.window = function (ctx, sc, t, B, film, o) {
  if (sc.type === 'note') return S.note(ctx, sc, t, B, film, o);
  if (o.reduce || !has('p09') || !has('p09_frost')) return S1.window(ctx, sc, t, B, film, o);
  const c = camOf(sc, t, B, o); const n = Math.min(6, sc.photos.length); const step = 1.25;
  withCam(ctx, c, 1, () => { full(ctx, 'p09_frost');
    WIN_ORDER[n].forEach((bi, i) => { const e = SLOTS.window[bi]; const p = sc.photos[i]; const t0 = (.5 + i * step) * B; const wp = seg(t, t0, t0 + .8 * B); if (wp <= 0) return; wipedPatch(ctx, p.img, e, wp, t, t - t0, 'wd' + bi, false);
      if (p.caption) { const f = fit(ctx, p.caption, F.hand, e[2] * 2.2, 2, 64, 44); ctx.font = F.hand(f.size); revealText(ctx, f, F.hand, e[0], e[1] + e[3] + 105, f.size * 1.02, 'center', seg(t, t0 + .8 * B, t0 + 1.4 * B), (cc, l, x, y) => fingerInk(cc, l, x, y, f.size, 'rgba(38,58,88,0.72)')); } });
  });
  ambient(ctx, sc, t, B, film, o, c, { density: .55, breath: [100, 300, 880, 1300] });
  if (sc.line) lineBand(ctx, sc.line, seg(t, 1.6 * B, 2.6 * B), 'blue', 1720);
};
/* note page — wipe b0.5–1.3, the line is written in 2 s, then the photo keeps zooming under falling snow */
S.note = function (ctx, sc, t, B, film, o) {
  if (o.reduce || !has('p09_frost')) return S1.note(ctx, sc, t, B, film, o);
  const c = camOf(sc, t, B, o); const p = sc.photos[0]; const t0 = .5 * B; const wp = seg(t, t0, t0 + .8 * B);
  withCam(ctx, c, 1, () => { full(ctx, 'p09_frost'); if (wp > 0) wipedPatch(ctx, p.img, [540, 660, 400, 330, 0], wp, t, t - t0, 'nd', true); });
  ambient(ctx, sc, t, B, film, o, c, { density: .9, breath: [100, 1100, 880, 600], glint: [140, 330, 800, 660] });
  const ff = fit(ctx, sc.line, F.hand, 920, 3, 108, 64); ctx.font = F.hand(ff.size);
  revealText(ctx, ff, F.hand, W / 2, 1240, ff.size * 1.08, 'center', seg(t, 1.4 * B, 1.4 * B + 2.0), (cc, l, x, y) => fingerInk(cc, l, x, y, ff.size, 'rgba(30,48,78,0.8)'));
};

/* warm evening — prints fall like snowflakes, swaying; lamp glow pulses on the beat */
S.warm = function (ctx, sc, t, B, film, o) {
  if (o.reduce || !has('p10')) return S1.warm(ctx, sc, t, B, film, o);
  const c = camOf(sc, t, B, o); withCam(ctx, c, 1, () => { full(ctx, 'p10'); const lp = .25 + .35 * pulse(o.T, B, 3); const g = ctx.createRadialGradient(84, 1736, 0, 84, 1736, 420); g.addColorStop(0, `rgba(255,180,95,${lp})`); g.addColorStop(1, 'rgba(255,160,80,0)'); ctx.fillStyle = g; ctx.fillRect(0, 1300, 520, 620); steam(ctx, 548, 1560, o.T, 'mug10', .45); });
  withCam(ctx, c, 1.3, () => sc.photos.forEach((p, i) => { const L = WARM_SLOTS[i % 4]; const t0 = i * 1.1 * B; const lt = t - t0; if (lt < 0) return; const ar = clamp(aspectOf(p.img), .75, 1.45);
    const fallIn = E.out(clamp(lt / (1.3 * B))); const y = L[1] - (1 - fallIn) * 900 + lt * 26; const x = L[0] + Math.sin(lt * 1.6 + i) * 38 * (1 - fallIn * .5); const rot = L[2] + Math.cos(lt * 1.6 + i) * .14 * (1 - fallIn * .4);
    print(ctx, p.img, x, y, L[3], rot, { style: 'thin', ar, alpha: clamp(lt / (.4 * B)), paper: '#D9CBB6', rim: 'rgba(255,180,100,0.45)', shadow: 30, shadowCol: 'rgba(0,0,0,0.55)', warm: 'rgba(255,160,80,0.10)' });
    if (p.caption) { ctx.save(); ctx.globalAlpha = fallIn; const f = fit(ctx, p.caption, F.marker, 420, 1, 46, 32); ctx.font = F.marker(f.size); ctx.fillStyle = C.cream; ctx.textAlign = 'center'; ctx.shadowColor = 'rgba(0,0,0,0.7)'; ctx.shadowBlur = 10; ctx.fillText(f.lines[0], x, y + L[3] / ar / 2 + 66); ctx.restore(); } }));
  ambient(ctx, sc, t, B, film, o, c, { density: .8, glint: [60, 120, 960, 900] });
  if (sc.line) { ctx.save(); ctx.globalAlpha = seg(t, 1.5 * B, 2.5 * B); const f = fit(ctx, sc.line, F.serif, 900, 3, 66, 46); ctx.font = F.serif(f.size); ctx.fillStyle = C.cream; ctx.textAlign = 'center'; ctx.shadowColor = 'rgba(0,0,0,0.7)'; ctx.shadowBlur = 20; f.lines.forEach((l, i) => ctx.fillText(l, W / 2, 130 + i * f.size * 1.15)); ctx.restore(); }
};

/* finale — prints spiral in while the flake spins, two arms land per beat */
S.finale = function (ctx, sc, t, B, film, o) {
  if (o.reduce || !has('p06')) return S1.finale(ctx, sc, t, B, film, o);
  const c = camOf(sc, t, B, o); withCam(ctx, c, 1, () => full(ctx, 'p06'));
  const all = sc.photos, Lf = flakeLayout(all.length); const cx = W / 2, cy = 960; const spin = 1.6 * (1 - E.out(seg(t, 0, 3.6 * B))) + .07 * o.T;
  withCam(ctx, c, 1.15, () => {
    ctx.save(); ctx.translate(cx, cy); ctx.rotate(spin);
    const hp = E.out(seg(t, 3 * B, 3.8 * B)); const hr = Lf.unit * .62 * (1 + .06 * barPulse(o.T, B)); ctx.save(); ctx.globalAlpha = hp; const hg = ctx.createRadialGradient(0, 0, 0, 0, 0, hr * 2.4); hg.addColorStop(0, `rgba(255,240,215,${.7 + .3 * pulse(o.T, B, 3)})`); hg.addColorStop(1, 'rgba(255,240,215,0)'); ctx.fillStyle = hg; ctx.beginPath(); ctx.arc(0, 0, hr * 2.4, 0, 7); ctx.fill(); ctx.beginPath(); for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3 + Math.PI / 6; ctx.lineTo(Math.cos(a) * hr, Math.sin(a) * hr); } ctx.closePath(); ctx.fillStyle = 'rgba(210,228,245,0.85)'; ctx.fill(); ctx.strokeStyle = 'rgba(255,255,255,0.95)'; ctx.lineWidth = 5; ctx.stroke(); ctx.rotate(-spin); balloon(ctx, 0, -hr * .08, hr * .55, 'glass', o.T, { glow: 1.4 + .6 * pulse(o.T, B, 3) }); ctx.restore();
    Lf.items.forEach((it, i) => { const p = all[i]; const land = (.5 + Math.floor(it.arm / 2) * 1 + it.j * .06) * B; const lt = (t - land + 1.1 * B) / (1.1 * B); if (lt <= 0) return; const e = E.out(clamp(lt)); const r1 = Math.hypot(it.x, it.y), a1 = Math.atan2(it.y, it.x); const r = lerp(1500, r1, e), a = a1 + 2.4 * (1 - e); print(ctx, p.img, Math.cos(a) * r, Math.sin(a) * r, it.size, it.rot + 1.8 * (1 - e), { shadow: 12, alpha: clamp(lt * 3) }); });
    ctx.restore();
  });
  withCam(ctx, c, 1.5, () => Lf.strays.forEach((s, j) => { const p = all[Lf.items.length + j]; const fp = E.out(seg(t, (j * .3) * B, (j * .3 + 1.6) * B)); print(ctx, p.img, s.x + (1 - fp) * (s.x < W / 2 ? -500 : 500), s.y + o.T * 0 + t * 16, s.size, s.rot + Math.sin(o.T * .7 + j) * .08, { shadow: 30, alpha: fp }); }));
  ambient(ctx, sc, t, B, film, o, c, { density: .6 + .8 * seg(t, 5 * B, 8 * B) });
};
/* ending — name pressed word by word on the beats; the balloon makes its last flight (film.flights) */
S.ending = function (ctx, sc, t, B, film, o) {
  if (o.reduce || !has('p05_trail')) return S1.ending(ctx, sc, t, B, film, o);
  const c = camOf(sc, t, B, o);
  withCam(ctx, c, 1, () => { full(ctx, 'p05_trail'); sparkle(ctx, o.T, 'd5', 40);
    const f = fit(ctx, film.name, F.hand, 760, 3, 132, 80); const words = f.lines; ctx.font = F.hand(f.size);
    words.forEach((l, i) => { const lt = (t - (.5 + i) * B) / B; popText(ctx, lt, 640, 1060 + i * f.size * 1.05, () => { ctx.textAlign = 'center'; pressed(ctx, l, 640, 1060 + i * f.size * 1.05, f.size, 'rgba(26,48,90,0.95)'); }); puff(ctx, 'en' + i, lt, 640, 1060 + i * f.size * 1.05, 260, true); });
    const yd = 1060 + (words.length - 1) * f.size * 1.05 + 110; const dl = (t - (.5 + words.length) * B) / B; popText(ctx, dl, 640, yd, () => pressedBlock(ctx, film.dateLabel, 640, yd, 760, 60, 40, 1, 'center', 1, 'rgba(30,55,100,0.9)'));
    ctx.save(); ctx.globalAlpha = seg(t, (1.5 + words.length) * B, (2.2 + words.length) * B); const fc = fit(ctx, film.countsLabel, F.mono, 820, 2, 34, 24); ctx.font = F.mono(fc.size); ctx.textAlign = 'center'; ctx.fillStyle = 'rgba(16,32,64,0.95)'; ctx.shadowColor = 'rgba(255,255,255,0.7)'; ctx.shadowBlur = 8; fc.lines.forEach((l, i) => ctx.fillText(l, 620, yd + 120 + i * fc.size * 1.4)); ctx.restore(); });
  ambient(ctx, sc, t, B, film, o, c, { density: .7 * (1 - seg(t, 5 * B, sc.beats * B) * .6) });
  ctx.save(); ctx.globalAlpha = seg(t, 4 * B, 5 * B); const g = ctx.createLinearGradient(0, 1600, 0, 1920); g.addColorStop(0, 'rgba(14,26,52,0)'); g.addColorStop(.35, 'rgba(14,26,52,0.55)'); g.addColorStop(1, 'rgba(14,26,52,0.7)'); ctx.fillStyle = g; ctx.fillRect(0, 1600, W, 320); balloon(ctx, W / 2 - 150, 1772, 28, 'mark', o.T, { col: C.cream, flame: true }); ctx.font = F.serifUp(56); ctx.fillStyle = C.cream; ctx.textAlign = 'left'; ctx.fillText('Storyni', W / 2 - 108, 1792); ctx.font = F.serif(38); ctx.textAlign = 'center'; ctx.fillText(film.signature, W / 2, 1856); ctx.restore();
};

/* --- 4. the balloon character: one flight per scene change + a last flight in the ending --- */
function bez(p, u) { const m = 1 - u; return [m * m * m * p[0][0] + 3 * m * m * u * p[1][0] + 3 * m * u * u * p[2][0] + u * u * u * p[3][0], m * m * m * p[0][1] + 3 * m * m * u * p[1][1] + 3 * m * u * u * p[2][1] + u * u * u * p[3][1]]; }
function drawFlight(ctx, f, T, B, light) {
  const u = clamp((T - f.t0) / (f.t1 - f.t0)); if (u <= 0 || u >= 1) return; const e = E.inOut(u); const q = bez(f.p, e), q2 = bez(f.p, Math.min(1, e + .01)); const tilt = Math.atan2(q2[1] - q[1], q2[0] - q[0]);
  const s = f.r * lerp(f.s0, f.s1, e) * (1 + .12 * Math.sin(Math.PI * u)); const a = f.fade ? clamp(Math.min(u * 6, (1 - u) * 4)) : 1;
  for (let i = 1; i <= 6; i++) { const qq = bez(f.p, Math.max(0, e - i * .018)); ctx.fillStyle = `rgba(255,210,150,${.35 * a * (1 - i / 7)})`; ctx.beginPath(); ctx.arc(qq[0], qq[1] + s * .8, 3 + (6 - i) * .6, 0, 7); ctx.fill(); }
  ctx.save(); ctx.globalAlpha = a; ctx.translate(q[0], q[1]); ctx.rotate(.06 * Math.sin(T * 2.1) + Math.cos(tilt) * .1);
  ctx.save(); ctx.filter = 'blur(10px)'; ctx.globalAlpha = a * (light ? .35 : .2); ctx.fillStyle = '#1E3157'; ctx.beginPath(); ctx.ellipse(10, 18, s * .8, s * 1.0, 0, 0, 7); ctx.fill(); ctx.restore();
  balloon(ctx, 0, 0, s, 'glass', T, { glow: 1.2 + .6 * pulse(T, B, 3) }); if (light) { ctx.save(); ctx.scale(s, s); balloonPath(ctx); ctx.restore(); ctx.strokeStyle = 'rgba(30,50,90,0.35)'; ctx.lineWidth = 2; ctx.stroke(); }
  ctx.restore();
}

/* --- 5. themed transitions (cut on the new scene's first beat) --- */
const TR = { gust: [.75, .75], frost: [1, 1], breath: [.75, 1], shatter: [.25, 1.1], fade: [.5, 0] };
function pickTransition(prev, next, last, k) {
  const ok = x => x !== last; let pick;
  if (next.type === 'footprints' || next.type === 'snowday') pick = 'gust';
  else if (REVEALS.has(prev.type)) pick = 'shatter';
  else if (['window', 'note', 'list', 'ending'].includes(next.type)) pick = 'breath';
  else if (REVEALS.has(next.type) || next.type === 'finale') pick = 'frost';
  if (!pick || !ok(pick)) { const cyc = ['gust', 'breath', 'frost', 'shatter'].filter(ok); pick = cyc[k % cyc.length]; }
  return pick;
}
function planMotion(film) {
  const B = film.beat, sc = film.scenes; film.trans = []; let last = null;
  for (let k = 1; k < sc.length; k++) { const type = pickTransition(sc[k - 1], sc[k], last, k); last = type; film.trans.push({ k, cut: sc[k].start, type, pre: TR[type][0] * B, post: TR[type][1] * B, dir: k % 2 ? 1 : -1, seed: 'tr' + k }); }
  film.gusts = []; const bars = Math.floor(film.duration / (4 * B));
  for (let m = 1; m < bars; m++) if (rnd('gust', m) < .3) film.gusts.push({ t0: m * 4 * B, d: 2 * B, dir: rnd('gd', m) < .5 ? -1 : 1, A: 520 });
  film.trans.filter(x => x.type === 'gust').forEach(x => film.gusts.push({ t0: x.cut - x.pre, d: x.pre + x.post, dir: x.dir, A: 900 }));
  film.gusts.sort((a, b) => a.t0 - b.t0); film.gusts = film.gusts.filter((g, i, a) => !i || g.t0 >= a[i - 1].t0 + a[i - 1].d);
  film.flights = film.trans.filter(x => sc[x.k].type !== 'ending').map((x) => { const k = x.k, t0 = x.cut - 1.25 * B, t1 = x.cut + 1.75 * B; if (k === 1) return { k, t0, t1, r: 210, s0: 1, s1: .45, p: [[BAL0[0], BAL0[1]], [BAL0[0] + 60, BAL0[1] - 300], [W * .85, 260], [W + 220, 60]] };
    const dir = x.dir, y0 = 380 + rnd('fy', k) * 700, y1 = y0 - 150 - rnd('fy1', k) * 250; const xa = dir > 0 ? -200 : W + 200, xb = dir > 0 ? W + 200 : -200; return { k, t0, t1, r: 82, s0: .85, s1: 1.05, p: [[xa, y0], [lerp(xa, xb, .33), y0 - 220], [lerp(xa, xb, .66), y1 - 160], [xb, y1]] }; });
  const end = sc[sc.length - 1]; if (end.type === 'ending') film.flights.push({ k: sc.length - 1, t0: end.start + 2.5 * B, t1: end.start + 6.5 * B, r: 90, s0: 1, s1: .25, fade: true, p: [[230, 1560], [300, 1100], [620, 640], [790, 420]] });
}
function frostLayer(ctx, p, seed) { const m = scratch('frl', ctx); m.fillStyle = `rgba(228,237,246,${.92 * clamp(p * 1.2)})`; m.fillRect(0, 0, W, H); m.save(); m.scale(2, 2); drawFern(m, fernSegments(seed, 'full', 540, 960), p, .8, 1); m.restore(); return m; }
function composite(ctx, film, tr, T, o) {
  const B = film.beat; const A = film.scenes[tr.k - 1], Bn = film.scenes[tr.k]; const u = (T - (tr.cut - tr.pre)) / (tr.pre + tr.post);
  const drawA = (c, t) => drawScene(c, film, tr.k - 1, t - A.start, Object.assign({}, o, { T: t })), drawB = (c, t) => drawScene(c, film, tr.k, t - Bn.start, Object.assign({}, o, { T: t }));
  if (o.reduce || tr.type === 'fade') { drawA(ctx, T); if (T > tr.cut - .5 * B) { const x = scratch('tb', ctx); drawB(x, T); ctx.save(); ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalAlpha = E.sine(clamp((T - tr.cut + .5 * B) / (.5 * B))); ctx.drawImage(x.canvas, 0, 0); ctx.restore(); } return; }
  if (tr.type === 'gust') {
    drawA(ctx, T); const x = scratch('tb', ctx); drawB(x, T); const e = lerp(-420, W + 420, E.inOut(clamp(u))); const ex = tr.dir > 0 ? e : W - e;
    const g = x.createLinearGradient(ex - tr.dir * 260, 0, ex + tr.dir * 60, 0); g.addColorStop(0, 'rgba(0,0,0,1)'); g.addColorStop(1, 'rgba(0,0,0,0)'); x.globalCompositeOperation = 'destination-in'; x.fillStyle = g; x.fillRect(0, 0, W, H); blit(ctx, x.canvas);
    const band = Math.sin(Math.PI * clamp(u)); ctx.save(); ctx.globalAlpha = .85 * band; for (let i = 0; i < 9; i++) { const yy = (i / 8) * H + Math.sin(T * 3 + i) * 40; ctx.drawImage(fogSprite(), ex - 260, yy - 260, 520, 520); } ctx.restore();
    gustStreaks(ctx, T - tr.cut + tr.pre, tr.dir, band, true, tr.seed, 26); return;
  }
  if (tr.type === 'frost') {
    if (T < tr.cut) { drawA(ctx, T); const p = E.inOut(seg(T, tr.cut - tr.pre, tr.cut)); const m = frostLayer(ctx, p, tr.seed); const g = m.createRadialGradient(W / 2, H / 2, (1 - p) * 1000, W / 2, H / 2, (1 - p) * 1000 + 420); g.addColorStop(0, 'rgba(0,0,0,0)'); g.addColorStop(1, 'rgba(0,0,0,1)'); m.globalCompositeOperation = 'destination-in'; m.fillStyle = g; m.fillRect(0, 0, W, H); blit(ctx, m.canvas); }
    else { drawB(ctx, T); const mlt = E.out(seg(T, tr.cut, tr.cut + tr.post)); const m = frostLayer(ctx, 1, tr.seed); const g = m.createRadialGradient(W / 2, H * .45, mlt * 1300, W / 2, H * .45, mlt * 1300 + 380); g.addColorStop(0, 'rgba(0,0,0,1)'); g.addColorStop(1, 'rgba(0,0,0,0)'); m.globalCompositeOperation = 'destination-out'; m.fillStyle = g; m.fillRect(0, 0, W, H); m.globalCompositeOperation = 'source-over'; blit(ctx, m.canvas);
      for (let i = 0; i < 14; i++) { const x = rnd(tr.seed, i) * W, y0 = rnd(tr.seed, i, 'y') * H * .7, l = mlt * (200 + rnd(tr.seed, i, 'l') * 500); ctx.strokeStyle = `rgba(235,243,250,${.5 * (1 - mlt)})`; ctx.lineWidth = 6; ctx.beginPath(); ctx.moveTo(x, y0); ctx.lineTo(x + 3, y0 + l); ctx.stroke(); } }
    return;
  }
  if (tr.type === 'breath') {
    const fogA = T < tr.cut ? E.in(seg(T, tr.cut - tr.pre, tr.cut)) : 1 - E.out(seg(T, tr.cut, tr.cut + tr.post));
    if (T < tr.cut) drawA(ctx, T); else drawB(ctx, T);
    const r = T < tr.cut ? lerp(200, 1700, fogA) : 1700 + 300 * seg(T, tr.cut, tr.cut + tr.post); const yy = T < tr.cut ? H * .85 : H * .85 - 200 * seg(T, tr.cut, tr.cut + tr.post);
    ctx.save(); ctx.globalAlpha = Math.min(1, fogA * 1.15); ctx.fillStyle = `rgba(236,242,248,${fogA * .75})`; ctx.fillRect(0, 0, W, H); for (let i = 0; i < 4; i++) ctx.drawImage(fogSprite(), W / 2 - r + (i - 1.5) * 120, yy - r, r * 2, r * 2); ctx.restore(); return;
  }
  if (tr.type === 'shatter') {
    const cs = crackSet(tr.seed, W * (.4 + rnd(tr.seed, 'cx') * .2), H * (.35 + rnd(tr.seed, 'cy') * .3), 1500);
    if (T < tr.cut) { drawA(ctx, T); drawCracks(ctx, cs, E.out(seg(T, tr.cut - tr.pre, tr.cut))); return; }
    drawB(ctx, T); const snap = scratch('snap', ctx); drawA(snap, tr.cut); const sp = seg(T, tr.cut, tr.cut + tr.post); const k = ctx.canvas.width / W;
    cs.shards.forEach((s, i) => { const d = clamp(sp * 1.3 - s.ring * .12 - rnd(tr.seed, i) * .12); if (d >= 1) return; const g = E.in(d); const scx = (s.poly[0][0] + s.poly[2][0]) / 2, scy = (s.poly[0][1] + s.poly[2][1]) / 2; ctx.save(); ctx.globalAlpha = 1 - d * d; ctx.translate(scx + (scx - cs.cx) * .6 * g + s.vx * 120 * g, scy + (scy - cs.cy) * .3 * g + 1500 * g * g); ctx.rotate(s.vr * g * 1.4); ctx.translate(-scx, -scy); ctx.beginPath(); s.poly.forEach((q, j) => j ? ctx.lineTo(q[0], q[1]) : ctx.moveTo(q[0], q[1])); ctx.closePath(); ctx.save(); ctx.clip(); ctx.drawImage(snap.canvas, 0, 0, W, H); ctx.restore(); ctx.strokeStyle = 'rgba(255,255,255,0.9)'; ctx.lineWidth = 2.5; ctx.stroke(); ctx.restore(); });
    const fl = 1 - seg(T, tr.cut, tr.cut + .25 * B); if (fl > 0) { ctx.fillStyle = `rgba(240,246,252,${.4 * fl})`; ctx.fillRect(0, 0, W, H); }
  }
}
function renderFrame2(ctx, T, film, o = {}) {
  const cw = ctx.canvas.width, ch = ctx.canvas.height; ctx.save(); ctx.setTransform(cw / W, 0, 0, ch / H, 0, 0);
  T = clamp(T, 0, film.duration - 1e-3); if (!film.trans) planMotion(film); const B = film.beat; const oo = Object.assign({}, o, { T });
  ctx.fillStyle = '#0d1424'; ctx.fillRect(0, 0, W, H);
  const tr = film.trans.find(x => { const pre = o.reduce ? .5 * B : x.pre, post = o.reduce ? 0 : x.post; return T >= x.cut - pre && T < x.cut + post; });
  if (tr) composite(ctx, film, tr, T, oo); else { const i = sceneAt(film, T); drawScene(ctx, film, i, T - film.scenes[i].start, oo); }
  if (!o.reduce) { const i = sceneAt(film, T); const light = LIGHT[film.scenes[i].type]; for (const f of film.flights) drawFlight(ctx, f, T, B, light); }
  const s = film.scenes[film.scenes.length - 1]; const f = seg(T, s.start + s.dur - .8 * B, s.start + s.dur); if (f > 0) { ctx.fillStyle = `rgba(13,20,36,${f})`; ctx.fillRect(0, 0, W, H); }
  const f0 = 1 - seg(T, 0, .6 * B); if (f0 > 0) { ctx.fillStyle = `rgba(13,20,36,${f0})`; ctx.fillRect(0, 0, W, H); }
  if (o.grain !== false) grain(ctx, T);
  ctx.restore();
}

/* ======================================================================
 *  PLANNER — content → timeline (scene list in beats)
 * ==================================================================== */
const REVEALS = new Set(['hero', 'frozen', 'pair']);
const CAP = { hero: [1, 1], frozen: [1, 1], pair: [2, 2], scattered: [4, 6], icicle: [3, 5], strip: [3, 15], window: [2, 6], warm: [2, 4], note: [1, 1] };
const BEATS = {
  opening: () => 8, list: s => 3 + 1.5 * s.quests.length, snowday: (s, sh) => sh ? 3 : 4, footprints: (s, sh) => sh ? 4 : 5,
  hero: () => 7, frozen: () => 6, pair: () => 7, scattered: s => 3 + s.photos.length, icicle: s => 2.5 + 1.25 * s.photos.length, strip: s => 2 + (s.photos.length + 5) * stripStep(s.photos.length),
  window: s => 2.5 + 1.25 * s.photos.length, warm: s => 3 + 1.4 * s.photos.length, note: () => 7, finale: () => 9, ending: () => 7
};
const LINE_AT = { hero: 4.5, frozen: 3.8, pair: 4.4, scattered: 5, icicle: 2, strip: 2, window: 1.6, note: 1.6, warm: 1.8 };
const TYPES_MULTI = ['scattered', 'icicle', 'strip', 'window', 'warm'];

function fmtTime(min) { const h = Math.floor(min / 60) % 24, m = Math.round(min % 60); return String(h).padStart(2, '0') + ':' + String(m).padStart(2, '0'); }
function todOf(min) { const h = (min / 60) % 24; return h < 10 ? 'dawn' : h < 15 ? 'noon' : h < 18 ? 'dusk' : 'night'; }

function candidates(cl) {
  const n = cl.photos.length; const span = cl.photos[n - 1].t - cl.photos[0].t; const evening = (cl.photos[0].t / 60) % 24 >= 17.5;
  if (n === 1) { const p = cl.photos[0]; return p.q >= .85 ? ['hero', 'frozen'] : ['frozen', 'hero']; }
  if (n === 2) return evening ? ['warm', 'pair'] : ['pair', 'warm'];
  const c = [];
  if (evening && n <= 4) c.push('warm');
  if (n <= 3 || span <= 15) c.push('icicle', 'strip');
  if (n >= 4 && span <= 75) c.push('scattered');
  c.push('window');
  if (n >= 6) c.push('strip');
  if (!c.includes('icicle')) c.push('icicle');
  if (!c.includes('strip')) c.push('strip');
  if (!c.includes('scattered') && n >= 4) c.push('scattered');
  return c.filter(x => CAP[x][0] <= n || x === 'scattered' && n >= 4);
}

function plan(mem, opt = {}) {
  const bpm = (mem.music && mem.music.bpm) || 90, B = 60 / bpm; const L = LABELS[mem.locale || 'en'];
  const photos = mem.photos.slice().sort((a, b) => a.t - b.t); photos.forEach(p => { p.time = fmtTime(p.t); });
  const notesBy = {}; (mem.notes || []).forEach(n => { notesBy[n.photo] = n; });
  const strongest = (mem.notes || []).find(n => n.strongest);
  const maxSec = opt.maxSec || (photos.length <= 20 ? 55.5 : 75); const runs = [];
  const groups = mem.days <= 1 ? [1] : mem.days <= 5 ? [1, 2] : [2, 3, 4];
  for (const group of groups) for (const short of [false, true]) runs.push(build(mem, photos, notesBy, strongest, group, short, B, L, maxSec));
  const score = r => { const types = new Set(r.scenes.map(s => s.type)); const rev = r.scenes.filter(s => REVEALS.has(s.type)).length; const lines = r.scenes.filter(s => s.line).length; return (r.dur <= maxSec ? 100 : -r.dur) + types.size * 2 + Math.min(rev, 3) * 2.5 + lines * .5 - r.group * 1.2 - (r.short ? 1 : 0); };
  runs.sort((a, b) => score(b) - score(a));
  return finish(runs[0], mem, B, L);
}
function sceneBeats(s, short, B) { let b = BEATS[s.type](s, short); if (s.line && LINE_AT[s.type] != null) { const need = LINE_AT[s.type] + (0.8 + s.line.length / 12) / B + .5; b = Math.max(b, Math.ceil(need * 2) / 2); } return b; }
function build(mem, photos, notesBy, strongest, group, short, B, L, maxSec) {
  const N = photos.length, days = mem.days, multiPlace = (mem.places || []).length >= 2;
  const notePhoto = strongest ? strongest.photo : null;
  // 1. chapters (one day transition per day, or per group of days)
  let chapters = [];
  if (days === 1 && mem.chapters) chapters = mem.chapters.map(c => ({ title: c.title, days: [1], photos: photos.filter(p => p.t >= c.from && p.t < c.to) }));
  else for (let d = 1; d <= days; d += group) { const ds = []; for (let k = d; k < d + group && k <= days; k++) ds.push(k); chapters.push({ title: (mem.chapterTitles || {})[ds[0]] || (mem.chapterTitles || {})[ds[1]], days: ds, photos: photos.filter(p => ds.includes(p.day)) }); }
  chapters = chapters.filter(c => c.photos.length);
  const showTransitions = days > 1 || chapters.length > 1;
  // 2. fixed cost and scene budget
  const trBeats = multiPlace ? (short ? 4 : 5) : (short ? 3 : 4);
  const fixed = 8 + (mem.quests && mem.quests.length ? 3 + 1.5 * mem.quests.length : 0) + (showTransitions ? chapters.length * trBeats : 0) + 9 + 7;
  const avail = maxSec / B - fixed; const K = Math.max(chapters.length, Math.floor(avail / 7.6));
  // 3. moments: cluster by time gaps, strongest-line photo stands alone (note page)
  chapters.forEach(ch => { ch.cls = []; let cur = null; ch.photos.forEach(p => { if (p.id === notePhoto) { ch.cls.push({ photos: [p], note: true }); cur = null; return; } if (!cur || p.t - cur.photos[cur.photos.length - 1].t > 45 || p.t - cur.photos[0].t > 75) { cur = { photos: [] }; ch.cls.push(cur); } cur.photos.push(p); }); });
  // protect up to 3 strong single moments so the signature reveals survive merging
  { const singles = []; chapters.forEach(ch => ch.cls.forEach(c => { if (!c.note && c.photos.length === 1) singles.push(c); })); singles.sort((a, b) => (b.photos[0].q + (b.photos[0].caption ? .2 : 0)) - (a.photos[0].q + (a.photos[0].caption ? .2 : 0))).slice(0, 3).forEach(c => { c.prot = true; }); }
  // pairs taken within minutes are a reveal pair: protect one
  { let n = 0; chapters.forEach(ch => ch.cls.forEach(c => { if (!c.note && c.photos.length === 2 && n < 1) { c.prot2 = true; n++; } })); }
  // 4. merge closest neighbours until the film has at most K moments
  const count = () => chapters.reduce((a, c) => a + c.cls.length, 0);
  while (count() > K) { let bestM = null; chapters.forEach(ch => { for (let i = 0; i < ch.cls.length - 1; i++) { const a = ch.cls[i], b = ch.cls[i + 1]; if (a.note || b.note) continue; const prot = c => (c.photos.length === 1 && c.prot) || (c.photos.length === 2 && c.prot2) ? 1e4 : 0; const cost = (b.photos[0].t - a.photos[a.photos.length - 1].t) + 6 * (a.photos.length + b.photos.length) + prot(a) + prot(b); if (!bestM || cost < bestM.cost) bestM = { ch, i, cost }; } }); if (!bestM) break; const { ch, i } = bestM; ch.cls.splice(i, 2, { photos: ch.cls[i].photos.concat(ch.cls[i + 1].photos) }); }
  // 5. scene choice with rhythm rules
  const scenes = []; const add = s => scenes.push(s); const used = {}; let prev = null, revealCount = 0, lastPlace = null; const overflow = [];
  add({ type: 'opening' }); if (mem.quests && mem.quests.length) add({ type: 'list', quests: mem.quests });
  chapters.forEach((ch, ci) => {
    const first = ch.photos[0]; const dl = ch.days.length > 1 ? L.days(ch.days[0], ch.days[ch.days.length - 1]) : L.day(ch.days[0]);
    if (multiPlace) { const pl = []; ch.photos.forEach(p => { if (p.place && pl[pl.length - 1] !== p.place) pl.push(p.place); }); const places = [lastPlace].concat(pl.filter(x => x !== lastPlace)).slice(-4); lastPlace = pl[pl.length - 1] || lastPlace; add({ type: 'footprints', places, dayLabel: dl, small: ch.title, chapter: ci }); prev = 'footprints'; }
    else if (showTransitions) { add({ type: 'snowday', tod: todOf(first.t), big: days > 1 ? dl : ch.title, small: days > 1 ? ch.title : null, chapter: ci }); prev = 'snowday'; }
    const cls = ch.cls;
    for (let k = 0; k < cls.length; k++) {
      const cl = cls[k];
      if (cl.note) { add({ type: 'note', photos: cl.photos, line: strongest.text, chapter: ci }); prev = 'note'; used.note = 1; continue; }
      const fam = t => t === 'note' ? 'window' : t; const nextNote = cls[k + 1] && cls[k + 1].note; const ok = t => fam(t) !== fam(prev) && !(nextNote && t === 'window') && !(REVEALS.has(t) && (REVEALS.has(prev) || revealCount >= 3));
      let pool = candidates(cl).filter(ok);
      if (!pool.length && cl.photos.length === 1) { // a single that can't be a reveal joins its neighbour
        const nx = cls[k + 1]; if (nx && !nx.note) { nx.photos = cl.photos.concat(nx.photos); continue; }
        const pv = scenes[scenes.length - 1]; if (pv.photos && CAP[pv.type] && pv.photos.length < CAP[pv.type][1] && !REVEALS.has(pv.type)) { pv.photos.push(cl.photos[0]); continue; }
        if (N >= 30) { overflow.push(cl.photos[0]); continue; } if (pv.photos && !REVEALS.has(pv.type) && pv.type !== 'note') { pv.photos.push(cl.photos[0]); continue; } pool = ['window'];
      }
      if (!pool.length) pool = ['icicle', 'window', 'warm', 'scattered', 'strip'].filter(t => ok(t) && CAP[t][0] <= cl.photos.length);
      const minUse = Math.min.apply(null, pool.map(t => used[t] || 0)); const type = pool.find(t => (used[t] || 0) === minUse);
      let ps = cl.photos.slice(); const cap = CAP[type];
      if (ps.length > cap[1]) { const keep = ps.slice().sort((a, b) => ((notesBy[b.id] ? .5 : 0) + b.q) - ((notesBy[a.id] ? .5 : 0) + a.q)).slice(0, cap[1]); overflow.push.apply(overflow, ps.filter(p => !keep.includes(p))); ps = ps.filter(p => keep.includes(p)); }
      const s = { type, photos: ps, chapter: ci, title: ch.title };
      if (type === 'pair') s.frozenIdx = ps[1].q >= ps[0].q ? 1 : 0;
      add(s); used[type] = (used[type] || 0) + 1; if (REVEALS.has(type)) revealCount++; prev = type;
    }
  });
  // 6. coverage: under 30 photos every photo, else ≥70 % — overflow goes to a film-strip montage
  const shownN = () => { const st = new Set(); scenes.forEach(s => { if (s.type !== 'finale') (s.photos || []).forEach(p => st.add(p.id)); }); return st.size; };
  const need = N < 30 ? N : Math.ceil(N * .7);
  if (shownN() < need && overflow.length) {
    // grow existing strips first, then add one montage per ~10 photos where it fits the rhythm
    overflow.sort((a, b) => b.q - a.q);
    scenes.filter(s => s.type === 'strip').forEach(g => { while (shownN() < need && overflow.length && g.photos.length < CAP.strip[1]) g.photos.push(overflow.shift()); g.photos.sort((a, b) => a.t - b.t); });
    while (shownN() < need && overflow.length) { const chunk = overflow.splice(0, Math.min(10, Math.max(5, Math.ceil((need - shownN()) / 5) * 5))).sort((a, b) => a.t - b.t); let at = -1; for (let j = scenes.length - 1; j > 2; j--) { const a = scenes[j - 1], b = scenes[j]; if (a.type !== 'strip' && b.type !== 'strip' && ['footprints', 'snowday', 'finale'].includes(b.type) && a.type !== 'opening' && a.type !== 'list') { at = j; break; } } if (at < 0) at = scenes.length; scenes.splice(at, 0, { type: 'strip', photos: chunk, chapter: scenes[at - 1].chapter }); }
  }
  // 7. lines belong to their scene's photos (one per scene)
  scenes.forEach(s => { if (s.type === 'note' || !s.photos || LINE_AT[s.type] == null) return; const ln = s.photos.map(p => notesBy[p.id]).find(n => n && !n.strongest); if (ln) s.line = ln.text; });
  add({ type: 'finale', photos: photos.slice() }); add({ type: 'ending' });
  // 8. fit the budget: drop the costliest lines first, then trim multi-photo scenes toward their minimum
  const total = () => scenes.reduce((a, s) => a + sceneBeats(s, short, B), 0) * B;
  while (total() > maxSec - .6) { let worst = null; scenes.forEach(s => { if (!s.line || s.type === 'note') return; const extra = sceneBeats(s, short, B) - BEATS[s.type](s, short); if (extra > 0 && (!worst || extra > worst.extra)) worst = { s, extra }; }); if (!worst) break; delete worst.s.line; }
  while (total() > maxSec - .6) { const cand = scenes.filter(s => CAP[s.type] && s.photos && s.photos.length > CAP[s.type][0] && s.type !== 'finale').sort((a, b) => b.photos.length - a.photos.length)[0]; if (!cand || (N < 30) || shownN() - 1 < need) break; cand.photos.sort((a, b) => a.q - b.q).shift(); cand.photos.sort((a, b) => a.t - b.t); }
  scenes.forEach(s => { s.beats = sceneBeats(s, short, B); });
  return { scenes, dur: total(), group, short, transitions: scenes.filter(s => s.type === 'snowday' || s.type === 'footprints').length };
}
function finish(r, mem, B, L) {
  const N = mem.photos.length; let stretch = 1;
  const lo = N <= 20 ? 45 : N <= 40 ? 55 : 62; if (r.dur < lo) stretch = Math.min(1.35, lo / r.dur);
  let t = 0; const nCh = Math.max(1, new Set(r.scenes.map(s => s.chapter).filter(x => x != null)).size);
  r.scenes.forEach((s, i) => { if (!['opening', 'ending', 'finale', 'list'].includes(s.type)) s.beats = Math.round(s.beats * stretch * 2) / 2; s.idx = i; s.start = t; s.dur = s.beats * B; t += s.dur; if (s.type === 'hero') s.counter = String(s.chapter + 1).padStart(2, '0') + ' / ' + String(nCh).padStart(2, '0'); if (s.type === 'scattered') s.step = 1; });
  const d0 = new Date(mem.start), d1 = new Date(mem.end); const M = L.months;
  const film = { name: mem.name, locale: mem.locale || 'en', bpm: 60 / B, beat: B, duration: t, scenes: r.scenes, photos: mem.photos,
    dateLabel: mem.days === 1 ? `${d0.getUTCDate()} ${M[d0.getUTCMonth()]} ${d0.getUTCFullYear()}` : `${d0.getUTCDate()}–${d1.getUTCDate()} ${M[d1.getUTCMonth()]} ${d1.getUTCFullYear()}`,
    countsLabel: [mem.days ? L.cDays(mem.days) : null, N ? L.cPhotos(N) : null, (mem.notes || []).length ? L.cNotes(mem.notes.length) : null, (mem.places || []).length > 1 ? L.cPlaces(mem.places.length) : null].filter(Boolean).join('  ·  '),
    signature: `${mem.user} · ${M[d0.getUTCMonth()].replace(/^./, c => c.toUpperCase())} ${d0.getUTCFullYear()}` };
  film.report = validate(film); planMotion(film); return film;
}
function validate(film) {
  const sc = film.scenes, out = []; const B = film.beat;
  let adj = true, revAdj = true; for (let i = 1; i < sc.length; i++) { const fm = t => t === 'note' ? 'window' : t; if (fm(sc[i].type) === fm(sc[i - 1].type)) adj = false; if (REVEALS.has(sc[i].type) && REVEALS.has(sc[i - 1].type)) revAdj = false; }
  const reveals = sc.filter(s => REVEALS.has(s.type)).length;
  const shown = new Set(); sc.forEach(s => { if (s.type !== 'finale') (s.photos || []).forEach(p => shown.add(p.id)); }); const N = film.photos.length;
  const types = new Set(sc.map(s => s.type));
  out.push({ ok: adj, label: 'No scene type twice in a row' });
  out.push({ ok: revAdj && reveals <= 3, label: `Reveals: ${reveals} (≤3, never back to back)` });
  out.push({ ok: N < 30 ? shown.size === N : shown.size >= Math.ceil(N * .7), label: `Photos shown in scenes: ${shown.size}/${N} (${N < 30 ? 'all' : '≥70%'}), all ${N} in the finale` });
  out.push({ ok: film.duration <= 75, label: `Length ${film.duration.toFixed(1)} s (≤ 75 s)` });
  out.push({ ok: types.has('note') ? sc.filter(s => s.type === 'note').length === 1 : true, label: 'Note page once' });
  return out;
}

/* ======================================================================
 *  RENDER
 * ==================================================================== */
function sceneAt(film, T) { const sc = film.scenes; let lo = 0; for (let i = 0; i < sc.length; i++) if (sc[i].start <= T) lo = i; return lo; }
function drawScene(ctx, film, i, t, o) { const s = film.scenes[i]; ctx.save(); ctx.textBaseline = 'alphabetic'; S[s.type](ctx, s, Math.max(0, t), film.beat, film, o); ctx.restore(); }
function renderFrameV1(ctx, T, film, o = {}) {
  const cw = ctx.canvas.width, ch = ctx.canvas.height; ctx.save(); ctx.setTransform(cw / W, 0, 0, ch / H, 0, 0);
  T = clamp(T, 0, film.duration - 1e-3); const i = sceneAt(film, T); const s = film.scenes[i]; const t = T - s.start;
  ctx.fillStyle = '#0d1424'; ctx.fillRect(0, 0, W, H);
  drawScene(ctx, film, i, t, o);
  const xf = .5 * film.beat; const next = film.scenes[i + 1];
  if (next && s.dur - t < xf) { const a = E.sine(1 - (s.dur - t) / xf); const x = scratch('xf', ctx); drawScene(x, film, i + 1, t - s.dur, o); ctx.save(); ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalAlpha = a; ctx.drawImage(x.canvas, 0, 0); ctx.restore(); }
  if (i === film.scenes.length - 1) { const f = seg(t, s.dur - .8 * film.beat, s.dur); if (f > 0) { ctx.fillStyle = `rgba(13,20,36,${f})`; ctx.fillRect(0, 0, W, H); } }
  if (i === 0) { const f = 1 - seg(t, 0, .6 * film.beat); if (f > 0) { ctx.fillStyle = `rgba(13,20,36,${f})`; ctx.fillRect(0, 0, W, H); } }
  if (o.grain !== false) grain(ctx, T);
  ctx.restore();
}
/* render one scene type alone (for scene boards): returns local duration */
function renderScene(ctx, film, type, t, o = {}) { const i = typeof type === 'number' ? type : film.scenes.findIndex(s => s.type === type); if (i < 0) return 0; if (!film.trans) planMotion(film); const cw = ctx.canvas.width, ch = ctx.canvas.height; ctx.save(); ctx.setTransform(cw / W, 0, 0, ch / H, 0, 0); drawScene(ctx, film, i, t, Object.assign({}, o, { T: film.scenes[i].start + t })); grain(ctx, t); ctx.restore(); return film.scenes[i].dur; }

/* ======================================================================
 *  EXAMPLE CONTENT (placeholder photos p01..p24; sample user words)
 * ==================================================================== */
const POOL = ['p01','p02','p03','p04','p05','p06','p07','p08','p09','p10','p11','p12','p13','p14','p15','p16','p17','p18','p19','p20','p21','p22','p23','p24'];
const hm = s => { const [h, m] = s.split(':').map(Number); return h * 60 + m; };
function examples() {
  const birthday = (() => { const ph = []; let id = 0; const P = (time, img, q, caption) => ph.push({ id: 'b' + (++id), img, t: hm(time), day: 1, q, caption, place: 'Home' });
    P('13:10', 'p19', .96, 'Birthday girl');
    P('14:05', 'p03', .7); P('14:12', 'p06', .8, 'Snowball ambush'); P('14:20', 'p07', .75, 'Rex found the snow'); P('14:31', 'p10', .6); P('14:44', 'p24', .7);
    P('15:40', 'p02', .82, 'Us, frozen'); P('15:52', 'p08', .78, 'First sparkler');
    P('18:05', 'p11', .7, 'Cake table'); P('18:09', 'p21', .74); P('18:14', 'p18', .6);
    P('20:30', 'p20', .65); P('20:46', 'p22', .7, 'Tea refill #4'); P('21:10', 'p23', .66);
    P('22:40', 'p13', .9);
    return { name: 'Mira turns 30', user: 'Mira', locale: 'en', start: '2027-01-16', end: '2027-01-16', days: 1, places: ['Home'], music: { bpm: 84, track: 'calm piano' },
      chapters: [{ title: 'Before the guests', from: 0, to: hm('17:00') }, { title: 'The party', from: hm('17:00'), to: 24 * 60 }],
      photos: ph, notes: [{ photo: 'b15', text: 'Thirty candles and every person I love squeezed into one small kitchen', strongest: true }, { photo: 'b3', text: 'Snowball fight before cake. Nobody won.' }], quests: [] };
  })();
  const ski = (() => { const ph = []; let id = 0; const r = rng('ski'); const D = (day, time, n, gap, caps = []) => { for (let i = 0; i < n; i++) ph.push({ id: 's' + (++id), img: POOL[(id * 7) % 24], t: (day - 1) * 1440 + hm(time) + i * gap, day, q: .55 + r() * .4, caption: caps[i], place: 'Levi' }); };
    D(1, '10:02', 1, 0, ['First chair']); D(1, '11:30', 4, 12, [null, 'Goggle tan']); D(1, '16:10', 2, 4, ['Frozen mitten, again']);
    D(2, '09:30', 3, 3, [null, 'Whiteout']); D(2, '13:00', 1, 0, ['Lost a pole here']); D(2, '19:00', 2, 30, ['Hot chocolate rescue']);
    D(3, '10:00', 4, 2); D(3, '12:00', 4, 12, ['Black run, done']);
    D(4, '15:00', 3, 10, ['Sauna ladder']); D(4, '20:00', 4, 18, [null, 'Card night']);
    D(5, '09:00', 1, 0); D(5, '11:00', 6, 7, ['Last lift up']);
    ph.find(p => p.id === 's1').q = .95; ph.find(p => p.id === 's30').q = .92;
    return { name: 'Powder week', user: 'Anna', locale: 'en', start: '2027-02-08', end: '2027-02-12', days: 5, places: ['Levi'], music: { bpm: 92, track: 'soft bells' },
      chapterTitles: { 1: 'First tracks', 2: 'Whiteout', 3: 'The black run', 4: 'Sauna night', 5: 'Last lift' }, photos: ph,
      notes: [{ photo: 's30', text: 'Five days of falling over and laughing about it. Best week of the winter.', strongest: true }, { photo: 's3', text: 'Первый спуск — и сразу в сугроб' }, { photo: 's8', text: "Couldn't see my own skis. Kept going anyway." }, { photo: 's12', text: 'Горячий шоколад спас этот день' }, { photo: 's16', text: 'Legs shaking at the top, grinning at the bottom' }, { photo: 's22', text: 'Snow jump straight out of the sauna. Never again. Again tomorrow.' }, { photo: 's24', text: 'Карты, чай и никто не хочет спать' }, { photo: 's33', text: 'One more run. Then one more.' }],
      quests: [{ text: 'First black run', time: '12:20', done: true }, { text: 'Sauna + snow jump', time: '15:10', done: true }, { text: 'Ski at sunrise', done: false }, { text: 'Learn to carve', time: '10:40', done: true }] };
  })();
  const norway = (() => { const ph = []; let id = 0; const r = rng('nor'); const places = ['Oslo', 'Lillehammer', 'Ålesund', 'Ålesund', 'Trondheim', 'Bodø', 'Tromsø', 'Alta'];
    const plan = [[['09:10', 1], ['13:00', 4, 9], ['18:30', 3, 20]], [['10:00', 3, 3], ['14:00', 5, 8]], [['08:40', 1], ['12:00', 6, 10]], [['11:00', 3, 5], ['19:30', 5, 12]], [['09:30', 5, 6], ['15:00', 3, 4]], [['10:30', 1], ['13:30', 6, 9]], [['09:00', 4, 3], ['17:30', 3, 20]], [['10:00', 2, 6], ['21:00', 4, 12], ['23:30', 1]]];
    const caps = { 2: 'Ferry coffee', 6: 'Road closed. Snowball break.', 9: 'Fjord, finally', 14: 'Brunost tasting', 19: 'Ålesund rooftops', 23: 'Petrol station waffles', 27: 'Северное сияние? Почти.', 31: 'Hurtigruten wave', 35: 'Reindeer crossing', 40: 'Tromsø bridge at 2 pm, already dark', 44: 'Hotel window', 49: 'Мы доехали!', 52: 'Last fika', 56: 'Alta, -22' };
    plan.forEach((day, di) => day.forEach(([time, n, gap = 0]) => { for (let i = 0; i < n; i++) { id++; ph.push({ id: 'n' + id, img: POOL[(id * 5 + 3) % 24], t: di * 1440 + hm(time) + i * gap, day: di + 1, q: .5 + r() * .45, caption: caps[id], place: places[di] }); } }));
    ph.find(p => p.id === 'n1').q = .95; ph.find(p => p.id === 'n16').q = .93; ph.find(p => p.id === 'n36').q = .9;
    const nt = ['Leaving Oslo in the dark at 9 am', 'Дорога вдоль фьорда — я забыла дышать', 'Ferry at dawn, coffee in paper cups', 'Сорок минут ждали оленей. Олени не пришли.', 'The car smells like wet wool and oranges', 'Ålesund from the top of 418 steps', 'Every tunnel came out somewhere whiter', 'Trondheim: cathedral, rain, then snow', 'Снег до самого моря', 'Bodø ferry rocked so much we sang to stay calm', 'Two hours of daylight and we used all of it', 'Tromsø at 2 pm already looked like midnight', 'Финиш. Руки не отогреваются, сердце — да.', 'Alta: the last road on the map'];
    const notePh = ['n1', 'n9', 'n2', 'n13', 'n6', 'n19', 'n22', 'n29', 'n33', 'n31', 'n38', 'n40', 'n57', 'n56'];
    const notes = nt.map((t, i) => ({ photo: notePh[i], text: t })); notes.push({ photo: 'n36', text: 'Eight days, one tiny car, and the whole country turned white around us', strongest: true });
    return { name: 'Norway by road', user: 'Lena', locale: 'en', start: '2027-01-02', end: '2027-01-09', days: 8, places: ['Oslo', 'Lillehammer', 'Ålesund', 'Trondheim', 'Bodø', 'Tromsø', 'Alta'], music: { bpm: 100, track: 'ambient' },
      chapterTitles: { 1: 'Leaving Oslo', 3: 'Fjord roads', 5: 'Up the coast', 7: 'Into the Arctic' }, photos: ph, notes, quests: [] };
  })();
  return { birthday, ski, norway };
}

/* ------------------------------------------------------------ loading */
function loadImages(urls) { // urls: {key: url}
  return Promise.all(Object.keys(urls).map(k => new Promise(res => { const im = new Image(); im.crossOrigin = 'anonymous'; im.onload = () => { IMG[k] = im; res(); }; im.onerror = () => res(); im.src = urls[k]; })));
}
function loadFonts() { if (!global.document || !document.fonts) return Promise.resolve(); const specs = [F.hand(40), F.marker(40), F.serif(40), F.serifUp(40), F.caps(40), F.mono(40), F.ui(40)]; return Promise.all(specs.map(s => document.fonts.load(s, 'Aa Яя').catch(() => {}))); }
function setPlates(map) { PLATES = map || {}; }
function loadPlates(urls) { return Promise.all(Object.keys(urls).map(k => new Promise(res => { const im = new Image(); im.crossOrigin = 'anonymous'; im.onload = () => { PLATES[k] = im; res(); }; im.onerror = () => res(); im.src = urls[k]; }))); }

global.FirstSnow = { W, H, plan, renderFrame: renderFrame2, renderFrameV1, renderScene, examples, loadImages, loadFonts, setPlates, loadPlates, POOL, C, F, LABELS, _cache: cache, _IMG: () => IMG, version: '1.0',
  sprites2: (film) => { const c = mk(1080, 1920), x = c.getContext('2d'); const out = { gust_streak: streakSprite(false), gust_streak_shade: streakSprite(true), breath_fog: fogSprite(), flake_shade: shadeSprite(), flake_dot: dotSprite() };
    const fr = mk(1080, 1920), fx = fr.getContext('2d'); fx.fillStyle = 'rgba(228,237,246,0.92)'; fx.fillRect(0, 0, 1080, 1920); fx.save(); fx.scale(2, 2); drawFern(fx, fernSegments('trfrost', 'full', 540, 960), 1, .8, 1); fx.restore(); out.frost_creep_layer = fr;
    const m = mk(540, 960), mx = m.getContext('2d'); const id = mx.createImageData(540, 960); for (let yy = 0; yy < 960; yy++) for (let xx = 0; xx < 540; xx++) { const d = Math.hypot(xx - 270, yy - 480) / 550; const n = (rnd('fm', xx >> 3, yy >> 3) - .5) * .08; const v = Math.round(clamp(d + n) * 255); const q = (yy * 540 + xx) * 4; id.data[q] = id.data[q + 1] = id.data[q + 2] = v; id.data[q + 3] = 255; } mx.putImageData(id, 0, 0); out.frost_creep_mask = m;
    const sw = mk(400, 1200), sx = sw.getContext('2d'); const g = sx.createLinearGradient(0, 0, 400, 0); g.addColorStop(0, 'rgba(255,250,240,0)'); g.addColorStop(.5, 'rgba(255,250,240,1)'); g.addColorStop(1, 'rgba(255,250,240,0)'); sx.fillStyle = g; sx.fillRect(0, 0, 400, 1200); out.light_sweep = sw;
    const b = mk(600, 800), bx = b.getContext('2d'); balloon(bx, 300, 330, 230, 'glass', 0, { glow: 1.2 }); out.balloon_glass = b; return out; },
  shatterPattern: () => crackSet('export', 540, 960, 1500), planMotion,
  textures: () => ({ frost_border: frostCanvas('op', 'border', .55), frost_full: frostCanvas('win', 'full', .7), snow_day: cached('snow:day2', 540, 960, () => {}) && (snowSurface(mk(1, 1).getContext('2d'), 'day', 2), cache.get('snow:day2')), snow_sun: (snowSurface(mk(1, 1).getContext('2d'), 'sun', 3), cache.get('snow:sun3')), snow_bluehour: (snowSurface(mk(1, 1).getContext('2d'), 'blue', 5), cache.get('snow:blue5')), grain_0: noiseTile(0), grain_1: noiseTile(1), grain_2: noiseTile(2), grain_3: noiseTile(3), flake_sprite: flakeSprite(5), dot_sprite: dotSprite() }) };
})(typeof window !== 'undefined' ? window : globalThis);
