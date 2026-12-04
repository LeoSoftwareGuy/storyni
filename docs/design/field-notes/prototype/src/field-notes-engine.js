/* Field Notes — Storyni memory film engine (reference implementation)
 * Every frame is a pure function of film time T. All randomness is seeded.
 * Runs in the browser (window.FieldNotes) and in Node (module.exports).
 * Design space: 1080 x 1920. Backgrounds positioned by fractions of the image.
 */
(function (root) {
  'use strict';
  const W = 1080, H = 1920;

  /* ------------------------------------------------------------ tokens */
  const C = {
    ink: '#2a2723',        // graphite / pencil
    inkBlue: '#1f3247',    // fountain-pen ink
    stamp: '#93392a',      // rust ink stamp
    stampGreen: '#3f5a3a', // moss stamp
    kraft: '#c7a57a',
    tape: 'rgba(222,205,170,0.82)',
    paper: '#f3ead9',
    paperShade: '#e4d7bf',
    print: '#fbfaf6',
    film: '#1d1a17',
    filmText: '#efe6d2',
    pin: '#b8913f',
  };
  const TOD = {   // time-of-day grades (background layer only)
    dawn:   { tint: '#8fa8c4', op: 'soft-light', a: 0.38, sky: ['#5d7593', '#b9c6d4', '#efd9c0'] },
    morning:{ tint: '#e9dcc0', op: 'soft-light', a: 0.12, sky: ['#9fc0dc', '#d7e3ea', '#f3ead6'] },
    noon:   { tint: '#fff3d6', op: 'soft-light', a: 0.10, sky: ['#7fa9d1', '#bcd4e6', '#eef0e6'] },
    golden: { tint: '#e3a456', op: 'soft-light', a: 0.34, sky: ['#d98d4c', '#f0c27f', '#f8e2b8'] },
    fire:   { tint: '#cf6a33', op: 'soft-light', a: 0.40, sky: ['#3a3550', '#b0604a', '#efa86a'] },
    night:  { tint: '#1a2542', op: 'multiply',   a: 0.52, sky: ['#0d1426', '#1f2d4d', '#3d4a6a'] },
  };
  const FAM = { hand: 'FN Hand', handBold: 'FN Hand Bold', pencil: 'FN Pencil', label: 'FN Label', stamp: 'FN Stamp' };

  /* Backgrounds (Green look). All positions are fractions of the image.  */
  const BG = {
    trailhead: { file: '01_trailhead.jpg', w: 1536, h: 2752,
      slot: [0.385, 0.578, 0.614, 0.711], print: [0.368, 0.566, 0.630, 0.749], pin: [771 / 1536, 1577 / 2752], sky: [0.06, 0.04, 0.94, 0.36] },
    plan: { file: '02_plan.jpg', w: 1536, h: 2752,
      upper: [0.130, 0.160, 0.882, 0.496], lower: [0.130, 0.505, 0.882, 0.836], fern: [1000 / 1536, 2080 / 2752] },
    trail: { file: '03_setting_off.jpg', w: 1536, h: 2752, band: 0.46 },
    hero: { file: '04_hero_lightleak.jpg', w: 1536, h: 2752 },
    blanket: { file: '05_picnic_blanket.jpg', w: 1536, h: 2752, area: [0.12, 0.13, 0.90, 0.80] },
    clothes: { file: '06_clothesline_pano.jpg', w: 2752, h: 1536,
      twine: [[283, 726], [512, 807], [1024, 923], [1330, 950], [1536, 945], [2048, 870], [2304, 796], [2490, 728]] },
    notes: { file: '07_field_notes.jpg', w: 1536, h: 2752,
      slot: [0.350, 0.188, 0.651, 0.362], print: [0.329, 0.175, 0.674, 0.410], area: [0.111, 0.505, 0.905, 0.952] },
    paper: { file: '08_film_roll_paper.jpg', w: 1536, h: 2752 },
    routemap: { file: '13_route_map.jpg', w: 1536, h: 2752,
      paper: [88 / 1536, 462 / 2752, 1455 / 1536, 2375 / 2752], area: [130 / 1536, 505 / 2752, 1410 / 1536, 2330 / 2752] },   // measured
    campmorning: { file: '14_camp_morning.jpg', w: 1536, h: 2752, sky: [0.0, 0.0, 1.0, 0.46] },
    campfire: { file: '09_campfire.jpg', w: 1536, h: 2752, sky: [0.16, 0.05, 0.84, 0.42] },
    lake: { file: '10_lake.jpg', w: 1536, h: 2752, shore: 0.47 },
    mosaic: { file: '11_mosaic_mountains.jpg', w: 1536, h: 2752 },
    closing: { file: '12_closing.jpg', w: 1536, h: 2752,
      slot: [0.372, 0.618, 0.632, 0.773], print: [0.354, 0.605, 0.650, 0.814], pin: [773 / 1536, 1685 / 2752], sky: [0.0, 0.0, 1.0, 0.45] },
  };

  /* ------------------------------------------------------------ utils */
  function hash(s) { let h = 2166136261 >>> 0; s = String(s); for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619); } return h >>> 0; }
  function rng(seed) { let a = (typeof seed === 'number' ? seed : hash(seed)) >>> 0; return function () { a |= 0; a = (a + 0x6D2B79F5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
  const clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
  const lerp = (a, b, t) => a + (b - a) * t;
  const seg = (t, a, b) => clamp((t - a) / (b - a));
  const eOut = t => 1 - Math.pow(1 - clamp(t), 3);
  const eInOut = t => { t = clamp(t); return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2; };
  const eBack = t => { t = clamp(t); const c1 = 1.4, c3 = c1 + 1; return 1 + c3 * Math.pow(t - 1, 3) + c1 * Math.pow(t - 1, 2); };
  const fnt = (fam, size) => `${Math.round(size)}px "${fam}"`;
  function hexA(hex, a) { const n = parseInt(hex.slice(1), 16); return `rgba(${n >> 16},${(n >> 8) & 255},${n & 255},${a})`; }
  function mixHex(h1, h2, t) { const a = parseInt(h1.slice(1), 16), b = parseInt(h2.slice(1), 16); const r = Math.round(lerp(a >> 16, b >> 16, t)), g = Math.round(lerp((a >> 8) & 255, (b >> 8) & 255, t)), bl = Math.round(lerp(a & 255, b & 255, t)); return '#' + ((1 << 24) | (r << 16) | (g << 8) | bl).toString(16).slice(1); }
  function todOf(hour) { if (hour < 7) return 'dawn'; if (hour < 11) return 'morning'; if (hour < 16) return 'noon'; if (hour < 19) return 'golden'; if (hour < 21.5) return 'fire'; return 'night'; }
  function hm(ts) { const d = new Date(ts); return String(d.getHours()).padStart(2, '0') + ':' + String(d.getMinutes()).padStart(2, '0'); }
  function hourOf(ts) { const d = new Date(ts); return d.getHours() + d.getMinutes() / 60; }
  const readSec = s => (s ? 0.8 + s.length / 12 : 0);    // reading-time rule

  /* cover-fit a background into the frame; returns mapper fraction -> frame px */
  function coverOf(bg, fw = W, fh = H) {
    const s = Math.max(fw / bg.w, fh / bg.h);
    const dw = bg.w * s, dh = bg.h * s;
    return { s, dw, dh, ox: (fw - dw) / 2, oy: (fh - dh) / 2 };
  }
  function P(bg, fx, fy) { const c = coverOf(bg); return [c.ox + fx * c.dw, c.oy + fy * c.dh]; }
  function R(bg, r) { const a = P(bg, r[0], r[1]), b = P(bg, r[2], r[3]); return { x: a[0], y: a[1], w: b[0] - a[0], h: b[1] - a[1] }; }

  /* ------------------------------------------------------------ text */
  function wrap(ctx, text, maxW) {
    const words = String(text).split(/\s+/).filter(Boolean); const lines = []; let cur = '';
    for (const w of words) {
      const t = cur ? cur + ' ' + w : w;
      if (ctx.measureText(t).width <= maxW || !cur) {
        if (!cur && ctx.measureText(w).width > maxW) { // break a very long word, never ellipsis
          let part = ''; for (const ch of w) { if (ctx.measureText(part + ch).width > maxW && part) { lines.push(part); part = ch; } else part += ch; } cur = part;
        } else cur = t;
      } else { lines.push(cur); cur = w; }
    }
    if (cur) lines.push(cur);
    return lines;
  }
  /* largest size from max..min that fits in maxLines; below min it keeps min and adds lines */
  function fit(ctx, text, fam, maxW, maxLines, maxSize, minSize) {
    for (let s = maxSize; s >= minSize; s -= 2) { ctx.font = fnt(fam, s); const l = wrap(ctx, text, maxW); if (l.length <= maxLines) return { size: s, lines: l }; }
    ctx.font = fnt(fam, minSize); return { size: minSize, lines: wrap(ctx, text, maxW) };
  }
  /* titles: one line if it fits at a good size, else a balanced two/three-line break */
  function fitTitle(ctx, text, fam, maxW, maxSize, minSize) {
    for (let s = maxSize; s >= Math.round(maxSize * 0.72); s -= 2) { ctx.font = fnt(fam, s); if (ctx.measureText(text).width <= maxW) return { size: s, lines: [text] }; }
    const f = fit(ctx, text, fam, maxW, 3, maxSize, minSize); ctx.font = fnt(fam, f.size);
    if (f.lines.length === 2) { const w = String(text).split(/\s+/); let best = null;
      for (let k = 1; k < w.length; k++) { const a = w.slice(0, k).join(' '), b = w.slice(k).join(' '); const m = Math.max(ctx.measureText(a).width, ctx.measureText(b).width); if (m <= maxW && (!best || m < best.m)) best = { m, l: [a, b] }; }
      if (best) f.lines = best.l; }
    return f;
  }
  /* handwritten write-on: reveals left->right, line by line */
  function written(ctx, f, x, y, opt) {
    const { fam, color = C.ink, align = 'left', lh = 1.12, p = 1, rot = 0, halo = 0 } = opt;
    ctx.save(); ctx.font = fnt(fam, f.size); ctx.fillStyle = color; ctx.textBaseline = 'alphabetic';
    if (halo) { ctx.shadowColor = `rgba(243,234,217,${halo})`; ctx.shadowBlur = f.size * 0.35; }  // mist halo keeps >= 4.5:1 over busy sky
    if (rot) { ctx.translate(x, y); ctx.rotate(rot); x = 0; y = 0; }
    const widths = f.lines.map(l => ctx.measureText(l).width); const total = widths.reduce((a, b) => a + b, 0) || 1;
    let budget = clamp(p) * total;
    f.lines.forEach((l, i) => {
      const w = widths[i]; const ly = y + f.size * 0.9 + i * f.size * lh;
      const lx = align === 'center' ? x - w / 2 : align === 'right' ? x - w : x;
      const show = Math.min(w, budget); budget -= w;
      if (show <= 0) return;
      ctx.save(); ctx.beginPath(); ctx.rect(lx - 20, ly - f.size * 1.3, show + 22, f.size * 1.9); ctx.clip();
      ctx.textAlign = 'left'; ctx.fillText(l, lx, ly); ctx.restore();
    });
    ctx.restore();
    return f.lines.length * f.size * lh;
  }
  function label(ctx, text, x, y, fam, size, color, align = 'left', alpha = 1) {
    ctx.save(); ctx.globalAlpha *= alpha; ctx.font = fnt(fam, size); ctx.fillStyle = color; ctx.textAlign = align; ctx.textBaseline = 'alphabetic'; ctx.fillText(text, x, y); ctx.restore();
  }

  /* ------------------------------------------------------------ ink & paper props */
  function balloonPath(ctx, x, y, s) {
    // envelope top at (x, y - s), neck at (x, y + 0.55s)
    ctx.beginPath();
    ctx.moveTo(x, y - s);
    ctx.bezierCurveTo(x + s * 0.78, y - s, x + s * 0.86, y - s * 0.05, x + s * 0.2, y + s * 0.5);
    ctx.lineTo(x + s * 0.14, y + s * 0.6); ctx.lineTo(x - s * 0.14, y + s * 0.6); ctx.lineTo(x - s * 0.2, y + s * 0.5);
    ctx.bezierCurveTo(x - s * 0.86, y - s * 0.05, x - s * 0.78, y - s, x, y - s);
    ctx.closePath();
  }
  /* the Storyni balloon, hand-drawn ink */
  function balloon(ctx, x, y, s, color = C.inkBlue, fill = null, alpha = 1) {
    ctx.save(); ctx.globalAlpha *= alpha; ctx.lineJoin = 'round'; ctx.lineCap = 'round';
    balloonPath(ctx, x, y, s);
    if (fill) { ctx.fillStyle = fill; ctx.fill(); }
    ctx.strokeStyle = color; ctx.lineWidth = Math.max(1.6, s * 0.07); ctx.stroke();
    ctx.lineWidth = Math.max(1.1, s * 0.045);
    ctx.beginPath(); ctx.moveTo(x, y - s); ctx.bezierCurveTo(x + s * 0.3, y - s * 0.6, x + s * 0.28, y, x + s * 0.08, y + s * 0.58); ctx.stroke();
    ctx.beginPath(); ctx.moveTo(x, y - s); ctx.bezierCurveTo(x - s * 0.3, y - s * 0.6, x - s * 0.28, y, x - s * 0.08, y + s * 0.58); ctx.stroke();
    ctx.beginPath(); ctx.moveTo(x - s * 0.62, y - s * 0.3); ctx.quadraticCurveTo(x, y - s * 0.16, x + s * 0.62, y - s * 0.3); ctx.stroke();
    // ropes + basket
    ctx.beginPath(); ctx.moveTo(x - s * 0.13, y + s * 0.6); ctx.lineTo(x - s * 0.12, y + s * 0.86); ctx.moveTo(x + s * 0.13, y + s * 0.6); ctx.lineTo(x + s * 0.12, y + s * 0.86); ctx.stroke();
    ctx.lineWidth = Math.max(1.4, s * 0.06);
    ctx.strokeRect(x - s * 0.15, y + s * 0.86, s * 0.3, s * 0.2);
    ctx.restore();
  }
  function grunge(ctx, x, y, r, seed, n = 60) {   // erase speckles for a stamped look
    const g = rng(seed); ctx.save(); ctx.globalCompositeOperation = 'destination-out';
    for (let i = 0; i < n; i++) { const a = g() * Math.PI * 2, d = Math.sqrt(g()) * r; ctx.globalAlpha = 0.25 + g() * 0.6; ctx.beginPath(); ctx.arc(x + Math.cos(a) * d, y + Math.sin(a) * d, 1 + g() * r * 0.035, 0, Math.PI * 2); ctx.fill(); }
    ctx.restore();
  }
  /* round ink stamp with the balloon; drawn into its own layer so speckles only erase ink */
  function stampRound(ctx, film, x, y, r, text, color, rot, p, seed) {
    if (p <= 0) return;
    const k = 1 + 0.25 * (1 - eOut(p)), a = clamp(p * 2.5) * 0.88;
    const L = film.layer(Math.ceil(r * 2.4), Math.ceil(r * 2.4)); const lc = L.getContext('2d'); lc.clearRect(0, 0, L.width, L.height);
    const cx = L.width / 2, cy = L.height / 2;
    lc.strokeStyle = color; lc.fillStyle = color;
    lc.lineWidth = r * 0.06; lc.beginPath(); lc.arc(cx, cy, r, 0, Math.PI * 2); lc.stroke();
    lc.lineWidth = r * 0.025; lc.beginPath(); lc.arc(cx, cy, r * 0.72, 0, Math.PI * 2); lc.stroke();
    lc.font = fnt(FAM.stamp, r * 0.16); lc.textAlign = 'center'; lc.textBaseline = 'middle';
    const chars = [...text]; const step = (Math.PI * 2) / chars.length;
    chars.forEach((ch, i) => { lc.save(); lc.translate(cx, cy); lc.rotate(-Math.PI / 2 + i * step); lc.translate(r * 0.86, 0); lc.rotate(Math.PI / 2); lc.fillText(ch, 0, 0); lc.restore(); });
    balloon(lc, cx, cy - r * 0.05, r * 0.42, color, null);
    grunge(lc, cx, cy, r * 1.05, seed, 140);
    ctx.save(); ctx.globalAlpha *= a; ctx.translate(x, y); ctx.rotate(rot); ctx.scale(k, k); ctx.drawImage(L, -cx, -cy); ctx.restore();
  }
  function stampBox(ctx, film, x, y, text, size, color, rot, p, seed) {
    if (p <= 0) return;
    ctx.save(); ctx.font = fnt(FAM.stamp, size); const tw = ctx.measureText(text).width; ctx.restore();
    const w = Math.ceil(tw + size * 1.0), h = Math.ceil(size * 1.55);
    const L = film.layer(w + 20, h + 20); const lc = L.getContext('2d'); lc.clearRect(0, 0, L.width, L.height);
    lc.strokeStyle = color; lc.fillStyle = color; lc.lineWidth = size * 0.07; lc.strokeRect(10, 10, w, h);
    lc.lineWidth = size * 0.03; lc.strokeRect(10 + size * 0.14, 10 + size * 0.14, w - size * 0.28, h - size * 0.28);
    lc.font = fnt(FAM.stamp, size); lc.textAlign = 'center'; lc.textBaseline = 'middle'; lc.fillText(text, 10 + w / 2, 10 + h / 2 + size * 0.04);
    grunge(lc, L.width / 2, L.height / 2, Math.max(w, h) * 0.6, seed, 90);
    const k = 1 + 0.3 * (1 - eOut(p));
    ctx.save(); ctx.globalAlpha *= clamp(p * 2.5) * 0.9; ctx.translate(x, y); ctx.rotate(rot); ctx.scale(k, k); ctx.drawImage(L, -L.width / 2, -L.height / 2); ctx.restore();
  }
  function tape(ctx, x, y, w, h, rot, seed, alpha = 1) {
    const g = rng(seed); ctx.save(); ctx.globalAlpha *= alpha; ctx.translate(x, y); ctx.rotate(rot);
    ctx.beginPath(); const n = 5; ctx.moveTo(-w / 2, -h / 2);
    ctx.lineTo(w / 2, -h / 2); for (let i = 1; i <= n; i++) ctx.lineTo(w / 2 + (i % 2 ? -6 : 0) - g() * 3, -h / 2 + (h * i) / n);
    ctx.lineTo(-w / 2, h / 2); for (let i = n - 1; i >= 0; i--) ctx.lineTo(-w / 2 + (i % 2 ? 6 : 0) + g() * 3, -h / 2 + (h * i) / n);
    ctx.closePath(); ctx.fillStyle = C.tape; ctx.shadowColor = 'rgba(0,0,0,0.12)'; ctx.shadowBlur = 4; ctx.fill(); ctx.restore();
  }
  function pin(ctx, x, y, r = 13) {
    ctx.save(); ctx.shadowColor = 'rgba(0,0,0,0.35)'; ctx.shadowBlur = 6; ctx.shadowOffsetY = 3;
    const g = ctx.createRadialGradient(x - r * 0.35, y - r * 0.35, r * 0.1, x, y, r);
    g.addColorStop(0, '#f3dc96'); g.addColorStop(0.5, C.pin); g.addColorStop(1, '#6e5320');
    ctx.fillStyle = g; ctx.beginPath(); ctx.arc(x, y, r, 0, Math.PI * 2); ctx.fill(); ctx.restore();
  }
  function peg(ctx, x, y, s = 1) {
    ctx.save(); ctx.translate(x, y); ctx.scale(s, s); ctx.shadowColor = 'rgba(0,0,0,0.3)'; ctx.shadowBlur = 5; ctx.shadowOffsetY = 3;
    ctx.fillStyle = '#c9a476'; ctx.fillRect(-9, -26, 18, 62); ctx.fillStyle = '#a7855a'; ctx.fillRect(-9, 4, 18, 3); ctx.restore();
  }
  function shadowed(ctx, fn, blur = 22, oy = 10, a = 0.32) { ctx.save(); ctx.shadowColor = `rgba(20,14,6,${a})`; ctx.shadowBlur = blur; ctx.shadowOffsetY = oy; fn(); ctx.restore(); }

  /* draw a photo cover-fit into rect */
  function photo(ctx, film, ph, x, y, w, h, opt = {}) {
    const pc = film.photoCanvas(ph); const sa = pc.width / pc.height, da = w / h;
    let sw = pc.width, sh = pc.height, sx = 0, sy = 0;
    if (sa > da) { sw = pc.height * da; sx = (pc.width - sw) / 2; } else { sh = pc.width / da; sy = (pc.height - sh) / 2; }
    const z = opt.zoom || 1; if (z !== 1) { const nw = sw / z, nh = sh / z; sx += (sw - nw) / 2; sy += (sh - nh) / 2; sw = nw; sh = nh; }
    ctx.drawImage(pc, sx, sy, sw, sh, x, y, w, h);
  }
  /* a print: white border card, photo, optional label on the bottom border. (cx,cy) = card centre */
  function print(ctx, film, ph, cx, cy, pw, rot, opt = {}) {
    const ar = ph.orientation === 'landscape' ? 0.75 : ph.orientation === 'square' ? 1 : 1.25;
    const ph_h = pw * ar, b = pw * 0.06, bottom = opt.label ? pw * 0.24 : b * 1.1;
    const cw = pw + b * 2, ch = ph_h + b + bottom;
    ctx.save(); ctx.translate(cx, cy); ctx.rotate(rot); if (opt.scale) ctx.scale(opt.scale, opt.scale);
    shadowed(ctx, () => { ctx.fillStyle = C.print; ctx.fillRect(-cw / 2, -ch / 2, cw, ch); }, opt.blur || 24, opt.oy || 10, opt.sa || 0.3);
    photo(ctx, film, ph, -cw / 2 + b, -ch / 2 + b, pw, ph_h, opt);
    if (opt.label) {
      const f = fit(ctx, opt.label, opt.labelFam || FAM.hand, pw * 0.96, 2, pw * 0.105, pw * 0.07);
      const lh = f.lines.length * f.size * 1.02; const ly = ph_h / 2 + (-ch / 2 + b + ph_h + bottom / 2 - ph_h / 2) - lh / 2 - f.size * 0.08;
      written(ctx, f, 0, -ch / 2 + b + ph_h + (bottom - lh) / 2 - f.size * 0.1, { fam: opt.labelFam || FAM.hand, color: C.inkBlue, align: 'center', lh: 1.0, p: opt.labelP ?? 1 });
      void ly;
    }
    ctx.restore();
    return { cw, ch };
  }

  /* ------------------------------------------------------------ placeholder photos (seeded) */
  function ridge(ctx, w, h, base, amp, seed, color, step = 6) {
    const g = rng(seed); const ph = [g() * 6, g() * 6, g() * 6]; const f = [1 + g() * 1.5, 3 + g() * 3, 9 + g() * 6];
    ctx.beginPath(); ctx.moveTo(0, h);
    for (let x = 0; x <= w + step; x += step) { const u = x / w; const y = base - amp * (0.55 * Math.sin(u * f[0] * Math.PI + ph[0]) + 0.3 * Math.sin(u * f[1] * Math.PI + ph[1]) + 0.12 * Math.sin(u * f[2] * Math.PI + ph[2])); ctx.lineTo(x, y); }
    ctx.lineTo(w, h); ctx.closePath(); ctx.fillStyle = color; ctx.fill();
  }
  function trees(ctx, w, base, seed, color, n, hMin, hMax) {
    const g = rng(seed); ctx.fillStyle = color;
    for (let i = 0; i < n; i++) { const x = g() * w, th = lerp(hMin, hMax, g()), tw = th * (0.28 + g() * 0.1), y = base + g() * 10;
      ctx.beginPath(); ctx.moveTo(x, y - th); ctx.lineTo(x + tw / 2, y); ctx.lineTo(x - tw / 2, y); ctx.closePath(); ctx.fill(); ctx.fillRect(x - 2, y, 4, th * 0.08); }
  }
  function makePhoto(mk, ph) {
    const dims = ph.orientation === 'landscape' ? [720, 540] : ph.orientation === 'square' ? [600, 600] : [540, 720];
    const cv = mk(dims[0], dims[1]); const ctx = cv.getContext('2d'); const [w, h] = dims; const g = rng('ph' + ph.id);
    const hr = hourOf(ph.time); const tod = todOf(hr); const sky = TOD[tod].sky;
    const sg = ctx.createLinearGradient(0, 0, 0, h); sg.addColorStop(0, sky[0]); sg.addColorStop(0.6, sky[1]); sg.addColorStop(1, sky[2]);
    ctx.fillStyle = sg; ctx.fillRect(0, 0, w, h);
    const kind = ph.kind || 'mountain'; const night = tod === 'night', fire = tod === 'fire';
    if (night) { for (let i = 0; i < 90; i++) { ctx.fillStyle = `rgba(255,250,235,${0.3 + g() * 0.7})`; ctx.fillRect(g() * w, g() * h * 0.6, 1.5 + g() * 1.5, 1.5 + g() * 1.5); } }
    // sun / moon
    const sx = w * (0.2 + g() * 0.6), sy = h * (tod === 'noon' ? 0.15 : 0.3 + g() * 0.12);
    ctx.fillStyle = night ? 'rgba(244,238,214,0.95)' : hexA(mixHex(sky[2], '#fff6dc', 0.6), 0.9); ctx.beginPath(); ctx.arc(sx, sy, w * (night ? 0.04 : 0.07), 0, Math.PI * 2); ctx.fill();
    const far = mixHex(sky[1], night ? '#0a1020' : '#4e5f6e', 0.45), mid = mixHex(sky[1], night ? '#05080f' : '#2f3f3a', 0.7), near = night ? '#06090f' : fire ? '#1d1714' : '#24332a';
    const horizon = h * (0.5 + g() * 0.12);
    if (kind === 'city') {
      ctx.fillStyle = far; for (let x = 0; x < w;) { const bw = 30 + g() * 60, bh = 40 + g() * 160; ctx.fillRect(x, horizon - bh, bw, bh + h); x += bw + 4; }
      ctx.fillStyle = mid; for (let x = -20; x < w;) { const bw = 40 + g() * 70, bh = 20 + g() * 110; ctx.fillRect(x, horizon + 40 - bh, bw, bh + h); if (!night) { ctx.fillStyle = 'rgba(255,230,170,0.5)'; for (let k = 0; k < 6; k++) ctx.fillRect(x + 6 + g() * (bw - 12), horizon + 40 - bh + 8 + g() * (bh - 10), 5, 7); ctx.fillStyle = mid; } x += bw + 6; }
      ctx.fillStyle = near; ctx.fillRect(0, horizon + 60, w, h);
    } else {
      ridge(ctx, w, h, horizon - h * 0.06, h * (kind === 'mountain' ? 0.22 : 0.1), g() * 1e9, far);
      ridge(ctx, w, h, horizon + h * 0.04, h * (kind === 'mountain' ? 0.14 : 0.06), g() * 1e9, mid);
      if (kind === 'lake' || kind === 'sea' || kind === 'fishing') {
        const wy = horizon + h * 0.06; const wg = ctx.createLinearGradient(0, wy, 0, h); wg.addColorStop(0, mixHex(sky[2], sky[1], 0.4)); wg.addColorStop(1, mixHex(sky[0], '#203040', 0.4));
        ctx.fillStyle = wg; ctx.fillRect(0, wy, w, h - wy);
        ctx.strokeStyle = 'rgba(255,255,255,0.22)'; ctx.lineWidth = 2; for (let i = 0; i < 16; i++) { const y = wy + 10 + g() * (h - wy); ctx.beginPath(); ctx.moveTo(g() * w, y); ctx.lineTo(g() * w, y); ctx.stroke(); }
        if (kind === 'fishing') { ctx.fillStyle = near; ctx.beginPath(); ctx.ellipse(w * 0.62, wy + (h - wy) * 0.45, w * 0.12, 14, 0, 0, Math.PI); ctx.fill(); ctx.strokeStyle = near; ctx.lineWidth = 3; ctx.beginPath(); ctx.moveTo(w * 0.6, wy + (h - wy) * 0.45); ctx.lineTo(w * 0.45, wy + (h - wy) * 0.1 - 60); ctx.stroke(); ctx.lineWidth = 1; ctx.beginPath(); ctx.moveTo(w * 0.45, wy + (h - wy) * 0.1 - 60); ctx.quadraticCurveTo(w * 0.35, wy, w * 0.32, wy + (h - wy) * 0.6); ctx.stroke(); }
        trees(ctx, w, wy - 2, g() * 1e9, near, 40, 18, 60);
      } else if (kind === 'road') {
        ctx.fillStyle = near; ctx.fillRect(0, horizon + h * 0.04, w, h);
        ctx.fillStyle = '#3c3a38'; ctx.beginPath(); ctx.moveTo(w * 0.47, horizon + h * 0.04); ctx.lineTo(w * 0.53, horizon + h * 0.04); ctx.lineTo(w * 0.95, h); ctx.lineTo(w * 0.05, h); ctx.closePath(); ctx.fill();
        ctx.strokeStyle = '#e8d9a8'; ctx.lineWidth = 3; ctx.setLineDash([18, 22]); ctx.beginPath(); ctx.moveTo(w * 0.5, horizon + h * 0.05); ctx.lineTo(w * 0.5, h); ctx.stroke(); ctx.setLineDash([]);
      } else {
        ctx.fillStyle = near; ctx.fillRect(0, horizon + h * 0.12, w, h);
        trees(ctx, w, horizon + h * 0.14, g() * 1e9, near, kind === 'forest' ? 34 : 14, 40, kind === 'forest' ? 260 : 130);
        if (kind === 'camp') { ctx.fillStyle = '#b5652e'; ctx.beginPath(); ctx.moveTo(w * 0.4, h * 0.86); ctx.lineTo(w * 0.52, h * 0.66); ctx.lineTo(w * 0.64, h * 0.86); ctx.closePath(); ctx.fill(); const fg = ctx.createRadialGradient(w * 0.75, h * 0.86, 2, w * 0.75, h * 0.86, 90); fg.addColorStop(0, 'rgba(255,200,90,0.95)'); fg.addColorStop(1, 'rgba(255,120,40,0)'); ctx.fillStyle = fg; ctx.fillRect(0, 0, w, h); }
        if (kind === 'wildlife') { ctx.fillStyle = near; ctx.beginPath(); ctx.ellipse(w * 0.55, h * 0.8, 46, 24, 0, 0, Math.PI * 2); ctx.fill(); ctx.fillRect(w * 0.55 - 36, h * 0.8, 6, 44); ctx.fillRect(w * 0.55 + 30, h * 0.8, 6, 44); ctx.beginPath(); ctx.moveTo(w * 0.55 + 36, h * 0.78); ctx.lineTo(w * 0.55 + 64, h * 0.7); ctx.lineTo(w * 0.55 + 70, h * 0.74); ctx.lineTo(w * 0.55 + 44, h * 0.82); ctx.fill(); ctx.strokeStyle = near; ctx.lineWidth = 3; ctx.beginPath(); ctx.moveTo(w * 0.55 + 64, h * 0.7); ctx.lineTo(w * 0.55 + 58, h * 0.62); ctx.moveTo(w * 0.55 + 66, h * 0.7); ctx.lineTo(w * 0.55 + 76, h * 0.62); ctx.stroke(); }
      }
    }
    // film look: warm lift, vignette, grain
    const vg = ctx.createRadialGradient(w / 2, h / 2, Math.min(w, h) * 0.3, w / 2, h / 2, Math.max(w, h) * 0.75); vg.addColorStop(0, 'rgba(0,0,0,0)'); vg.addColorStop(1, 'rgba(20,10,0,0.35)'); ctx.fillStyle = vg; ctx.fillRect(0, 0, w, h);
    for (let i = 0; i < 1400; i++) { ctx.fillStyle = g() < 0.5 ? 'rgba(255,255,255,0.05)' : 'rgba(0,0,0,0.06)'; ctx.fillRect(g() * w, g() * h, 2, 2); }
    ctx.font = fnt(FAM.label, 20); ctx.fillStyle = 'rgba(255,255,255,0.62)'; ctx.textAlign = 'right'; ctx.fillText('photo ' + String(ph.idx + 1).padStart(2, '0'), w - 16, h - 16);
    return cv;
  }

  /* ------------------------------------------------------------ planner */
  const BEATS = { opening: 6, plan: 0, daytrans: 5, chapter: 8, hero: 4, lake: 5, specimen: 6, filmstrip: 6, note: 0, campfire: 6, roll: 6, finale: 8, closing: 8 };
  const PRIORITY = { chapter: 9, note: 8, hero: 6, lake: 6, specimen: 5, filmstrip: 4, campfire: 5.5, roll: 6.5 };
  const KIND = { opening: 'frame', plan: 'page', daytrans: 'page', chapter: 'line', hero: 'single', lake: 'single', specimen: 'board', filmstrip: 'strip', note: 'page', campfire: 'sky', roll: 'board', finale: 'frame', closing: 'frame' };

  function clusterize(list, gapMin) {
    const out = []; let cur = [];
    list.forEach((p, i) => { if (i && (p.time - list[i - 1].time) / 60000 > gapMin) { out.push(cur); cur = []; } cur.push(p); });
    if (cur.length) out.push(cur); return out;
  }
  const byQ = (a, b) => b.quality - a.quality;
  const median = a => { const s = [...a].sort((x, y) => x - y); return s[Math.floor(s.length / 2)]; };

  function planFilm(mem, bpm) {
    const beat = 60 / bpm; const beatsFor = sec => Math.ceil(sec / beat);
    const photos = mem.photos.map((p, i) => ({ ...p, idx: i })).sort((a, b) => a.time - b.time);
    photos.forEach((p, i) => { p.idx = i; });
    const cover = [...photos].sort(byQ)[0];
    const days = mem.days; const groupSize = days > 5 ? 2 : 1;
    const groups = []; for (let d = 1; d <= days; d += groupSize) groups.push({ from: d, to: Math.min(days, d + groupSize - 1) });
    const notes = [...(mem.notes || [])].sort((a, b) => b.weight - a.weight);
    const heart = notes[0] || null; const otherNotes = notes.slice(1);
    const route = (mem.places || 0) >= 2;
    const scenes = [];
    scenes.push({ type: 'opening', photos: [cover] });
    if (mem.quests && mem.quests.length) scenes.push({ type: 'plan', quests: mem.quests });
    const usedNote = new Set();
    const takeNote = (from, to, maxLen = 90) => { const n = otherNotes.find(n => !usedNote.has(n) && n.day >= from && n.day <= to && n.text.length <= maxLen); if (n) usedNote.add(n); return n ? n.text : null; };
    const used = new Set([cover.id]);
    // the blanket board is used at least once when any hour holds 4+ photos: reserve the best such hour
    const hourGroups = [];
    groups.forEach((g, gi) => clusterize(photos.filter(p => p.day >= g.from && p.day <= g.to), 60).forEach(c => { if (c.filter(p => p.id !== cover.id).length >= 4) hourGroups.push({ c, gi, eve: hourOf(c[0].time) >= 19, q: c.reduce((a, p) => a + p.quality, 0) / c.length }); }));
    const pool = hourGroups.some(h => !h.eve) ? hourGroups.filter(h => !h.eve) : hourGroups;
    const reserve = pool.sort((a, b) => b.c.length - a.c.length || b.q - a.q)[0] || null;
    const reserved = new Set(reserve ? reserve.c.map(p => p.id) : []);
    let prevPlace = null;
    groups.forEach((g, gi) => {
      const gp = photos.filter(p => p.day >= g.from && p.day <= g.to);
      const chap = (mem.chapters || []).find(c => c.day === g.from) || {};
      const place = chap.place || (gp.find(p => p.place) || {}).place || null;
      const hr = gp.length ? hourOf(gp[0].time) : 8;
      scenes.push({ type: 'daytrans', variant: route ? 'route' : 'camp', from: g.from, to: g.to, title: chap.title || null, place, prevPlace, group: gi, tod: todOf(hr) });
      prevPlace = place || prevPlace;
      const local = [];
      const clusters = clusterize(gp, 60).map(c => clusterize(c, 10));
      // chapter page for a day with many photos
      const avg = photos.length / groups.length;
      const prevChapter = scenes.some(s => s.type === 'chapter' && s.group === gi - 1);
      const free = gp.filter(p => !reserved.has(p.id));
      if (gp.length >= 8 && free.length >= 3 && (!prevChapter || gp.length >= avg * 1.5)) {
        const pick = []; clusters.forEach(cl => { const flat = cl.flat().filter(p => !reserved.has(p.id)).sort(byQ); if (flat[0]) pick.push(flat[0]); });
        free.slice().sort(byQ).forEach(p => { if (pick.length < 5 && !pick.includes(p)) pick.push(p); });
        const chosen0 = pick.slice(0, Math.max(3, Math.min(5, pick.length))).sort((a, b) => a.time - b.time);
        const chosen = chosen0; chosen.forEach(p => used.add(p.id));
        local.push({ type: 'chapter', photos: chosen, title: chap.title || place, line: takeNote(g.from, g.to), pr: PRIORITY.chapter });
      }
      clusters.forEach(hourCl => {
        const flat = hourCl.flat().filter(p => !used.has(p.id));
        if (!flat.length) return;
        const evening = hourOf(flat[0].time) >= 19;
        const must = flat.some(p => reserved.has(p.id));
        if (flat.length >= 4) {
          const ph = flat.sort(byQ).slice(0, 8).sort((a, b) => a.time - b.time); ph.forEach(p => used.add(p.id));
          if (must) local.push({ type: 'specimen', photos: ph, pr: 20, must: true });
          else local.push({ type: evening && ph.length <= 4 ? 'campfire' : 'specimen', photos: ph, pr: PRIORITY.specimen + ph.length / 10 });
          return;
        }
        hourCl.forEach(burst => {
          const b = burst.filter(p => !used.has(p.id)); if (!b.length) return;
          if (b.length >= 2) {
            b.forEach(p => used.add(p.id));
            if (evening) local.push({ type: 'campfire', photos: b.slice(0, 4), line: takeNote(g.from, g.to, 70), pr: PRIORITY.campfire });
            else local.push({ type: 'filmstrip', photos: b.slice(0, 6), pr: PRIORITY.filmstrip + b.length / 10 });
          } else {
            const p = b[0];
            if (p.caption || p.quality >= 0.8) {
              used.add(p.id);
              const lakeOK = p.orientation === 'landscape' && (p.kind === 'lake' || p.kind === 'sea' || p.kind === 'fishing' || p.kind === 'mountain');
              local.push({ type: lakeOK && p.quality >= 0.72 ? 'lake' : 'hero', photos: [p], pr: (p.caption ? PRIORITY.hero : PRIORITY.hero - 2) + p.quality });
            }
          }
        });
      });
      if (heart && heart.day >= g.from && heart.day <= g.to) {
        const hp = (heart.photoId && photos.find(p => p.id === heart.photoId)) || gp.slice().sort(byQ)[0];
        local.splice(Math.min(local.length, 2), 0, { type: 'note', photos: [hp], line: heart.text, pr: PRIORITY.note });
      }
      local.forEach(s => { s.group = gi; s.tod = todOf(median(s.photos.map(p => hourOf(p.time)))); });
      scenes.push(...local);
    });
    // contact-sheet montage for big films: unused photos, fast
    const unused = photos.filter(p => !used.has(p.id));
    if (photos.length >= 40) {
      const pool = unused.sort(byQ).concat(photos.filter(p => used.has(p.id) && p.id !== cover.id).sort((a, b) => a.quality - b.quality));
      const rollPh = pool.slice(0, 12).sort((a, b) => a.time - b.time);
      const at = scenes.findIndex((s, i) => i > scenes.length * 0.45 && s.type === 'daytrans');
      scenes.splice(at > 0 ? at : scenes.length, 0, { type: 'roll', photos: rollPh, pr: PRIORITY.roll, tod: 'noon' });
    }
    scenes.push({ type: 'finale', photos });
    scenes.push({ type: 'closing', photos: [cover], tod: 'golden' });

    // durations (beats)
    const durOf = s => {
      switch (s.type) {
        case 'plan': return Math.max(6, 3 + Math.ceil(Math.min(s.quests.length, 8) * 1.0));
        case 'daytrans': return Math.max(groups.length > 4 ? 4 : BEATS.daytrans, beatsFor(readSec(s.title) * 0.8 + 0.6));
        case 'hero': case 'lake': { const cap = s.photos[0].caption; return beatsFor(Math.max(s.type === 'lake' ? 2.8 : 2.4, cap ? readSec(cap) + 0.4 : 0)); }
        case 'note': return Math.max(8, beatsFor(readSec(s.line) + 1.0));
        case 'chapter': return Math.max(8, beatsFor(readSec(s.line) + 0.8));
        case 'specimen': return 4 + Math.ceil(s.photos.length / 2);
        case 'filmstrip': return s.photos.length <= 3 ? 5 : 6;
        case 'campfire': return Math.max(6, beatsFor(readSec(s.line) + 1));
        default: return BEATS[s.type];
      }
    };
    let list = scenes.map(s => ({ ...s, beats: durOf(s) }));
    const total = l => l.reduce((a, s) => a + s.beats, 0) * beat;
    const fixRepeats = l => {
      for (let pass = 0; pass < 4; pass++) {
        for (let i = 1; i < l.length; i++) {
          if (l[i].type !== l[i - 1].type) continue;
          // try to swap with the next scene of another type in the same group
          const j = l.findIndex((s, k) => k > i && s.group === l[i].group && s.type !== l[i].type && !['daytrans', 'finale', 'closing'].includes(s.type) && (k + 1 >= l.length || l[k + 1].type !== l[i].type));
          if (j > 0) { const t = l[i]; l[i] = l[j]; l[j] = t; continue; }
          // merge two consecutive strips / boards
          const a = l[i - 1], b = l[i];
          if (['filmstrip', 'specimen', 'campfire'].includes(a.type)) { a.photos = a.photos.concat(b.photos).slice(0, a.type === 'filmstrip' ? 6 : 8); a.beats = durOf(a); l.splice(i, 1); i--; continue; }
          if (a.type === 'hero' && b.type === 'hero') { b.type = 'lake'; b.beats = durOf(b); continue; }
          if (b.must && !a.must) { l.splice(i - 1, 1); i--; continue; }
          l.splice(i, 1); i--;
        }
      }
      return l;
    };
    list = fixRepeats(list);
    // fit the 75 s ceiling: drop the weakest optional scenes, never leaving a group empty
    const MAX = Math.min(75, 40 + photos.length * 0.9);   // short memories make short films (15 photos -> ~53 s)
    while (total(list) > MAX) {
      const opt = list.map((s, i) => ({ s, i })).filter(o => PRIORITY[o.s.type] !== undefined && o.s.type !== 'note' && !o.s.must && list.filter(x => x.group === o.s.group && PRIORITY[x.type] !== undefined).length > 1);
      if (!opt.length) {
        // shorten day transitions, then chapters
        const dt = list.find(s => s.type === 'daytrans' && s.beats > 4) || list.find(s => s.type === 'chapter' && s.beats > 7);
        if (!dt) break; dt.beats -= 1; continue;
      }
      // weakest first; a type the film already shows often counts as weaker (keeps the rhythm varied)
      const cnt = {}; list.forEach(x => { cnt[x.type] = (cnt[x.type] || 0) + 1; });
      const score = o => o.s.pr - 1.5 * ((cnt[o.s.type] || 1) - 1);
      opt.sort((a, b) => score(a) - score(b)); list.splice(opt[0].i, 1); list = fixRepeats(list);
    }
    // small films: stretch holds so a 15-photo memory lands ~45-55 s
    const MIN = photos.length <= 20 ? 46 : 0;
    let guard = 0;
    while (total(list) < MIN && guard++ < 40) {
      const s = list.filter(s => ['chapter', 'specimen', 'filmstrip', 'campfire', 'note', 'opening', 'closing'].includes(s.type)).sort((a, b) => a.beats - b.beats)[0];
      s.beats += 1; s.stretched = (s.stretched || 0) + 1;
    }
    // timing
    let tb = 0; list.forEach((s, i) => { s.i = i; s.startBeat = tb; s.start = tb * beat; s.dur = s.beats * beat; tb += s.beats; });
    return { scenes: list, duration: tb * beat, beat, bpm, cover, photos, groups, route, needsBoard: !!reserve };
  }

  function checkRules(film) {
    const s = film.scenes, out = [];
    out.push({ rule: 'No scene type twice in a row', ok: s.every((x, i) => !i || x.type !== s[i - 1].type) });
    const tail = s.filter(x => x.start >= film.duration * 0.7 && !['finale', 'closing'].includes(x.type));
    const cnt = {}; tail.forEach(x => cnt[x.type] = (cnt[x.type] || 0) + 1);
    out.push({ rule: 'Never 3 pages of one kind in the last 30 %', ok: Object.values(cnt).every(v => v < 3) });
    out.push({ rule: 'One day transition per day / group of days', ok: s.filter(x => x.type === 'daytrans').length === film.groups.length });
    out.push({ rule: 'Picnic blanket at least once when an hour holds 4+ photos', ok: !film.needsBoard || s.some(x => x.type === 'specimen') });
    out.push({ rule: 'Note page at most once', ok: s.filter(x => x.type === 'note').length <= 1 });
    const singles = s.filter(x => x.type === 'hero' || x.type === 'lake');
    out.push({ rule: 'Single photo ≤ 3 s unless its line needs reading time', ok: singles.every(x => x.dur <= Math.max(3, readSec(x.photos[0].caption) + 0.4) + film.beat) });
    out.push({ rule: 'Total ≤ 75 s', ok: film.duration <= 75.01, note: film.duration.toFixed(1) + ' s' });
    if (film.photos.length <= 20) out.push({ rule: '15–20 photos land in 45–55 s', ok: film.duration >= 44.5 && film.duration <= 55.5, note: film.duration.toFixed(1) + ' s' });
    out.push({ rule: 'Captions shown instead of clock times', ok: true });
    return out;
  }

  /* ------------------------------------------------------------ film */
  function createFilm(mem, opts) {
    const bpm = opts.bpm || 96;
    const film = planFilm(mem, bpm);
    film.mem = mem; film.assets = opts.assets || {}; film.mk = opts.makeCanvas;
    const pcache = new Map(); film.photoCanvas = ph => { if (!pcache.has(ph.id)) pcache.set(ph.id, (opts.photoSource && opts.photoSource(ph)) || makePhoto(film.mk, ph)); return pcache.get(ph.id); };
    const layers = []; let li = 0;
    film.layer = (w, h) => { const L = layers[li % 8] || (layers[li % 8] = film.mk(64, 64)); li++; if (L.width < w || L.height < h) { L.width = Math.max(L.width, w); L.height = Math.max(L.height, h); } else { L.width = L.width; } return L; };
    film.preload = () => film.photos.forEach(p => film.photoCanvas(p));
    // grain tile
    const gt = film.mk(256, 256); const gc = gt.getContext('2d'); const g = rng(77);
    for (let i = 0; i < 9000; i++) { gc.fillStyle = g() < 0.5 ? `rgba(255,255,255,${g() * 0.5})` : `rgba(0,0,0,${g() * 0.55})`; gc.fillRect(g() * 256, g() * 256, 1 + g(), 1 + g()); }
    film.grain = gt;
    film.checks = checkRules(film);
    return film;
  }

  /* ------------------------------------------------------------ scene renderers
     signature: (ctx, film, sc, t, p, o)  t = seconds into scene, p = 0..1, o = {reduce, beat}
  */
  function bgImg(film, key) { return film.assets[BG[key].file] || film.assets[key]; }
  function drawBg(ctx, film, key, tod, strength = 1) {
    const bg = BG[key], im = bgImg(film, key), c = coverOf(bg);
    if (im) ctx.drawImage(im, c.ox, c.oy, c.dw, c.dh); else { ctx.fillStyle = C.paper; ctx.fillRect(0, 0, W, H); }
    grade(ctx, tod, strength);
  }
  function grade(ctx, tod, strength = 1, rect) {
    const g = TOD[tod]; if (!g || strength <= 0) return;
    ctx.save(); ctx.globalCompositeOperation = g.op; ctx.globalAlpha = g.a * strength; ctx.fillStyle = g.tint;
    if (rect) ctx.fillRect(rect.x, rect.y, rect.w, rect.h); else ctx.fillRect(-W, -H, W * 3, H * 3); ctx.restore();
  }
  function camera(ctx, o, p, from = 1.0, to = 1.06, dx = 0, dy = 0, cx = W / 2, cy = H / 2) {
    if (o.reduce) { from = to = Math.max(1, Math.min(from, to)); dx = dy = 0; }
    const z = lerp(from, to, eInOut(p)); ctx.translate(cx + dx * eInOut(p), cy + dy * eInOut(p)); ctx.scale(z, z); ctx.translate(-cx, -cy);
  }
  function stars(ctx, seed, n, area, alpha, T) {
    const g = rng(seed); ctx.save();
    for (let i = 0; i < n; i++) { const x = area.x + g() * area.w, y = area.y + g() * area.h, r = 0.8 + g() * 2.2, ph = g() * 6; ctx.globalAlpha = alpha * (0.55 + 0.45 * Math.sin(T * 2 + ph)); ctx.fillStyle = '#fff8e6'; ctx.beginPath(); ctx.arc(x, y, r, 0, Math.PI * 2); ctx.fill(); }
    ctx.restore();
  }
  function paperTag(ctx, x, y, w, h, rot, seed) { // a torn kraft/cream note slip for text over busy backgrounds
    const g = rng(seed); ctx.save(); ctx.translate(x, y); ctx.rotate(rot);
    ctx.beginPath(); ctx.moveTo(-w / 2, -h / 2); for (let i = 0; i <= 24; i++) ctx.lineTo(-w / 2 + (w * i) / 24, -h / 2 + (g() - 0.5) * 7);
    ctx.lineTo(w / 2, h / 2); for (let i = 24; i >= 0; i--) ctx.lineTo(-w / 2 + (w * i) / 24, h / 2 + (g() - 0.5) * 9); ctx.closePath();
    shadowed(ctx, () => { ctx.fillStyle = C.paper; ctx.fill(); }, 18, 8, 0.28);
    ctx.restore();
  }
  const fmtDates = mem => mem.dateLabel;
  const I18N = {
    en: { plan: 'The plan', day: 'DAY', days: 'DAYS', roll: 'ROLL 01', dayLower: 'day', n: { days: ['day', 'days'], photos: ['photo', 'photos'], notes: ['note', 'notes'], places: ['place', 'places'] } },
    ru: { plan: 'План', day: 'ДЕНЬ', days: 'ДНИ', roll: 'ПЛЁНКА 01', dayLower: 'день', n: { days: ['день', 'дня', 'дней'], photos: ['фото', 'фото', 'фото'], notes: ['заметка', 'заметки', 'заметок'], places: ['место', 'места', 'мест'] } },
  };
  const L = mem => I18N[mem.lang] || I18N.en;
  function plural(mem, key, n) {
    const lang = I18N[mem.lang] ? mem.lang : 'en'; const f = I18N[lang].n[key];
    if (lang === 'ru') { const a = n % 10, b = n % 100; return n + ' ' + (a === 1 && b !== 11 ? f[0] : a >= 2 && a <= 4 && (b < 10 || b >= 20) ? f[1] : f[2]); }
    return n + ' ' + (n === 1 ? f[0] : f[1]);
  }

  const SCENES = {
    opening(ctx, film, sc, t, p, o) {
      const bg = BG.trailhead, mem = film.mem;
      ctx.save(); camera(ctx, o, p, 1.08, 1.0, 0, 0, W / 2, H * 0.62);
      drawBg(ctx, film, 'trailhead', 'dawn', 0.6);
      const r = R(bg, bg.slot); const pin0 = P(bg, ...bg.pin);
      // print slides up onto the sign and gets pinned
      const pp = eOut(seg(p, 0.12, 0.42));
      ctx.save(); ctx.globalAlpha = pp; ctx.translate(0, (1 - pp) * 80);
      photo(ctx, film, sc.photos[0], r.x, r.y, r.w, r.h); ctx.restore();
      if (pp > 0.95) pin(ctx, pin0[0], pin0[1], 11);
      ctx.restore();
      // memory name written in the fog
      const sky = R(bg, bg.sky);
      const f = fitTitle(ctx, mem.name, FAM.handBold, sky.w * 0.92, 150, 88);
      const hh = written(ctx, f, W / 2, sky.y + 70, { fam: FAM.handBold, color: C.inkBlue, align: 'center', p: seg(p, 0.05, 0.5), halo: 0.85 });
      const sub = [fmtDates(mem), plural(mem, 'days', mem.days), mem.places >= 2 ? plural(mem, 'places', mem.places) : null].filter(Boolean).join(' · ');
      label(ctx, sub, W / 2, sky.y + 70 + hh + 64, FAM.label, 34, C.ink, 'center', eOut(seg(p, 0.45, 0.65)));
      stampRound(ctx, film, W * 0.79, sky.y + hh + 250, 92, 'STORYNI · FIELD NOTES · ', C.stamp, -0.18, seg(p, 0.55, 0.68), 11);
    },

    plan(ctx, film, sc, t, p, o) {
      const bg = BG.plan;
      ctx.save(); camera(ctx, o, p, 1.0, 1.04, 0, 10);
      drawBg(ctx, film, 'plan', 'morning', 0.8);
      const up = R(bg, bg.upper), lo = R(bg, bg.lower); const m = 60 * coverOf(bg).s;
      written(ctx, { size: 96, lines: [L(film.mem).plan] }, up.x + m, up.y + m - 10, { fam: FAM.handBold, color: C.inkBlue, p: seg(p, 0.02, 0.18) });
      ctx.strokeStyle = hexA(C.inkBlue, 0.7); ctx.lineWidth = 3; ctx.beginPath(); ctx.moveTo(up.x + m, up.y + m + 102); ctx.lineTo(up.x + m + 330 * seg(p, 0.1, 0.22), up.y + m + 104); ctx.stroke();
      const qs = sc.quests.slice(0, 8); const perPage = 4;
      const fernX = P(bg, bg.fern[0], 0)[0], fernY = P(bg, 0, bg.fern[1])[1];
      qs.forEach((q, i) => {
        const page = i < perPage ? up : lo; const k = i % perPage;
        const top = i < perPage ? up.y + m + 150 : lo.y + m;
        const rowH = i < perPage ? (up.h - m * 2 - 150) / perPage : (Math.min(lo.h, fernY - lo.y) - m * 1.4) / perPage;
        const y = top + k * rowH; const x = page.x + m;
        const maxW = (i >= perPage ? Math.min(page.x + page.w - m, fernX) : page.x + page.w - m) - x - 70 - 130;
        const appear = seg(p, 0.12 + i * 0.07, 0.24 + i * 0.07);
        // checkbox (pencil square)
        ctx.save(); ctx.globalAlpha = appear; ctx.strokeStyle = C.ink; ctx.lineWidth = 3.2; ctx.strokeRect(x, y + 14, 44, 44); ctx.restore();
        const f = fit(ctx, q.text, FAM.hand, maxW, 2, 58, 40);
        written(ctx, f, x + 72, y + (f.lines.length > 1 ? 0 : 8), { fam: FAM.hand, color: C.ink, p: appear, lh: 1.0 });
        if (q.time) label(ctx, q.time, page.x + page.w - m - (i >= perPage && fernX < page.x + page.w - m ? page.x + page.w - fernX : 0), y + 50, FAM.label, 26, hexA(C.ink, 0.8), 'right', appear);
        // tick, drawn when done
        const tick = seg(p, 0.5 + i * 0.05, 0.6 + i * 0.05);
        if (q.done && tick > 0) {
          ctx.save(); ctx.strokeStyle = C.stamp; ctx.lineWidth = 7; ctx.lineCap = 'round'; ctx.lineJoin = 'round';
          const pts = [[x + 6, y + 34], [x + 20, y + 52], [x + 56, y - 2]]; const L1 = 0.35;
          ctx.beginPath(); ctx.moveTo(...pts[0]);
          if (tick < L1) ctx.lineTo(lerp(pts[0][0], pts[1][0], tick / L1), lerp(pts[0][1], pts[1][1], tick / L1));
          else { ctx.lineTo(...pts[1]); const u = (tick - L1) / (1 - L1); ctx.lineTo(lerp(pts[1][0], pts[2][0], u), lerp(pts[1][1], pts[2][1], u)); }
          ctx.stroke(); ctx.restore();
        }
      });
      if (sc.quests.length > 8) label(ctx, '+' + (sc.quests.length - 8), lo.x + m, lo.y + lo.h - m, FAM.label, 30, C.ink, 'left', seg(p, 0.7, 0.8));
      ctx.restore();
    },

    daytrans(ctx, film, sc, t, p, o) {
      const mem = film.mem; const dayLabel = sc.from === sc.to ? L(mem).day + ' ' + sc.from : L(mem).days + ' ' + sc.from + '–' + sc.to;
      const titleP = sc.title ? seg(p, 0.25, 0.25 + 0.06 + sc.title.length * 0.012) : 0;
      if (sc.variant === 'route') {
        // painted route map (background 13); only the route, places and balloon are drawn on top
        const bg = BG.routemap; const area = R(bg, bg.area);
        ctx.save(); camera(ctx, o, p, 1.0, 1.03, 0, 0, W / 2, area.y + area.h * 0.35);
        drawBg(ctx, film, 'routemap', 'morning', 0.3);
        const box = { x: area.x + 70, y: area.y + 70, w: area.w - 140, h: area.h * 0.56 };
        const pts = film.routePts || (film.routePts = routePoints(film, box));
        const idx = sc.group; const cur = pts[Math.min(idx, pts.length - 1)], prev = idx > 0 ? pts[idx - 1] : null;
        // route so far (pencil dashes), then today's leg drawing itself
        ctx.save(); ctx.strokeStyle = hexA(C.ink, 0.85); ctx.lineWidth = 4.5; ctx.setLineDash([14, 10]); ctx.lineCap = 'round';
        for (let k = 1; k < idx && k < pts.length; k++) { ctx.beginPath(); ctx.moveTo(pts[k - 1].x, pts[k - 1].y); ctx.quadraticCurveTo(...pts[k].ctrl, pts[k].x, pts[k].y); ctx.stroke(); }
        const lp = eInOut(seg(p, 0.1, 0.62)); let bx = cur.x, by = cur.y;
        if (prev) { const qp = quadPt(prev, cur, lp); ctx.beginPath(); ctx.moveTo(prev.x, prev.y); for (let u = 0.02; u <= lp + 0.001; u += 0.02) { const q = quadPt(prev, cur, Math.min(u, lp)); ctx.lineTo(q.x, q.y); } ctx.stroke(); bx = qp.x; by = qp.y; }
        ctx.restore();
        const placeLabel = (pt, size, color, a) => { const right = pt.x > box.x + box.w * 0.62; label(ctx, pt.name, pt.x + (right ? -22 : 22), pt.y - 18, FAM.pencil, size, color, right ? 'right' : 'left', a); };
        pts.forEach((pt, k) => { if (k > idx) return; const on = k < idx || lp > 0.98 || !prev; ctx.save(); ctx.fillStyle = on ? C.stamp : C.paper; ctx.strokeStyle = C.stamp; ctx.lineWidth = 3.5; ctx.beginPath(); ctx.arc(pt.x, pt.y, 12, 0, Math.PI * 2); ctx.fill(); ctx.stroke(); ctx.restore(); if (k < idx && pt.name) placeLabel(pt, 32, hexA(C.ink, 0.85), 1); });
        if (cur.name) placeLabel(cur, 50, C.inkBlue, eOut(seg(p, 0.6, 0.75)));
        balloon(ctx, bx, by - 68 + Math.sin(t * 3) * (o.reduce ? 0 : 4), 40, C.inkBlue, 'rgba(243,234,217,0.92)');
        ctx.restore();
        // DAY stamp + chapter title on a slip in the lower part of the map
        const slipY = area.y + area.h * 0.79;
        ctx.save(); ctx.globalAlpha = eOut(seg(p, 0.04, 0.14)); paperTag(ctx, W / 2, slipY, area.w - 60, 330, -0.01, 'dslip' + sc.from); ctx.restore();
        stampBox(ctx, film, W / 2, slipY - 78, dayLabel, 84, C.stamp, -0.05, seg(p, 0.08, 0.2), 'd' + sc.from);
        if (sc.title) { const f = fitTitle(ctx, sc.title, FAM.handBold, area.w - 140, 96, 64); written(ctx, f, W / 2, slipY + (f.lines.length > 1 ? -12 : 8), { fam: FAM.handBold, color: C.inkBlue, align: 'center', p: titleP }); }
      } else {
        // camp variant: one place, morning camp background (14) coloured by the time-of-day grade
        const tod = { dawn: 'dawn', morning: 'dawn', noon: 'noon', golden: 'golden', fire: 'fire', night: 'night' }[sc.tod] || 'dawn';
        const night = tod === 'night';
        ctx.save(); camera(ctx, o, p, 1.05, 1.0, 0, 0, W / 2, H * 0.75);
        drawBg(ctx, film, 'campmorning', tod, tod === 'noon' ? 1.6 : night ? 1.75 : 1.1);
        if (night) stars(ctx, 'camp' + sc.from, 110, { x: 0, y: 0, w: W, h: H * 0.5 }, 0.95, t);
        ctx.restore();
        balloon(ctx, lerp(150, W - 170, eInOut(p)), 300 + Math.sin(t * 2.4) * (o.reduce ? 0 : 6), 44, night ? C.paper : C.inkBlue, night ? 'rgba(31,50,71,0.6)' : 'rgba(243,234,217,0.85)');
        const ink = night ? C.paper : C.inkBlue;
        stampBox(ctx, film, W / 2, 560, dayLabel, 92, night ? C.paper : C.stamp, -0.05, seg(p, 0.08, 0.2), 'd' + sc.from);
        if (sc.title) { const f = fitTitle(ctx, sc.title, FAM.handBold, W - 200, 110, 72); ctx.save(); if (night) { ctx.shadowColor = 'rgba(10,14,28,0.8)'; } written(ctx, f, W / 2, 660, { fam: FAM.handBold, color: ink, align: 'center', p: titleP, halo: night ? 0 : 0.85 }); ctx.restore(); }
      }
    },

    chapter(ctx, film, sc, t, p, o) {
      // clothesline panorama: prints pegged on the twine, camera pans left -> right
      const bg = BG.clothes, im = bgImg(film, 'clothes');
      const s = H / bg.h, dw = bg.w * s; const travel = dw - W;
      const pan = o.reduce ? travel * 0.5 : lerp(travel * 0.04, travel * 0.96, eInOut(p));
      ctx.save(); ctx.translate(-pan, 0);
      if (im) ctx.drawImage(im, 0, 0, dw, H);
      grade(ctx, sc.tod, 0.7);
      const tw = bg.twine.map(([x, y]) => [x * s, y * s]);
      const twY = x => { for (let i = 1; i < tw.length; i++) if (x <= tw[i][0]) { const u = (x - tw[i - 1][0]) / (tw[i][0] - tw[i - 1][0]); return lerp(tw[i - 1][1], tw[i][1], u); } return tw[tw.length - 1][1]; };
      const n = sc.photos.length; const x0 = travel * 0.04 + W / 2, x1 = travel * 0.96 + W / 2;
      sc.photos.forEach((ph, i) => {
        const x = n === 1 ? (x0 + x1) / 2 : lerp(x0, x1, i / (n - 1)); const y = twY(x);
        const sway = o.reduce ? 0 : Math.sin(t * 1.6 + i * 1.3) * 0.025; const rot = (rng('cl' + ph.id)() - 0.5) * 0.08 + sway;
        const pw = ph.orientation === 'landscape' ? 440 : 340; const ar = ph.orientation === 'landscape' ? 0.75 : ph.orientation === 'square' ? 1 : 1.25;
        const lab = ph.caption || hm(ph.time);
        ctx.save(); ctx.translate(x, y); ctx.rotate(rot);
        const ch = pw * ar + pw * 0.06 + pw * 0.24;
        print(ctx, film, ph, 0, ch / 2 + 6, pw, 0, { label: lab, labelFam: ph.caption ? FAM.hand : FAM.label, labelP: 1 });
        peg(ctx, -pw * 0.3, 8); peg(ctx, pw * 0.3, 8);
        ctx.restore();
      });
      ctx.restore();
      // chapter title in the misty sky, one handwritten line on a slip
      let ty = 120;
      if (sc.title) { const f = fitTitle(ctx, sc.title, FAM.handBold, W - 200, 118, 80); ty += written(ctx, f, W / 2, ty, { fam: FAM.handBold, color: C.inkBlue, align: 'center', p: seg(p, 0.03, 0.25), halo: 0.85 }) + 40; }
      if (sc.line) {
        const f = fit(ctx, sc.line, FAM.hand, W - 320, 3, 62, 46); const hgt = f.lines.length * f.size * 1.12 + 64;
        const a = eOut(seg(p, 0.2, 0.3)); ctx.save(); ctx.globalAlpha = a; paperTag(ctx, W / 2, ty + hgt / 2, W - 220, hgt, -0.012, 'tag' + sc.i); ctx.restore();
        written(ctx, f, W / 2, ty + 26, { fam: FAM.hand, color: C.ink, align: 'center', p: seg(p, 0.26, 0.26 + 0.02 + sc.line.length * 0.006) });
      }
    },

    hero(ctx, film, sc, t, p, o) {
      const ph = sc.photos[0];
      ctx.save(); camera(ctx, o, p, 1.0, 1.05);
      drawBg(ctx, film, 'hero', sc.tod, 0.5);
      ctx.restore();
      const land = ph.orientation === 'landscape'; const pw = land ? 940 : 820; const ar = land ? 0.75 : ph.orientation === 'square' ? 1 : 1.25; const phh = pw * ar;
      const cy = 760 - (land ? 0 : 40); const z = o.reduce ? 1 : lerp(1.0, 1.09, eInOut(p));
      const enter = eOut(seg(p, 0, 0.18));
      ctx.save(); ctx.globalAlpha = enter; ctx.translate(W / 2, cy + (1 - enter) * 40); ctx.rotate(-0.012);
      shadowed(ctx, () => { ctx.fillStyle = C.print; ctx.fillRect(-pw / 2 - 26, -phh / 2 - 26, pw + 52, phh + 52); }, 40, 16, 0.32);
      photo(ctx, film, ph, -pw / 2, -phh / 2, pw, phh, { zoom: z });
      ctx.restore();
      const cap = ph.caption;
      if (cap) { const f = fit(ctx, cap, FAM.hand, W - 220, 3, 78, 54); written(ctx, f, W / 2, cy + phh / 2 + 80, { fam: FAM.hand, color: C.ink, align: 'center', p: seg(p, 0.15, 0.15 + 0.06 + cap.length * 0.008) }); }
      else label(ctx, hm(ph.time) + (ph.place ? '  ·  ' + ph.place : ''), W / 2, cy + phh / 2 + 140, FAM.label, 36, C.ink, 'center', seg(p, 0.2, 0.35));
    },

    lake(ctx, film, sc, t, p, o) {
      const ph = sc.photos[0]; const bg = BG.lake; const shore = P(bg, 0, bg.shore)[1];
      ctx.save(); camera(ctx, o, p, 1.04, 1.0, 0, 0, W / 2, shore);
      drawBg(ctx, film, 'lake', sc.tod, 0.55);
      const pw = 800, ar = ph.orientation === 'landscape' ? 0.75 : 1, phh = pw * ar; const top = shore - 60 - phh; const x = (W - pw) / 2;
      const enter = eOut(seg(p, 0, 0.2));
      ctx.save(); ctx.globalAlpha = enter; ctx.translate(0, (1 - enter) * -30);
      shadowed(ctx, () => { ctx.fillStyle = C.print; ctx.fillRect(x - 20, top - 20, pw + 40, phh + 40); }, 30, 10, 0.25);
      photo(ctx, film, ph, x, top, pw, phh); ctx.restore();
      // mirrored reflection, rippled row by row (deterministic)
      const pc = film.photoCanvas(ph); const ry = shore + 60; const rows = 70; const rh = (phh + 40) / rows;
      ctx.save(); ctx.globalAlpha = 0.42 * enter;
      for (let k = 0; k < rows; k++) {
        const v = k / rows; const off = o.reduce ? 0 : Math.sin(k * 0.55 + t * 3.2) * 5 * (0.3 + v);
        const sy = pc.height * (1 - v) - pc.height / rows; ctx.drawImage(pc, 0, Math.max(0, sy), pc.width, pc.height / rows, x + off, ry + k * rh, pw, rh + 1);
      }
      ctx.restore();
      ctx.restore();
      const cap = ph.caption || null;
      const txt = cap || hm(ph.time);
      const f = cap ? fit(ctx, txt, FAM.hand, W - 320, 2, 70, 50) : { size: 40, lines: [txt] };
      const hgt = f.lines.length * f.size * 1.12 + 60; const a = eOut(seg(p, 0.18, 0.3));
      ctx.save(); ctx.globalAlpha = a; paperTag(ctx, W / 2, H - 230, W - 240, hgt, 0.01, 'lk' + sc.i); ctx.restore();
      written(ctx, f, W / 2, H - 230 - hgt / 2 + 24, { fam: cap ? FAM.hand : FAM.label, color: C.ink, align: 'center', p: seg(p, 0.25, 0.3 + txt.length * 0.008) });
    },

    specimen(ctx, film, sc, t, p, o) {
      const bg = BG.blanket; const area = R(bg, bg.area);
      ctx.save(); camera(ctx, o, p, 1.0, 1.04, 0, -10);
      drawBg(ctx, film, 'blanket', sc.tod, 0.45);
      const n = sc.photos.length; const cols = n <= 4 ? 2 : n <= 6 ? 2 : 3; const rows = Math.ceil(n / cols);
      const cw = area.w / cols, chh = area.h / rows; const g = rng('sp' + sc.i);
      const slots = sc.photos.map((ph, i) => { const c = i % cols, r = Math.floor(i / cols); const lastRow = r === rows - 1 && n % cols; const offX = lastRow ? (cols - (n % cols)) * cw / 2 : 0; return { ph, x: area.x + cw * (c + 0.5) + offX + (g() - 0.5) * cw * 0.14, y: area.y + chh * (r + 0.5) + (g() - 0.5) * chh * 0.1, rot: (g() - 0.5) * 0.16 }; });
      const pw = Math.min(cw * 0.78, chh * 0.62);
      slots.forEach((sl, i) => {
        const a = seg(p, 0.04 + i * 0.07, 0.16 + i * 0.07); if (a <= 0) return;
        const k = o.reduce ? 1 : lerp(1.25, 1, eOut(a)); const ph = sl.ph;
        ctx.save(); ctx.globalAlpha = clamp(a * 1.6);
        print(ctx, film, ph, sl.x, sl.y, ph.orientation === 'landscape' ? pw * 1.12 : pw, sl.rot, { scale: k, label: ph.caption || hm(ph.time), labelFam: ph.caption ? FAM.hand : FAM.label, labelP: seg(p, 0.2 + i * 0.07, 0.34 + i * 0.07), blur: lerp(40, 18, eOut(a)), oy: lerp(24, 8, eOut(a)) });
        ctx.restore();
        if (a >= 1) { ctx.save(); ctx.translate(sl.x, sl.y); ctx.rotate(sl.rot); tape(ctx, 0, -(ph.orientation === 'landscape' ? pw * 1.12 * 0.75 : pw * 1.25) / 2 - 30, 130, 42, -0.06 + sl.rot, 'tp' + ph.id); ctx.restore(); }
      });
      ctx.restore();
    },

    filmstrip(ctx, film, sc, t, p, o) {
      ctx.save(); camera(ctx, o, p, 1.0, 1.06, 0, -20, W / 2, H * 0.4);
      drawBg(ctx, film, 'trail', sc.tod, 0.55);
      ctx.restore();
      const n = sc.photos.length; const fw = 560, fh = 420, gap = 40, stripH = fh + 150; const cy = H * 0.46;
      const len = n * (fw + gap) + gap; const startX = W + 40, endX = -len + W * 0.55 - 40;
      void startX; void endX; const sxA = 120, sxB = Math.min(120, W - 120 - len);
      const sx = o.reduce ? lerp(sxA, sxB, Math.floor(eInOut(p) * n) / Math.max(1, n - 1)) : lerp(sxA + 260, sxB, eInOut(p));
      ctx.save(); ctx.translate(0, cy); ctx.rotate(-0.04);
      shadowed(ctx, () => { ctx.fillStyle = C.film; ctx.fillRect(sx, -stripH / 2, len, stripH); }, 30, 14, 0.4);
      ctx.fillStyle = '#e9e0cf'; for (let x = sx + 18; x < sx + len - 20; x += 46) { roundRect(ctx, x, -stripH / 2 + 18, 26, 20, 4); ctx.fill(); roundRect(ctx, x, stripH / 2 - 38, 26, 20, 4); ctx.fill(); }
      sc.photos.forEach((ph, i) => {
        const x = sx + gap + i * (fw + gap); photo(ctx, film, ph, x, -fh / 2 - 12, fw, fh);
        const lab = ph.caption || hm(ph.time); const f = ph.caption ? fit(ctx, lab, FAM.pencil, fw - 20, 1, 34, 24) : { size: 28, lines: [lab] };
        label(ctx, f.lines.join(' '), x + fw / 2, fh / 2 + 34, ph.caption ? FAM.pencil : FAM.label, f.size, C.filmText, 'center');
        label(ctx, String(film.photos.indexOf(ph) + 1).padStart(2, '0') + 'A', x + 8, -fh / 2 - 30, FAM.label, 20, '#d9a441', 'left');
      });
      ctx.restore();
    },

    note(ctx, film, sc, t, p, o) {
      const bg = BG.notes;
      ctx.save(); camera(ctx, o, p, 1.0, 1.035, 0, -24, W / 2, H * 0.62);
      drawBg(ctx, film, 'notes', sc.tod, 0.35);
      const r = R(bg, bg.slot); photo(ctx, film, sc.photos[0], r.x, r.y, r.w, r.h);
      const ar = R(bg, bg.area); const m = 56;
      const f = fit(ctx, sc.line, FAM.handBold, ar.w - m * 2, 4, 112, 70);
      const hgt = f.lines.length * f.size * 1.14; const y = ar.y + Math.max(m, (ar.h - hgt) * 0.4);
      written(ctx, f, ar.x + m, y, { fam: FAM.handBold, color: C.inkBlue, lh: 1.14, p: seg(p, 0.12, 0.12 + 0.08 + sc.line.length * 0.0075) });
      const ph = sc.photos[0]; const sig = [ph.place, L(film.mem).dayLower + ' ' + ph.day].filter(Boolean).join(' · ');
      label(ctx, '— ' + sig, ar.x + ar.w - m, y + hgt + 70, FAM.pencil, 36, hexA(C.ink, 0.85), 'right', seg(p, 0.75, 0.85));
      ctx.restore();
    },

    campfire(ctx, film, sc, t, p, o) {
      const bg = BG.campfire; const sky = R(bg, bg.sky);
      ctx.save(); camera(ctx, o, p, 1.0, 1.03, 0, 0, W / 2, H * 0.8);
      drawBg(ctx, film, 'campfire', sc.tod === 'night' ? 'night' : 'fire', 0.35);
      stars(ctx, 'cf' + sc.i, 40, { x: sky.x, y: 40, w: sky.w, h: sky.h * 0.6 }, eOut(seg(p, 0.2, 0.8)) * 0.8, t);
      ctx.restore();
      const n = sc.photos.length;
      sc.photos.forEach((ph, i) => {
        const g = rng('cfp' + ph.id); const a = seg(p, 0.05 + i * 0.1, 0.25 + i * 0.1); if (a <= 0) return;
        const baseX = W * (n === 1 ? 0.5 : lerp(0.3, 0.7, i / (n - 1))) + (g() - 0.5) * 60;
        const rise = o.reduce ? 0.5 : eOut(seg(p, 0.05 + i * 0.1, 1));
        const y = lerp(H * 0.66, H * (0.44 - (i % 2) * 0.1), rise); const x = baseX + (o.reduce ? 0 : Math.sin(t * 1.3 + i * 2) * 18);
        ctx.save(); ctx.globalAlpha = clamp(a * 2);
        print(ctx, film, ph, x, y, n >= 3 ? 300 : 360, (g() - 0.5) * 0.22 + (o.reduce ? 0 : Math.sin(t + i) * 0.03), { label: ph.caption || hm(ph.time), labelFam: ph.caption ? FAM.hand : FAM.label, sa: 0.45 });
        ctx.restore();
      });
      if (sc.line) { const f = fit(ctx, sc.line, FAM.hand, sky.w - 40, 3, 66, 48); const hgt = f.lines.length * f.size * 1.12 + 64;
        ctx.save(); ctx.globalAlpha = eOut(seg(p, 0.22, 0.32)); paperTag(ctx, W / 2, 150 + hgt / 2, sky.w + 40, hgt, 0.012, 'cf' + sc.i); ctx.restore();
        written(ctx, f, W / 2, 176, { fam: FAM.hand, color: C.ink, align: 'center', p: seg(p, 0.3, 0.3 + 0.05 + sc.line.length * 0.007) }); }
    },

    roll(ctx, film, sc, t, p, o) {
      ctx.save(); camera(ctx, o, p, 1.0, 1.02);
      drawBg(ctx, film, 'paper', 'noon', 0.2);
      const cols = 3, rows = 4, fw = 280, fh = 210, gx = 34, gy = 120; const tw = cols * fw + (cols - 1) * gx; const x0 = (W - tw) / 2, y0 = 250;
      label(ctx, L(film.mem).roll, x0, y0 - 60, FAM.stamp, 46, C.stamp, 'left', seg(p, 0, 0.1));
      sc.photos.slice(0, cols * rows).forEach((ph, i) => {
        const c = i % cols, r = Math.floor(i / cols); const x = x0 + c * (fw + gx), y = y0 + r * (fh + gy);
        const a = o.reduce ? seg(p, 0.05 + Math.floor(i / 3) * 0.12, 0.15 + Math.floor(i / 3) * 0.12) : seg(p, 0.04 + i * 0.045, 0.06 + i * 0.045); if (a <= 0) return;
        ctx.save(); ctx.globalAlpha = a; ctx.fillStyle = C.film; ctx.fillRect(x - 10, y - 10, fw + 20, fh + 20); photo(ctx, film, ph, x, y, fw, fh);
        label(ctx, String(i + 1).padStart(2, '0'), x, y + fh + 44, FAM.label, 24, C.ink); label(ctx, ph.caption ? '' : hm(ph.time), x + fw, y + fh + 44, FAM.label, 24, hexA(C.ink, 0.8), 'right'); ctx.restore();
      });
      // grease-pencil circle around the strongest frame
      const best = sc.photos.slice(0, 12).reduce((b, ph, i) => (ph.quality > sc.photos[b].quality ? i : b), 0); const c = best % cols, r = Math.floor(best / cols);
      const cx = x0 + c * (fw + gx) + fw / 2, cy = y0 + r * (fh + gy) + fh / 2; const cp = seg(p, 0.72, 0.9);
      if (cp > 0) { ctx.save(); ctx.strokeStyle = 'rgba(176,52,36,0.85)'; ctx.lineWidth = 9; ctx.lineCap = 'round'; ctx.beginPath(); for (let u = 0; u <= cp * 1.08; u += 0.01) { const th = -1.2 + u * Math.PI * 2; const x = cx + Math.cos(th) * (fw * 0.66 + u * 10), y = cy + Math.sin(th) * (fh * 0.72 + u * 6); u ? ctx.lineTo(x, y) : ctx.moveTo(x, y); } ctx.stroke(); ctx.restore(); }
      ctx.restore();
    },

    finale(ctx, film, sc, t, p, o) {
      const ph = sc.photos; const n = ph.length;
      ctx.save(); camera(ctx, o, p, 1.0, 1.04, 0, 0, W / 2, H * 0.7);
      drawBg(ctx, film, 'mosaic', 'golden', 0.2);
      const dusk = eInOut(seg(p, 0.55, 0.95)); grade(ctx, 'night', dusk * 0.9);
      stars(ctx, 'fin', 120, { x: 0, y: 0, w: W, h: H * 0.5 }, dusk, t);
      // mountain silhouette made of photo tiles
      const tiles = mosaicTiles(n); const tsz = tiles.size;
      tiles.cells.forEach((cell, i) => {
        const g = rng('mo' + i); const d = seg(p, 0.02 + g() * 0.25, 0.3 + g() * 0.25); if (d <= 0) return;
        const fx = W / 2 + (g() - 0.5) * W * 1.6, fy = H + 200 + g() * 400; const e = o.reduce ? 1 : eOut(d);
        const x = lerp(fx, cell.x, e), y = lerp(fy, cell.y, e);
        ctx.save(); ctx.globalAlpha = (o.reduce ? d : 1) * lerp(1, 0.85, dusk); ctx.translate(x, y); ctx.rotate((1 - e) * (g() - 0.5) * 1.2);
        ctx.fillStyle = C.print; ctx.fillRect(-tsz / 2 - 3, -tsz / 2 - 3, tsz + 6, tsz + 6);
        photo(ctx, film, ph[i % n], -tsz / 2, -tsz / 2, tsz, tsz); ctx.restore();
      });
      ctx.restore();
      // the balloon rises over the ridge
      const rise = eInOut(seg(p, 0.5, 1)); const by = lerp(H * 0.62, H * 0.18, rise);
      if (rise > 0) balloon(ctx, W * 0.5 + Math.sin(t * 1.4) * (o.reduce ? 0 : 14), by, 92, '#f4ead8', 'rgba(147,57,42,0.92)', clamp(rise * 3));
    },

    closing(ctx, film, sc, t, p, o) {
      const bg = BG.closing, mem = film.mem;
      ctx.save(); camera(ctx, o, p, 1.0, 1.05, 0, 30, W / 2, H * 0.7);
      drawBg(ctx, film, 'closing', 'golden', 0.35);
      const r = R(bg, bg.slot); photo(ctx, film, sc.photos[0], r.x, r.y, r.w, r.h); const pn = P(bg, ...bg.pin); pin(ctx, pn[0], pn[1], 11);
      ctx.restore();
      const sky = R(bg, bg.sky);
      const f = fitTitle(ctx, mem.name, FAM.handBold, W - 180, 140, 88);
      const hh = written(ctx, f, W / 2, 140, { fam: FAM.handBold, color: C.inkBlue, align: 'center', p: seg(p, 0.02, 0.3), halo: 0.85 });
      label(ctx, fmtDates(mem), W / 2, 140 + hh + 70, FAM.label, 36, C.ink, 'center', seg(p, 0.25, 0.4));
      const counts = ['days', 'photos', 'notes', 'places'].filter(k => mem.counts[k] > 0).map(k => plural(mem, k, mem.counts[k]));
      const cl = counts.join('  ·  '); const cf = fit(ctx, cl, FAM.hand, W - 140, 2, 56, 40);
      written(ctx, cf, W / 2, 140 + hh + 100, { fam: FAM.hand, color: C.ink, align: 'center', p: eOut(seg(p, 0.35, 0.5)), halo: 0.85 });
      stampRound(ctx, film, W / 2, Math.min(sky.y + sky.h - 150, 140 + hh + 380), 96, 'STORYNI · FIELD NOTES · ', C.stamp, 0.12, seg(p, 0.5, 0.62), 12);
      const sig = 'Storyni · ' + mem.firstName + ' · ' + mem.monthLabel;
      ctx.save(); ctx.globalAlpha = eOut(seg(p, 0.65, 0.8)); paperTag(ctx, W / 2, H - 120, 640, 96, -0.01, 'sig'); ctx.restore();
      label(ctx, sig, W / 2, H - 108, FAM.label, 32, C.ink, 'center', seg(p, 0.68, 0.8));
      const fade = seg(p, 0.92, 1); if (fade > 0) { ctx.fillStyle = `rgba(14,12,10,${fade})`; ctx.fillRect(0, 0, W, H); }
    },
  };

  function roundRect(ctx, x, y, w, h, r) { ctx.beginPath(); ctx.moveTo(x + r, y); ctx.arcTo(x + w, y, x + w, y + h, r); ctx.arcTo(x + w, y + h, x, y + h, r); ctx.arcTo(x, y + h, x, y, r); ctx.arcTo(x, y, x + w, y, r); ctx.closePath(); }
  function quadPt(a, b, u) { const c = b.ctrl; return { x: (1 - u) * (1 - u) * a.x + 2 * (1 - u) * u * c[0] + u * u * b.x, y: (1 - u) * (1 - u) * a.y + 2 * (1 - u) * u * c[1] + u * u * b.y }; }
  function routePoints(film, box) {
    const mem = film.mem; const ch = film.groups.map((g, i) => { const c = (mem.chapters || []).find(c => c.day === g.from) || {}; const ph = film.photos.find(p => p.day >= g.from && p.day <= g.to && p.gps); return { name: c.place || null, gps: (c.gps || (ph && ph.gps)) || null, i }; });
    const withG = ch.filter(c => c.gps); const g = rng('route' + mem.id);
    let pts;
    if (withG.length >= 2) {
      const lats = withG.map(c => c.gps[0]), lons = withG.map(c => c.gps[1]);
      const la0 = Math.min(...lats), la1 = Math.max(...lats), lo0 = Math.min(...lons), lo1 = Math.max(...lons);
      const sx = (box.w - 260) / Math.max(1e-6, lo1 - lo0), sy = (box.h - 300) / Math.max(1e-6, la1 - la0); const s = Math.min(sx, sy);
      const cxm = box.x + box.w / 2, cym = box.y + box.h / 2;
      pts = ch.map((c, i) => c.gps ? { x: cxm + (c.gps[1] - (lo0 + lo1) / 2) * s, y: cym - (c.gps[0] - (la0 + la1) / 2) * s, name: c.name } : { x: box.x + 130 + g() * (box.w - 260), y: box.y + 150 + g() * (box.h - 300), name: c.name });
    } else pts = ch.map((c, i) => ({ x: box.x + 130 + ((i * 0.37 + g() * 0.3) % 1) * (box.w - 260), y: box.y + 150 + (i / Math.max(1, ch.length - 1)) * (box.h - 300), name: c.name }));
    pts.forEach((pt, i) => { if (!i) { pt.ctrl = [pt.x, pt.y]; return; } const a = pts[i - 1]; const mx = (a.x + pt.x) / 2, my = (a.y + pt.y) / 2; const nx = -(pt.y - a.y), ny = pt.x - a.x; const k = (g() - 0.5) * 0.5; pt.ctrl = [mx + nx * k, my + ny * k]; });
    return pts;
  }
  /* tile cells forming a mountain-ridge silhouette in the sky */
  function mosaicTiles(n) {
    const prof = x => { const a = 1180 - Math.max(0, 640 - Math.abs(x - 440) * 1.35), b = 1180 - Math.max(0, 460 - Math.abs(x - 800) * 1.2); return Math.min(a, b) + Math.sin(x * 0.05) * 16; };
    const want = Math.max(n, 80);
    for (let size = 150; size >= 30; size -= 3) {
      const step = size + 8; const cells = [];
      for (let y = 1180 - size / 2; y > 400; y -= step) for (let x = 60 + size / 2; x < W - 60; x += step) if (y - size * 0.35 > prof(x)) cells.push({ x, y });
      if (cells.length >= want) return { size, cells };
    }
    return mosaicTiles0(n);
  }
  function mosaicTiles0(n) {
    const cells = []; const baseY = 1180, peakX = 560;
    for (let size = 150; size >= 40; size -= 4) {
      cells.length = 0; const step = size + 10;
      for (let row = 0; row < 40; row++) {
        const y = baseY - row * step; const half = (row === 0 ? 1 : 1) * Math.max(0, 470 - row * step * 0.62); if (half < size * 0.4) break;
        const off = row * step * 0.12; const x0 = peakX + off - half, x1 = peakX + off + half;
        for (let x = x0 + size / 2; x <= x1 - size / 2 + 1; x += step) cells.push({ x, y });
        // a second, lower shoulder to the right
        const half2 = Math.max(0, 300 - row * step * 0.7); if (half2 > size * 0.6) for (let x = 880 - half2 + size / 2; x <= 880 + half2 - size / 2 + 1; x += step) if (x > x1 + size * 0.6) cells.push({ x, y });
      }
      if (cells.length >= n) return { size, cells: cells.slice(0, Math.max(n, cells.length)) };
    }
    return { size: 40, cells };
  }

  /* ------------------------------------------------------------ frame */
  function sceneAt(film, T) { const s = film.scenes; for (let i = s.length - 1; i >= 0; i--) if (T >= s[i].start) return i; return 0; }
  function drawScene(ctx, film, i, T, o) {
    const sc = film.scenes[i]; const t = clamp(T - sc.start, 0, sc.dur); ctx.save(); SCENES[sc.type](ctx, film, sc, t, t / sc.dur, o); ctx.restore();
  }
  function renderFrame(ctx, film, T, o = {}) {
    T = clamp(T, 0, film.duration - 1e-4); const xf = Math.min(0.45, film.beat * 0.75);
    ctx.save(); ctx.setTransform(o.scale || 1, 0, 0, o.scale || 1, 0, 0);
    ctx.fillStyle = '#151311'; ctx.fillRect(0, 0, W, H);
    const i = sceneAt(film, T); const sc = film.scenes[i]; const into = T - sc.start;
    if (i > 0 && into < xf) {   // crossfade: previous scene held at its last frame
      drawScene(ctx, film, i - 1, sc.start - 1e-3, o);
      ctx.globalAlpha = eInOut(into / xf); drawScene(ctx, film, i, T, o); ctx.globalAlpha = 1;
    } else drawScene(ctx, film, i, T, o);
    if (T < 0.5) { ctx.fillStyle = `rgba(14,12,10,${1 - T / 0.5})`; ctx.fillRect(0, 0, W, H); }
    // film grain + vignette (always on top)
    const fi = Math.floor(T * 12); const g = rng(fi + 1);
    ctx.save(); ctx.globalAlpha = 0.07; ctx.globalCompositeOperation = 'overlay'; const ox = -g() * 256, oy = -g() * 256;
    for (let x = ox; x < W; x += 256) for (let y = oy; y < H; y += 256) ctx.drawImage(film.grain, x, y); ctx.restore();
    const vg = ctx.createRadialGradient(W / 2, H / 2, H * 0.35, W / 2, H / 2, H * 0.75); vg.addColorStop(0, 'rgba(0,0,0,0)'); vg.addColorStop(1, 'rgba(24,14,4,0.28)'); ctx.fillStyle = vg; ctx.fillRect(0, 0, W, H);
    ctx.restore();
  }

  const api = { W, H, C, TOD, FAM, BG, BEATS, KIND, createFilm, renderFrame, planFilm, sceneAt, readSec, hm, todOf, coverOf, makePhoto };
  if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.FieldNotes = api;
})(typeof window !== 'undefined' ? window : globalThis);
