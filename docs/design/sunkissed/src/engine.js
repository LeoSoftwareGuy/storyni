const SK = (function () {
  'use strict';
  const W = 540, H = 960, BEAT = 0.6, TR = 1.0;
  // Asset root. In the Design canvas build (Main.dc.html) this is '/_blob/' and the values below are upload ids.
  const B = (typeof window !== 'undefined' && window.SK_ASSET_ROOT) || '../assets/';
  const URLS = {
    p01: 'plates/p01.jpg',
    p02: 'plates/p02.jpg',
    p03: 'plates/p03.jpg',
    p04: 'plates/p04.jpg',
    p05: 'plates/p05.jpg',
    p06: 'plates/p06.jpg',
    p07: 'plates/p07.jpg',
    p08: 'plates/p08.jpg',
    p09: 'plates/p09.jpg',
    p10: 'plates/p10.jpg',
    p11: 'plates/p11.jpg',
    p12: 'plates/p12.jpg',
    p13: 'plates/p13.jpg',
    glasses: 'cutouts/glasses.png',
    lemon: 'cutouts/lemon.png',
    coffee: 'cutouts/coffee.png',
    camera: 'cutouts/camera.png',
    candle: 'cutouts/candle.png'
  };
  const FONTS = { 500: 'fonts/caveat-500.woff2', 700: 'fonts/caveat-700.woff2' };
  // foreground cut-out rects (fractions of frame) for Rule 4 parallax
  const FG = {
    glasses: [0.0, 0.0667, 0.4319, 0.2566], lemon: [0.7986, 0.6930, 0.2014, 0.1574],
    coffee: [0.3208, 0.0, 0.3583, 0.1946], camera: [0.1375, 0.6891, 0.7292, 0.2574], candle: [0.3778, 0.8341, 0.2444, 0.1419]
  };
  const C = { gold: '#E9B04C', coral: '#E46F55', cream: '#FBF1DE', paper: '#FBF8F1', turq: '#2FA89F', ink: '#4A3022', inkSoft: '#6B4A36' };
  const HAND = '"SKHand", "Caveat", "Segoe Print", "Bradley Hand", cursive';

  // ---------- math ----------
  const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
  const sat = (x) => clamp(x, 0, 1);
  const lerp = (a, b, t) => a + (b - a) * t;
  const seg = (u, a, b) => sat((u - a) / (b - a));
  const E = {
    io: (t) => t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2,
    out: (t) => 1 - Math.pow(1 - t, 3),
    in: (t) => t * t * t,
    sine: (t) => -(Math.cos(Math.PI * t) - 1) / 2,
    back: (t) => { const c1 = 1.9, c3 = c1 + 1; return 1 + c3 * Math.pow(t - 1, 3) + c1 * Math.pow(t - 1, 2); },
    bounce: (t) => { const n = 7.5625, d = 2.75; if (t < 1 / d) return n * t * t; if (t < 2 / d) return n * (t -= 1.5 / d) * t + 0.75; if (t < 2.5 / d) return n * (t -= 2.25 / d) * t + 0.9375; return n * (t -= 2.625 / d) * t + 0.984375; }
  };
  function hash(n) { n = Math.imul(n ^ 0x5bd1e995, 0x27d4eb2d); n ^= n >>> 15; n = Math.imul(n, 0x85ebca6b); n ^= n >>> 13; return ((n >>> 0) % 100000) / 100000; }
  const h2 = (a, b) => hash(a * 7919 + b * 104729 + 13);
  function rng(seed) { let s = (seed * 2654435761) >>> 0 || 1; return () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; }; }
  function vnoise(x, seed) { const i = Math.floor(x), f = x - i, a = h2(i, seed), b = h2(i + 1, seed); const t = f * f * (3 - 2 * f); return a + (b - a) * t; }
  const wob = (t, f, seed) => vnoise(t * f, seed) * 2 - 1;

  function mk(w, h) { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; }

  // ---------- assets ----------
  const IMG = {};
  let loaded = false;
  function loadAll() {
    const keys = Object.keys(URLS);
    const fonts = (typeof FontFace !== 'undefined' && document.fonts) ? Object.keys(FONTS).map((w) => { try { const f = new FontFace('SKHand', 'url(' + B + FONTS[w] + ')', { weight: w }); document.fonts.add(f); return f.load().catch(() => null); } catch (e) { return null; } }) : [];
    return Promise.all(fonts.concat(keys.map((k) => new Promise((res) => {
      const im = new Image(); im.onload = () => { IMG[k] = im; res(); }; im.onerror = () => res(); im.src = B + URLS[k];
    })))).then(() => { buildTextures(); loaded = true; });
  }

  const TEX = {};
  function buildTextures() {
    // grain tiles
    TEX.grain = [0, 1, 2, 3].map((k) => {
      const c = mk(192, 192), x = c.getContext('2d'), d = x.createImageData(192, 192), r = rng(91 + k);
      for (let i = 0; i < d.data.length; i += 4) { const v = r() * 255; d.data[i] = d.data[i + 1] = d.data[i + 2] = v; d.data[i + 3] = 26; }
      x.putImageData(d, 0, 0); return c;
    });
    // leaf shadow sprite
    {
      const c = mk(600, 600), x = c.getContext('2d'), r = rng(7); x.translate(90, 90);
      x.filter = 'blur(7px)';
      x.fillStyle = 'rgba(70,45,25,1)';
      for (let b = 0; b < 5; b++) {
        const bx = 60 + r() * 300, by = 60 + r() * 300, ang = r() * 6.28;
        x.save(); x.translate(bx, by); x.rotate(ang);
        x.lineWidth = 3; x.strokeStyle = 'rgba(70,45,25,1)'; x.beginPath(); x.moveTo(-90, 0); x.lineTo(90, 0); x.stroke();
        for (let l = 0; l < 7; l++) {
          const lx = -80 + l * 26, side = l % 2 ? 1 : -1;
          x.save(); x.translate(lx, 0); x.rotate(side * (0.6 + r() * 0.4)); x.beginPath(); x.ellipse(0, side * 18, 9 + r() * 4, 22 + r() * 6, 0, 0, 6.283); x.fill(); x.restore();
        }
        x.restore();
      }
      TEX.leaf = c;
    }
    // soft glow sprite
    {
      const c = mk(128, 128), x = c.getContext('2d'), g = x.createRadialGradient(64, 64, 0, 64, 64, 64);
      g.addColorStop(0, 'rgba(255,240,200,1)'); g.addColorStop(0.25, 'rgba(255,210,140,0.55)'); g.addColorStop(1, 'rgba(255,180,90,0)');
      x.fillStyle = g; x.fillRect(0, 0, 128, 128); TEX.glow = c;
    }
    // cloud wisp sprite
    {
      const c = mk(300, 120), x = c.getContext('2d'), r = rng(33);
      x.filter = 'blur(10px)'; x.fillStyle = 'rgba(255,250,244,0.55)';
      for (let i = 0; i < 9; i++) { x.beginPath(); x.ellipse(40 + r() * 220, 50 + r() * 25, 30 + r() * 40, 12 + r() * 10, 0, 0, 6.283); x.fill(); }
      TEX.cloud = c;
    }
    // caustics tile (cellular F2-F1)
    {
      const S = 160, c = mk(S, S), x = c.getContext('2d'), d = x.createImageData(S, S), r = rng(5), pts = [];
      for (let i = 0; i < 26; i++) pts.push([r() * S, r() * S]);
      for (let y = 0; y < S; y++) for (let xx = 0; xx < S; xx++) {
        let f1 = 1e9, f2 = 1e9;
        for (const p of pts) for (let ox = -1; ox <= 1; ox++) for (let oy = -1; oy <= 1; oy++) {
          const dx = xx - (p[0] + ox * S), dy = y - (p[1] + oy * S), dd = dx * dx + dy * dy;
          if (dd < f1) { f2 = f1; f1 = dd; } else if (dd < f2) f2 = dd;
        }
        const e = Math.sqrt(f2) - Math.sqrt(f1), v = Math.pow(sat(1 - e / 7), 3) * 255, i = (y * S + xx) * 4;
        d.data[i] = 255; d.data[i + 1] = 250; d.data[i + 2] = 225; d.data[i + 3] = v;
      }
      x.putImageData(d, 0, 0); TEX.caustic = c;
    }
    // fog texture for the note glass (from plate 09)
    if (IMG.p09) {
      const c = mk(W, H), x = c.getContext('2d');
      x.filter = 'blur(5px) brightness(1.06) saturate(0.95)';
      x.drawImage(IMG.p09, 0, 0, W, H); x.filter = 'none';
      x.fillStyle = 'rgba(252,246,240,0.42)'; x.fillRect(0, 0, W, H);
      x.globalCompositeOperation = 'destination-in';
      const g = x.createLinearGradient(0.12 * W, 0, 0.9 * W, 0);
      g.addColorStop(0, 'rgba(0,0,0,0)'); g.addColorStop(0.05, 'rgba(0,0,0,1)'); g.addColorStop(0.95, 'rgba(0,0,0,1)'); g.addColorStop(1, 'rgba(0,0,0,0)');
      x.fillStyle = g; x.fillRect(0.1 * W, 0.04 * H, 0.82 * W, 0.94 * H);
      x.globalCompositeOperation = 'destination-out'; x.fillRect(0, 0, 0.1 * W, H); x.fillRect(0.92 * W, 0, W, H); x.fillRect(0, 0, W, 0.04 * H);
      TEX.fog = c;
    }
    TEX.fogLayer = mk(W, H);
    TEX.tmp = mk(W, H);
  }

  // ---------- placeholder photos ----------
  const PHOTO_CACHE = {};
  function photoCanvas(ph) {
    const key = ph.id + ':' + ph.theme + ':' + ph.aspect;
    if (PHOTO_CACHE[key]) return PHOTO_CACHE[key];
    const ar = ph.aspect === 'p' ? 0.75 : ph.aspect === 'l' ? 1.333 : 1;
    const w = ar >= 1 ? 360 : Math.round(360 * ar), h = ar >= 1 ? Math.round(360 / ar) : 360;
    const c = mk(w, h), x = c.getContext('2d'), r = rng(ph.id * 31 + 7);
    const sky = (t, b) => { const g = x.createLinearGradient(0, 0, 0, h); g.addColorStop(0, t); g.addColorStop(1, b); x.fillStyle = g; x.fillRect(0, 0, w, h); };
    const th = ph.theme;
    if (th === 'sea' || th === 'pool') {
      if (th === 'sea') {
        sky('#8ec9e6', '#fbe3c4');
        x.fillStyle = '#fff4d6'; x.beginPath(); x.arc(w * (0.2 + r() * 0.6), h * 0.28, w * 0.07, 0, 6.283); x.fill();
        const hy = h * (0.42 + r() * 0.1);
        let g = x.createLinearGradient(0, hy, 0, h); g.addColorStop(0, '#2f9fb4'); g.addColorStop(1, '#7fd6d0'); x.fillStyle = g; x.fillRect(0, hy, w, h - hy);
        x.strokeStyle = 'rgba(255,255,255,0.5)'; x.lineWidth = 2;
        for (let i = 0; i < 9; i++) { const yy = hy + 10 + r() * (h - hy - 30); x.beginPath(); x.moveTo(r() * w, yy); x.lineTo(r() * w, yy + 2); x.stroke(); }
        x.fillStyle = '#f2d7a8'; x.beginPath(); x.moveTo(0, h); x.lineTo(0, h * 0.86); x.quadraticCurveTo(w * 0.5, h * 0.78, w, h * 0.9); x.lineTo(w, h); x.fill();
        x.fillStyle = '#e46f55'; x.beginPath(); x.ellipse(w * 0.7, h * 0.86, w * 0.12, h * 0.025, -0.1, 0, 6.283); x.fill();
      } else {
        sky('#5fcfd0', '#1f9bb0');
        x.strokeStyle = 'rgba(255,255,255,0.55)'; x.lineWidth = 3;
        for (let i = 0; i < 14; i++) { x.beginPath(); const yy = r() * h; x.moveTo(0, yy); for (let xx = 0; xx <= w; xx += 20) x.lineTo(xx, yy + Math.sin(xx * 0.05 + i) * 6); x.stroke(); }
        x.fillStyle = '#fbf1de'; x.fillRect(w * 0.72, 0, w * 0.28, h);
        x.fillStyle = '#e46f55'; for (let i = 0; i < 4; i++) x.fillRect(w * 0.76, h * (0.12 + i * 0.22), w * 0.2, h * 0.08);
      }
    } else if (th === 'town') {
      sky('#a7d4ea', '#fde7c8');
      const cols = ['#d98a5c', '#e8b46a', '#c96b4e', '#efc994', '#b9704f'];
      x.fillStyle = '#c96b4e'; const tx = w * (0.25 + r() * 0.5); x.fillRect(tx, h * 0.12, w * 0.08, h * 0.6); x.fillRect(tx - 4, h * 0.1, w * 0.08 + 8, h * 0.04);
      let xx = 0; while (xx < w) { const bw = w * (0.12 + r() * 0.16), bh = h * (0.28 + r() * 0.3); x.fillStyle = cols[Math.floor(r() * cols.length)]; x.fillRect(xx, h - bh, bw, bh);
        x.fillStyle = 'rgba(90,50,30,0.55)'; for (let k = 0; k < 4; k++) x.fillRect(xx + bw * 0.2 + (k % 2) * bw * 0.4, h - bh + bh * (0.2 + Math.floor(k / 2) * 0.3), bw * 0.15, bh * 0.12); xx += bw; }
    } else if (th === 'hills') {
      sky('#f6d7a6', '#fff1d9');
      x.fillStyle = '#fff2cf'; x.beginPath(); x.arc(w * (0.3 + r() * 0.4), h * 0.3, w * 0.08, 0, 6.283); x.fill();
      const layers = ['#c9b36d', '#a9a057', '#8d8a4a', '#6e7a3e'];
      layers.forEach((col, i) => { x.fillStyle = col; x.beginPath(); const by = h * (0.45 + i * 0.13); x.moveTo(0, h); x.lineTo(0, by);
        for (let k = 0; k <= 6; k++) x.quadraticCurveTo(w * (k / 6 - 0.08), by - h * (0.05 + r() * 0.06), w * k / 6, by + (r() - 0.5) * 12); x.lineTo(w, h); x.fill(); });
      x.fillStyle = '#3f4a2a'; for (let i = 0; i < 5; i++) { const cx = r() * w, cy = h * (0.55 + r() * 0.2); x.beginPath(); x.ellipse(cx, cy, 6, 26, 0, 0, 6.283); x.fill(); }
    } else if (th === 'food') {
      sky('#f3e2c6', '#e9cfa6');
      x.strokeStyle = 'rgba(140,100,60,0.25)'; x.lineWidth = 2; for (let i = 0; i < 8; i++) { x.beginPath(); x.moveTo(i * w / 8, 0); x.lineTo(i * w / 8, h); x.stroke(); }
      x.fillStyle = '#fffaf0'; x.beginPath(); x.arc(w * 0.45, h * 0.52, Math.min(w, h) * 0.3, 0, 6.283); x.fill();
      x.strokeStyle = '#e9b04c'; x.lineWidth = 6; for (let i = 0; i < 14; i++) { x.beginPath(); x.arc(w * 0.45 + (r() - 0.5) * 60, h * 0.52 + (r() - 0.5) * 60, 10 + r() * 14, r() * 6, r() * 6 + 3); x.stroke(); }
      x.fillStyle = '#c4452f'; for (let i = 0; i < 5; i++) { x.beginPath(); x.arc(w * 0.45 + (r() - 0.5) * 70, h * 0.52 + (r() - 0.5) * 70, 6, 0, 6.283); x.fill(); }
      x.fillStyle = 'rgba(228,111,85,0.7)'; x.beginPath(); x.arc(w * 0.82, h * 0.2, Math.min(w, h) * 0.1, 0, 6.283); x.fill();
    } else { // night
      sky('#1e2c55', '#d98a5c');
      x.fillStyle = '#2a1f2a'; x.fillRect(0, h * 0.72, w, h * 0.28);
      for (let i = 0; i < 12; i++) { const cx = i * w / 11, cy = h * 0.18 + Math.sin(i / 11 * 3.14) * h * 0.1; const g = x.createRadialGradient(cx, cy, 0, cx, cy, 16); g.addColorStop(0, 'rgba(255,230,170,1)'); g.addColorStop(1, 'rgba(255,190,90,0)'); x.fillStyle = g; x.fillRect(cx - 16, cy - 16, 32, 32); }
      x.fillStyle = '#ffd98a'; for (let i = 0; i < 6; i++) x.fillRect(r() * w, h * (0.76 + r() * 0.15), 8, 10);
    }
    // gentle photographic finish
    const v = x.createRadialGradient(w / 2, h / 2, Math.min(w, h) * 0.3, w / 2, h / 2, Math.max(w, h) * 0.75);
    v.addColorStop(0, 'rgba(0,0,0,0)'); v.addColorStop(1, 'rgba(60,30,10,0.28)'); x.fillStyle = v; x.fillRect(0, 0, w, h);
    PHOTO_CACHE[key] = c; return c;
  }

  // ---------- mock trip data (all film text comes from here) ----------
  const TRIP = {
    title: 'Tuscany', dates: '12 – 24 JUL 2026', brand: 'made with Storyni',
    places: ['Florence', 'Siena', 'San Gimignano', 'Pienza', 'Montepulciano', 'Bagno Vignoni', "Val d'Orcia", 'Porto Ercole', 'Lucca', 'Cortona'],
    quest: ['Climb the Torre del Mangia', 'Swim at Bagno Vignoni', 'Pici in Pienza', "Sunset over Val d'Orcia", 'Gelato in every town', 'Train to Lucca'],
    noteShort: 'Long lunches, cold drinks,\nnowhere to be.',
    noteLong: 'Long lunches, cold drinks,\nnowhere to be. Siena at golden\nhour, swimming in the warm\nsprings, gelato twice a day.\nWe should never leave.'
  };

  // ---------- plans (hand-solved instances of the planner rules) ----------
  // ph: photo ids shown; c: carried-in photo id (already in ph). Range: [min,max]
  const RANGE = { open: [1, 1], quest: [0, 1], day1: [1, 3], env: [2, 4], hero: [1, 1], pair: [2, 3], rack: [4, 6], montage: [5, 8], note: [0, 1], water: [2, 4], night: [2, 3], finale: [6, 12], ending: [0, 0] };
  const NAME = { open: 'Opening postcard', quest: 'Quest list', day1: 'Day page · one place', env: 'Day page · 2+ places', hero: 'Hero', pair: 'Pair', rack: 'Rack', montage: 'Montage', note: 'Note page', water: 'Water', night: 'Summer night', finale: 'Finale', ending: 'Ending' };
  const BEATS = { open: [7, 8, 10], quest: [6, 7, 10], day1: [6, 7, 9], env: [8, 10, 12], hero: [7, 8, 10], pair: [7, 8, 10], rack: [10, 13, 14], montage: [9, 12, 14], note: [6, 7, 12], water: [8, 9, 11], night: [8, 9, 11], finale: [11, 12, 14], ending: [6, 7, 8] };
  const PLANS = {
    5: { beats: { open: 10, quest: 8, day1: 9, hero: 10, night: 11, finale: 14, ending: 8 }, quest: 3, note: 'short',
      s: [['open', [0]], ['quest', []], ['day1', [1, 2]], ['hero', [3]], ['night', [3, 4], 3], ['finale', [4, 0, 1, 2, 3, 4], 4], ['ending', []]] },
    12: { quest: 4, note: 'short',
      s: [['open', [0]], ['quest', []], ['day1', [1, 2]], ['hero', [3]], ['water', [3, 4, 5], 3], ['rack', [5, 6, 7, 8, 9], 5], ['pair', [10, 11, 9], 9], ['note', [11], 11], ['finale', [0, 2, 3, 6, 8, 10, 1]], ['ending', []]] },
    18: { quest: 5, note: 'short',
      s: [['open', [0]], ['quest', []], ['day1', [1, 2]], ['montage', [2, 3, 4, 5, 6, 7, 8], 2], ['note', [8], 8], ['pair', [9, 10]], ['rack', [10, 11, 12, 13, 14], 10], ['hero', [15]], ['night', [15, 16, 17], 15], ['finale', [17, 0, 1, 4, 9, 11, 13, 15, 6], 17], ['ending', []]] },
    30: { quest: 6, note: 'long',
      s: [['open', [0]], ['quest', []], ['day1', [1, 2, 3]], ['hero', [4]], ['env', [4, 5, 6], 4], ['rack', [6, 7, 8, 9, 10, 11], 6], ['pair', [12, 13, 11], 11], ['note', [13], 13], ['night', [14, 15]], ['montage', [15, 16, 17, 18, 19, 20, 21, 22], 15], ['water', [22, 23, 24], 22], ['finale', [24, 0, 2, 4, 7, 9, 12, 14, 17, 19, 21, 23], 24], ['ending', []]] }
  };
  const REVEAL = { hero: 1, pair: 1, montage: 1 };
  const BALLOON = { open: ['top edge', 'right edge'], day1: ['left edge', 'top edge'], env: ['shadow, top-right corner', 'shadow, bottom-left corner'], rack: ['from behind the rack', 'rises behind the awning'], water: ['right edge', 'left edge'], night: ['bottom-left corner', 'fades into the lights'], finale: ['rises from the horizon', 'carried across the cut'], ending: ['carried across the cut', 'shrinks to a speck'] };

  function band(n) { return n === 0 ? '–' : n === 1 ? 'solo' : n <= 3 ? 'small' : 'crowd'; }

  function buildPlan(N, rangeMode) {
    const P = PLANS[N];
    const photos = [];
    for (let i = 0; i < N; i++) photos.push({ id: i, aspect: ['l', 'p', 's', 'l', 'p'][i % 5], theme: null, place: '', day: 1, hour: 12 });
    const scenes = []; let t = 0, day = 0;
    P.s.forEach((row, i) => {
      const type = row[0]; let ph = row[1].slice(); let carry = row.length > 2 ? row[2] : null;
      if (rangeMode && type !== 'finale' && type !== 'ending' && type !== 'open') {
        const [mn, mx] = RANGE[type]; const want = rangeMode === 'min' ? mn : mx;
        let next = 0; const pool = []; for (let k = 0; k < N; k++) if (ph.indexOf(k) < 0) pool.push(k);
        while (ph.length > want) { const idx = ph.findIndex((p) => p !== carry); ph.splice(idx >= 0 ? idx : ph.length - 1, 1); }
        while (ph.length < want && pool.length) ph.push(pool[(next++ * 7 + i) % pool.length]);
        if (carry !== null && ph.indexOf(carry) < 0) carry = null;
      }
      const isDay = type === 'day1' || type === 'env';
      if (isDay) day += (day === 0 ? 1 : 1 + (i % 2));
      const bts = (P.beats && P.beats[type]) || (type === 'montage' ? clamp(4 + ph.length * 1.25, 9, 14) : BEATS[type][1]);
      const sc = { i, type, name: NAME[type], photos: ph, carryIn: carry, carryOut: null, start: t, beats: bts, dur: bts * BEAT, day: isDay ? day : 0, quest: P.quest, note: P.note === 'long' ? TRIP.noteLong : TRIP.noteShort, balloon: !!BALLOON[type], tIn: null };
      t += sc.dur; scenes.push(sc);
    });
    // carries out
    for (let i = 1; i < scenes.length; i++) if (scenes[i].carryIn !== null && scenes[i - 1].photos.indexOf(scenes[i].carryIn) >= 0) scenes[i - 1].carryOut = scenes[i].carryIn; else scenes[i].carryIn = null;
    // balloon carry: finale -> ending
    for (let i = 1; i < scenes.length; i++) { scenes[i].balloonCarry = scenes[i - 1].type === 'finale' && scenes[i].type === 'ending'; scenes[i - 1].balloonCarryOut = scenes[i].balloonCarry; }
    // photo metadata from where each photo first appears (mock: trip order = film order)
    const seen = {}; let ord = 0, envPlace = 0;
    const nPlaces = clamp(Math.round(N / 3), 3, TRIP.places.length), nDays = clamp(Math.round(N / 2.5), 2, 12);
    scenes.forEach((s) => {
      s.photos.forEach((id, k) => {
        if (seen[id]) return; seen[id] = 1; const p = photos[id], o = ord++;
        p.day = 1 + Math.floor(o * nDays / N); p.place = TRIP.places[Math.floor(o * nPlaces / N)];
        if (s.type === 'env') p.place = TRIP.places[(Math.floor(o * nPlaces / N) + 1 + envPlace++) % TRIP.places.length];
        p.theme = s.type === 'water' ? (k % 2 ? 'pool' : 'sea') : s.type === 'night' ? 'night' : ['town', 'hills', 'food', 'sea', 'town', 'hills'][id % 6];
        p.hour = s.type === 'night' ? 21 : s.type === 'day1' ? [18, 7, 13, 20][(p.day + id) % 4] : 10 + (id % 8);
      });
    });
    scenes.forEach((s) => { if (s.type === 'day1' || s.type === 'env') { const first = s.photos.find((id) => id !== s.carryIn); s.day = photos[first != null ? first : s.photos[0]].day; } });
    photos.forEach((p) => { if (!p.theme) p.theme = ['town', 'hills', 'food'][p.id % 3]; if (!p.place) p.place = TRIP.places[p.id % TRIP.places.length]; });
    // transitions: montage enters by flash, water enters/exits by splash, otherwise alternate leak/flare; never twice in a row
    let prev = null;
    for (let i = 1; i < scenes.length; i++) {
      const a = scenes[i - 1], b = scenes[i]; let tr;
      if (b.type === 'montage') tr = 'flash';
      else if (b.type === 'water') tr = 'splash';
      else if (a.type === 'water' && prev !== 'splash') tr = 'splash';
      else tr = prev === 'leak' ? 'flare' : prev === 'flare' ? 'leak' : (i % 2 ? 'leak' : 'flare');
      if (tr === prev) tr = tr === 'leak' ? 'flare' : 'leak';
      b.tIn = tr; prev = tr;
    }
    const total = t;
    return { N, scenes, photos, total, checks: checkPlan(scenes, N, total) };
  }

  function checkPlan(S, N, total) {
    const out = [];
    let bandOK = true, sameType = false;
    for (let i = 1; i < S.length; i++) { const a = band(S[i - 1].photos.length), b = band(S[i].photos.length); if (a !== '–' && a === b) bandOK = false; if (S[i].type === S[i - 1].type) sameType = true; }
    out.push({ ok: bandOK, text: 'Photo bands alternate (solo / small / crowd)' });
    const rv = S.map((s) => REVEAL[s.type] ? 1 : 0); let adj = false; for (let i = 1; i < rv.length; i++) if (rv[i] && rv[i - 1]) adj = true;
    const nrv = rv.reduce((a, b) => a + b, 0);
    out.push({ ok: nrv <= 3 && !adj, text: 'Reveals: ' + nrv + ' of 3 max, none back to back' });
    const cuts = S.length - 1, carries = S.filter((s, i) => i > 0 && (s.carryIn !== null || s.balloonCarry)).length;
    out.push({ ok: carries * 2 >= cuts, text: 'Carry-overs: ' + carries + ' of ' + cuts + ' cuts' });
    out.push({ ok: total <= 75, text: 'Length ' + total.toFixed(1) + ' s (≤ 75 s)' });
    const bal = S.filter((s) => s.balloon).length; out.push({ ok: bal >= 5, text: 'Balloon in ' + bal + ' scenes' });
    const shown = {}; S.forEach((s) => s.photos.forEach((p) => shown[p] = 1)); const ns = Object.keys(shown).length;
    out.push({ ok: N < 30 ? ns === N : ns >= 0.7 * N, text: 'Photos shown ' + ns + ' / ' + N });
    const cc = {}; S.forEach((s) => { if (s.carryIn !== null) cc[s.carryIn] = (cc[s.carryIn] || 0) + 1; }); const chained = Object.keys(cc).filter((k) => cc[k] > 1);
    out.push({ ok: !chained.length, text: chained.length ? 'Photo carried more than once: ' + chained.map((k) => +k + 1).join(', ') : 'Each photo carried across one cut at most' });
    let trOK = true; for (let i = 2; i < S.length; i++) if (S[i].tIn === S[i - 1].tIn) trOK = false;
    out.push({ ok: trOK && !sameType, text: 'No repeated transition or scene type in a row' });
    return out;
  }

  // ---------- drawing helpers ----------
  function cam(ctx, c, depth) {
    const f = depth || 1, s = 1 + (c.s - 1) * f, cx = 0.5 + (c.cx - 0.5) * f, cy = 0.5 + (c.cy - 0.5) * f;
    ctx.setTransform(s, 0, 0, s, W / 2 - cx * W * s + (c.dx || 0), H / 2 - cy * H * s + (c.dy || 0));
  }
  function camClamp(c) { const m = 0.5 / c.s; c.cx = clamp(c.cx, m, 1 - m); c.cy = clamp(c.cy, m, 1 - m); return c; }
  function toScreen(c, x, y) { return [(x - c.cx * W) * c.s + W / 2 + (c.dx || 0), (y - c.cy * H) * c.s + H / 2 + (c.dy || 0)]; }
  function plate(ctx, k) { if (IMG[k]) ctx.drawImage(IMG[k], 0, 0, W, H); else { ctx.fillStyle = '#f3dfc0'; ctx.fillRect(0, 0, W, H); } }
  function fg(ctx, k, c, depth, extra) {
    const r = FG[k]; if (!IMG[k]) return; ctx.save(); cam(ctx, c, depth); if (extra) extra(ctx);
    ctx.drawImage(IMG[k], r[0] * W, r[1] * H, r[2] * W, r[3] * H); ctx.restore();
  }
  function leafShadow(ctx, T, ox, oy, sc, alpha, seed) {
    if (!TEX.leaf) return;
    ctx.save(); ctx.globalCompositeOperation = 'multiply'; ctx.globalAlpha = alpha;
    const a = Math.sin(T * 0.9 + seed) * 0.05 + wob(T, 0.4, seed) * 0.04;
    ctx.translate(ox * W + Math.sin(T * 0.7 + seed) * 7, oy * H + Math.cos(T * 0.6 + seed) * 5); ctx.rotate(a + seed); ctx.scale(sc, sc);
    ctx.drawImage(TEX.leaf, -300, -300); ctx.restore();
  }
  function dapple(ctx, T, seed, n, region, alpha) {
    ctx.save(); ctx.globalCompositeOperation = 'screen';
    for (let i = 0; i < n; i++) {
      const x = (region[0] + h2(i, seed) * region[2]) * W + Math.sin(T * 0.6 + i) * 14, y = (region[1] + h2(i, seed + 1) * region[3]) * H + Math.cos(T * 0.5 + i * 2) * 10;
      const r = 16 + h2(i, seed + 2) * 26; ctx.globalAlpha = alpha * (0.6 + 0.4 * Math.sin(T * 1.3 + i * 1.7));
      ctx.drawImage(TEX.glow, x - r, y - r, r * 2, r * 2);
    }
    ctx.restore();
  }
  function dust(ctx, T, seed, n, alpha) {
    ctx.save(); ctx.globalCompositeOperation = 'screen'; ctx.fillStyle = '#fff3d6';
    for (let i = 0; i < n; i++) {
      const sp = 0.012 + h2(i, seed) * 0.02, x = ((h2(i, seed + 3) + T * sp * 0.6) % 1) * W + Math.sin(T * 0.8 + i) * 10;
      const y = ((h2(i, seed + 5) - T * sp * 0.4 + 10) % 1) * H; const r = 0.8 + h2(i, seed + 7) * 1.8;
      ctx.globalAlpha = alpha * (0.4 + 0.6 * Math.abs(Math.sin(T * 1.1 + i)));
      ctx.beginPath(); ctx.arc(x, y, r, 0, 6.283); ctx.fill();
    }
    ctx.restore();
  }
  function hand(ctx, text, x, y, size, p, o) {
    o = o || {}; if (p <= 0) return;
    ctx.save(); ctx.font = (o.weight || 700) + ' ' + size + 'px ' + HAND; ctx.textBaseline = 'alphabetic';
    const w = ctx.measureText(text).width; const align = o.align || 'center';
    const x0 = align === 'center' ? x - w / 2 : align === 'right' ? x - w : x;
    ctx.translate(x0, y); if (o.rot) ctx.rotate(o.rot);
    ctx.beginPath(); ctx.rect(-4, -size * 1.2, (w + 8) * sat(p), size * 1.8); ctx.clip();
    if (o.shadow) { ctx.shadowColor = o.shadow; ctx.shadowBlur = 8; }
    ctx.globalAlpha = o.alpha == null ? 1 : o.alpha;
    ctx.fillStyle = o.color || C.ink; ctx.textAlign = 'left'; ctx.fillText(text, 0, 0);
    ctx.restore();
    return w;
  }
  function photoInto(ctx, ph, x, y, w, h) {
    const pc = photoCanvas(ph), ar = pc.width / pc.height, tr = w / h;
    let sw = pc.width, sh = pc.height, sx = 0, sy = 0;
    if (ar > tr) { sw = pc.height * tr; sx = (pc.width - sw) / 2; } else { sh = pc.width / tr; sy = (pc.height - sh) * 0.4; }
    ctx.drawImage(pc, sx, sy, sw, sh, x, y, w, h);
  }
  function developFx(ctx, x, y, w, h, d) {
    if (d >= 1) return;
    const e = E.sine(sat(d));
    ctx.save();
    ctx.globalAlpha = 0.35 * Math.sin(Math.PI * e); ctx.globalCompositeOperation = 'multiply'; ctx.fillStyle = '#8fb3c4'; ctx.fillRect(x, y, w, h);
    ctx.globalCompositeOperation = 'source-over'; ctx.globalAlpha = 0.75 * Math.pow(1 - e, 1.4); ctx.fillStyle = '#d9d4ca'; ctx.fillRect(x, y, w, h);
    ctx.restore();
  }
  function sweep(ctx, x, y, w, h, p, a) {
    if (p <= 0 || p >= 1) return;
    ctx.save(); ctx.beginPath(); ctx.rect(x, y, w, h); ctx.clip(); ctx.globalCompositeOperation = 'screen';
    const cx = x + lerp(-0.5, 1.5, p) * w, g = ctx.createLinearGradient(cx - w * 0.3, y, cx + w * 0.3, y + h * 0.4);
    g.addColorStop(0, 'rgba(255,255,255,0)'); g.addColorStop(0.5, 'rgba(255,250,235,' + (a || 0.45) + ')'); g.addColorStop(1, 'rgba(255,255,255,0)');
    ctx.fillStyle = g; ctx.fillRect(x, y, w, h); ctx.restore();
  }
  // print geometry (instant film). kind: print | postcard | stamp
  function printDims(ph, w, kind) {
    if (kind === 'postcard') { const ar = ph.aspect === 'p' ? 0.7 : 1.42; return { w, h: w / ar, wx: w * 0.045, wy: w * 0.045, ww: w * 0.91, wh: w / ar - w * 0.09 }; }
    if (kind === 'stamp') return { w, h: w * 1.2, wx: w * 0.1, wy: w * 0.1, ww: w * 0.8, wh: w * 1.0 };
    const a = ph.aspect === 'p' ? 0.82 : ph.aspect === 'l' ? 1.22 : 1;
    const ww = w * 0.88, wh = ww / a; return { w, h: w * 0.06 + wh + w * 0.25, wx: w * 0.06, wy: w * 0.06, ww, wh };
  }
  function drawPrint(ctx, ph, x, y, w, rot, o) {
    o = o || {}; const kind = o.kind || 'print', d = printDims(ph, w, kind);
    ctx.save(); ctx.translate(x, y); ctx.rotate(rot || 0); if (o.scale) ctx.scale(o.scale, o.scale);
    if (o.sx) ctx.scale(o.sx, 1);
    ctx.globalAlpha = o.alpha == null ? 1 : o.alpha;
    const L = -d.w / 2, T0 = -d.h / 2;
    const lift = o.lift || 0;
    ctx.shadowColor = 'rgba(80,45,20,' + (0.32 + lift * 0.2) + ')'; ctx.shadowBlur = (o.shadow == null ? 14 : o.shadow) + lift * 16; ctx.shadowOffsetX = 3 + lift * 4; ctx.shadowOffsetY = 7 + lift * 10 + (o.fall || 0);
    if (kind === 'stamp') {
      ctx.fillStyle = '#fffaf2'; ctx.beginPath(); const r = d.w * 0.045, n = 8, m = 10;
      ctx.rect(L, T0, d.w, d.h); ctx.fill(); ctx.shadowColor = 'transparent';
      ctx.globalCompositeOperation = 'destination-out';
      for (let i = 0; i <= n; i++) { ctx.beginPath(); ctx.arc(L + i * d.w / n, T0, r, 0, 6.283); ctx.arc(L + i * d.w / n, T0 + d.h, r, 0, 6.283); ctx.fill(); }
      for (let i = 0; i <= m; i++) { ctx.beginPath(); ctx.arc(L, T0 + i * d.h / m, r, 0, 6.283); ctx.arc(L + d.w, T0 + i * d.h / m, r, 0, 6.283); ctx.fill(); }
      ctx.globalCompositeOperation = 'source-over';
    } else {
      const g = ctx.createLinearGradient(0, T0, 0, T0 + d.h); g.addColorStop(0, kind === 'postcard' ? '#fbf3e3' : '#fdfbf6'); g.addColorStop(1, kind === 'postcard' ? '#f1e4cb' : '#f4efe6');
      ctx.fillStyle = g; ctx.fillRect(L, T0, d.w, d.h);
    }
    ctx.shadowColor = 'transparent';
    const px = L + d.wx, py = T0 + d.wy;
    photoInto(ctx, ph, px, py, d.ww, d.wh);
    if (o.dev != null) developFx(ctx, px, py, d.ww, d.wh, o.dev);
    if (o.sweep != null) sweep(ctx, px, py, d.ww, d.wh, o.sweep);
    if (o.light) { ctx.save(); ctx.globalCompositeOperation = 'screen'; ctx.globalAlpha = o.light; ctx.fillStyle = '#fff0cf'; ctx.fillRect(L, T0, d.w, d.h); ctx.restore(); }
    if (lift > 0) { const lg = ctx.createLinearGradient(0, T0 + d.h * 0.55, 0, T0 + d.h); lg.addColorStop(0, 'rgba(255,255,255,0)'); lg.addColorStop(1, 'rgba(255,248,230,' + (0.35 * lift) + ')'); ctx.fillStyle = lg; ctx.fillRect(L, T0 + d.h * 0.55, d.w, d.h * 0.45); }
    if (o.caption && kind === 'print' && o.capP > 0) hand(ctx, o.caption, 0, T0 + d.wy + d.wh + d.w * 0.16, Math.max(11, d.w * 0.12), o.capP, { color: C.inkSoft });
    if (o.caption && kind === 'postcard' && o.capP > 0) {
      ctx.save(); ctx.font = '700 ' + Math.max(11, d.w * 0.1) + 'px ' + HAND; const tw = ctx.measureText(o.caption).width; ctx.restore();
      ctx.save(); ctx.globalAlpha = 0.9 * sat(o.capP * 3); ctx.fillStyle = '#fbf1de'; ctx.fillRect(L + d.wx + 6, T0 + d.h - d.w * 0.2, tw + 14, d.w * 0.13); ctx.restore();
      hand(ctx, o.caption, L + d.wx + 13, T0 + d.h - d.w * 0.1, Math.max(11, d.w * 0.1), o.capP, { align: 'left', color: C.ink });
    }
    if (o.peg) { ctx.fillStyle = '#c9a074'; ctx.fillRect(-5, T0 - 10, 10, 20); ctx.fillStyle = 'rgba(80,50,30,0.6)'; ctx.fillRect(-1, T0 - 10, 2, 20); }
    ctx.restore();
    return d;
  }
  function inkStamp(ctx, text, x, y, size, p, rot, color) {
    if (p <= 0) return;
    const k = E.out(seg(p, 0, 0.35)), sq = p < 0.35 ? 1 : 1 + Math.sin(seg(p, 0.35, 0.7) * Math.PI) * 0.12;
    const sc = lerp(1.7, 1, k);
    ctx.save(); ctx.translate(x, y); ctx.rotate(rot); ctx.scale(sc * sq, sc / sq); ctx.globalAlpha = sat(p * 4) * 0.88;
    ctx.font = '700 ' + size + 'px "DM Sans", system-ui, sans-serif'; const w = ctx.measureText(text).width;
    ctx.strokeStyle = color; ctx.lineWidth = 2.4; ctx.strokeRect(-w / 2 - 12, -size * 0.95, w + 24, size * 1.55);
    ctx.lineWidth = 1; ctx.strokeRect(-w / 2 - 8, -size * 0.8, w + 16, size * 1.25);
    ctx.fillStyle = color; ctx.textAlign = 'center'; ctx.fillText(text, 0, size * 0.32);
    // ink texture
    ctx.globalCompositeOperation = 'destination-out';
    for (let i = 0; i < 70; i++) { ctx.globalAlpha = 0.5; ctx.beginPath(); ctx.arc((h2(i, 3) - 0.5) * (w + 24), (h2(i, 4) - 0.5) * size * 1.6, 0.6 + h2(i, 5) * 1.6, 0, 6.283); ctx.fill(); }
    ctx.restore();
  }
  function sunGlyph(ctx, x, y, r, p, color) {
    if (p <= 0) return;
    const k = p < 0.4 ? E.out(p / 0.4) : 1, sq = p < 0.4 ? 1 : 1 + Math.sin(seg(p, 0.4, 0.75) * Math.PI) * 0.14;
    ctx.save(); ctx.translate(x, y); ctx.scale(lerp(1.8, 1, k) * sq, lerp(1.8, 1, k) / sq); ctx.globalAlpha = sat(p * 4) * 0.92;
    ctx.fillStyle = color; ctx.strokeStyle = color; ctx.lineWidth = 2.6; ctx.lineCap = 'round';
    ctx.beginPath(); ctx.arc(0, 0, r * 0.45, 0, 6.283); ctx.fill();
    for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4; ctx.beginPath(); ctx.moveTo(Math.cos(a) * r * 0.65, Math.sin(a) * r * 0.65); ctx.lineTo(Math.cos(a) * r, Math.sin(a) * r); ctx.stroke(); }
    ctx.strokeStyle = '#fffaf0'; ctx.lineWidth = 2.2; ctx.beginPath(); ctx.moveTo(-r * 0.2, 0); ctx.lineTo(-r * 0.04, r * 0.16); ctx.lineTo(r * 0.24, -r * 0.18); ctx.stroke();
    ctx.restore();
  }
  function puff(ctx, x, y, p, seed) {
    if (p <= 0 || p >= 1) return;
    ctx.save(); ctx.fillStyle = 'rgba(200,170,130,1)';
    for (let i = 0; i < 10; i++) { const a = h2(i, seed) * 6.283, d = E.out(p) * (14 + h2(i, seed + 1) * 18); ctx.globalAlpha = (1 - p) * 0.5; ctx.beginPath(); ctx.arc(x + Math.cos(a) * d, y + Math.sin(a) * d * 0.6, 1.5 + (1 - p) * 2, 0, 6.283); ctx.fill(); }
    ctx.restore();
  }

  // ---------- balloon ----------
  function drawBalloon(ctx, x, y, s, T, o) {
    o = o || {}; ctx.save(); ctx.translate(x, y); ctx.rotate(Math.sin(T * 1.3) * 0.05 + (o.tilt || 0)); ctx.scale(s / 100, s / 100); ctx.globalAlpha = o.alpha == null ? 1 : o.alpha;
    if (o.shadow) {
      ctx.fillStyle = 'rgba(60,35,20,1)'; ctx.filter = 'blur(6px)';
      ctx.beginPath(); ctx.moveTo(0, 40); ctx.bezierCurveTo(-46, 10, -50, -60, 0, -62); ctx.bezierCurveTo(50, -60, 46, 10, 0, 40); ctx.fill(); ctx.fillRect(-9, 52, 18, 13); ctx.filter = 'none'; ctx.restore(); return;
    }
    const env = new Path2D(); env.moveTo(0, 40); env.bezierCurveTo(-46, 10, -50, -60, 0, -62); env.bezierCurveTo(50, -60, 46, 10, 0, 40);
    ctx.save(); ctx.clip(env);
    ctx.fillStyle = o.dark ? '#c99a86' : C.cream; ctx.fillRect(-60, -70, 120, 120);
    ctx.fillStyle = o.dark ? '#a4523f' : C.coral;
    for (let i = -2; i <= 2; i += 2) { ctx.beginPath(); ctx.ellipse(i * 12, -10, 7, 60, 0, 0, 6.283); ctx.fill(); }
    const g = ctx.createLinearGradient(-50, 0, 50, 0); g.addColorStop(0, 'rgba(255,255,255,0.25)'); g.addColorStop(0.6, 'rgba(0,0,0,0)'); g.addColorStop(1, 'rgba(70,30,10,0.25)'); ctx.fillStyle = g; ctx.fillRect(-60, -70, 120, 120);
    ctx.restore();
    ctx.strokeStyle = o.dark ? '#6a4636' : '#8a5a3c'; ctx.lineWidth = 1.6;
    ctx.beginPath(); ctx.moveTo(-14, 33); ctx.lineTo(-8, 53); ctx.moveTo(14, 33); ctx.lineTo(8, 53); ctx.stroke();
    ctx.fillStyle = o.dark ? '#6a4636' : '#a8744c'; ctx.fillRect(-9, 52, 18, 13); ctx.fillStyle = C.turq; ctx.fillRect(-9, 52, 18, 3);
    ctx.restore();
  }
  // balloon path per scene: returns {x,y,s,alpha,...} in frame px, or null
  function balloonPath(type, u, D) {
    const p = sat(u / D);
    switch (type) {
      case 'open': { const a = E.out(seg(u, 0.4, 2.2)); return { x: W * lerp(0.86, 1.12, E.in(seg(p, 0.55, 1))) + Math.sin(u) * 4, y: H * lerp(-0.08, 0.13, a) + Math.sin(u * 1.4) * 4, s: 26 }; }
      case 'day1': return { x: W * lerp(-0.1, 0.72, E.sine(seg(p, 0, 0.85))), y: H * lerp(0.48, -0.12, E.in(seg(p, 0.35, 1))) + Math.sin(u * 1.2) * 5, s: 34 + p * 6 };
      case 'env': return { x: W * lerp(1.15, -0.2, p), y: H * lerp(-0.1, 1.05, p), s: 150, shadow: true, alpha: 0.13 };
      case 'rack': { const a = E.out(seg(p, 0.05, 0.4)); return { x: W * lerp(0.93, 0.6, p), y: H * lerp(0.13, -0.02, E.in(seg(p, 0.6, 1))) + Math.sin(u) * 3, s: 22, alpha: a * (1 - seg(p, 0.85, 1)) }; }
      case 'water': return { x: W * lerp(1.12, -0.12, p), y: H * (0.1 + Math.sin(p * 3) * 0.02), s: 24 };
      case 'night': { const q = E.sine(p); return { x: W * lerp(-0.1, 0.18, q), y: H * lerp(1.0, 0.28, q), s: 30, dark: true, alpha: 1 - seg(p, 0.8, 1) }; }
      case 'finale': return { x: W * 0.64 + Math.sin(u * 0.7) * 8, y: H * lerp(0.86, 0.06, E.sine(seg(p, 0.25, 1))), s: 30 + p * 8, alpha: seg(p, 0.22, 0.3) };
      case 'ending': return { x: W * 0.62 + Math.sin(u * 0.9) * 16, y: H * lerp(0.3, 0.04, (E.out(p) + p) / 2), s: lerp(48, 4, (E.out(p) + p) / 2), alpha: 1 - seg(p, 0.92, 1) };
    }
    return null;
  }
  function sceneBalloon(ctx, sc, u, T, skip) {
    if (!sc.balloon || skip) return;
    const b = balloonPath(sc.type, u, sc.dur); if (!b) return;
    drawBalloon(ctx, b.x, b.y, b.s, T, b);
  }

  // ---------- scenes ----------
  const SC = {};
  const pr = (plan, id) => plan.photos[id];
  const capOf = (ph) => ph.place;

  // 1 OPENING POSTCARD
  SC.open = {
    cam(sc, u) { const D = sc.dur, k = E.io(seg(u, 0, D * 0.5)); const q = sat(u / D); return camClamp({ s: lerp(1.6, 1.04, k) + q * 0.09, cx: lerp(0.82, 0.5, k) + Math.sin(u * 0.5) * 0.01, cy: lerp(0.79, 0.5, k) - q * 0.02 }); },
    slot(sc, u) { return { x: W * 0.5, y: H * 0.45, w: W * 0.3, rot: -0.05 }; },
    draw(ctx, sc, u, T, plan, hide) {
      const D = sc.dur, c = this.cam(sc, u);
      cam(ctx, c); plate(ctx, 'p01');
      leafShadow(ctx, T, 0.92, 0.18, 1.3, 0.2, 1); leafShadow(ctx, T, 0.05, 0.72, 1.4, 0.18, 4);
      dapple(ctx, T, 3, 6, [0.1, 0.1, 0.8, 0.8], 0.18);
      // cover photo drops
      const ph = pr(plan, sc.photos[0]); const t0 = D * 0.24, k = seg(u, t0, t0 + 0.9);
      if (ph && k > 0 && hide !== ph.id) {
        const s = this.slot(sc, u), b = E.bounce(k), br = 1 + 0.015 * Math.sin(u * 1.2);
        drawPrint(ctx, ph, s.x, s.y - (1 - b) * 30, s.w, s.rot + (1 - k) * -0.12, { scale: lerp(1.35, 1, b) * br, fall: (1 - b) * 22, shadow: 12 + (1 - b) * 20, sweep: seg(u, D * 0.55, D * 0.85), alpha: sat(k * 3) });
      }
      hand(ctx, TRIP.title, W * 0.5, H * 0.615, 44, E.sine(seg(u, D * 0.42, D * 0.42 + 1.2)), {});
      inkStamp(ctx, TRIP.dates, W * 0.5, H * 0.66, 15, seg(u, D * 0.66, D * 0.66 + 0.5), -0.04, C.turq);
      sceneBalloon(ctx, sc, u, T);
      // parallax foreground props with moving glint
      fg(ctx, 'glasses', c, 1.1, (x) => x.translate(Math.sin(T * 0.5) * 2, 0));
      ctx.save(); cam(ctx, c, 1.1); ctx.globalCompositeOperation = 'screen';
      [[0.05, 0.25, 0.1], [0.255, 0.165, 0.1]].forEach(([lx, ly, r]) => {
        ctx.save(); ctx.beginPath(); ctx.ellipse(lx * W, ly * H, r * W, r * W * 1.05, 0, 0, 6.283); ctx.clip();
        const gx = lx * W + Math.sin(T * 0.8) * r * W * 1.4, g = ctx.createLinearGradient(gx - 20, 0, gx + 20, 30);
        g.addColorStop(0, 'rgba(255,255,255,0)'); g.addColorStop(0.5, 'rgba(255,250,230,0.45)'); g.addColorStop(1, 'rgba(255,255,255,0)');
        ctx.fillStyle = g; ctx.fillRect(lx * W - r * W, ly * H - r * W * 1.2, r * W * 2, r * W * 2.4); ctx.restore();
      });
      ctx.restore();
      fg(ctx, 'lemon', c, 1.08);
    }
  };

  // 2 QUEST LIST
  SC.quest = {
    cam(sc, u) { const p = sat(u / sc.dur); return camClamp({ s: 1.1 + p * 0.06, cx: 0.5 + Math.sin(u * 0.3) * 0.01, cy: lerp(0.44, 0.6, E.sine(p)) }); },
    slot() { return { x: W * 0.8, y: H * 0.235, w: W * 0.12, rot: 0.06, kind: 'stamp' }; },
    draw(ctx, sc, u, T, plan, hide) {
      const D = sc.dur, c = this.cam(sc, u); cam(ctx, c); plate(ctx, 'p02');
      leafShadow(ctx, T, 0.15, 0.12, 1.5, 0.16, 2);
      dust(ctx, T, 9, 26, 0.6);
      const items = TRIP.quest.slice(0, sc.quest || 4), n = items.length, span = D * 0.78 / n;
      items.forEach((it, i) => {
        const y = H * (0.42 + i * 0.07), t0 = D * 0.08 + i * span;
        // faint pencil rule draws in
        const rp = seg(u, t0 - 0.4, t0 + 0.2); ctx.save(); ctx.strokeStyle = 'rgba(120,90,60,0.22)'; ctx.lineWidth = 1; ctx.beginPath(); ctx.moveTo(W * 0.12, y + 8); ctx.lineTo(W * lerp(0.12, 0.86, rp), y + 8); ctx.stroke(); ctx.restore();
        hand(ctx, it, W * 0.22, y, 27, seg(u, t0, t0 + span * 0.62), { align: 'left' });
        const tk = seg(u, t0 + span * 0.62, t0 + span * 0.62 + 0.55);
        sunGlyph(ctx, W * 0.15, y - 8, 15, tk, i % 2 ? C.coral : C.turq);
        puff(ctx, W * 0.15, y - 8, seg(u, t0 + span * 0.62 + 0.18, t0 + span * 0.62 + 0.8), i);
      });
      if (sc.photos.length && hide !== sc.photos[0]) {
        const s = this.slot(), k = seg(u, D * 0.15, D * 0.15 + 0.5), ph = pr(plan, sc.photos[0]);
        if (k > 0) drawPrint(ctx, ph, s.x, s.y, s.w, s.rot, { kind: 'stamp', scale: lerp(1.6, 1, E.out(k)) * (1 + 0.02 * Math.sin(u * 1.4)), alpha: sat(k * 3) });
        ctx.save(); ctx.globalAlpha = 0.55 * seg(u, D * 0.15 + 0.4, D * 0.15 + 0.8); ctx.strokeStyle = C.ink; ctx.lineWidth = 1.5;
        for (let i = 0; i < 4; i++) { ctx.beginPath(); for (let x = 0; x < 70; x += 3) ctx.lineTo(W * 0.68 + x, H * 0.22 + i * 7 + Math.sin(x * 0.2) * 2); ctx.stroke(); }
        ctx.restore();
      }
    }
  };

  // 3 DAY PAGE, ONE PLACE (graded)
  const GRADES = {
    sunrise: { top: '#c9bde6', mid: '#ffd0c2', bot: '#ffe2c4', a: 0.55, sun: [0.22, 0.74, -0.04], sunCol: '#fff0d8', glow: 'rgba(255,170,150,0.5)', dark: 0 },
    noon: { top: '#a7cdea', mid: '#e8f3f9', bot: '#fff7e6', a: 0.6, sun: [0.52, 0.15, -0.01], sunCol: '#ffffff', glow: 'rgba(255,255,240,0.45)', dark: 0 },
    golden: { top: '#f0bd86', mid: '#f7c27a', bot: '#f2a24c', a: 0.55, sun: [0.74, 0.55, 0.03], sunCol: '#fff1c8', glow: 'rgba(255,190,90,0.55)', dark: 0 },
    dusk: { top: '#4f4f86', mid: '#d88a8c', bot: '#c55a45', a: 0.72, sun: [0.76, 0.79, 0.035], sunCol: '#ffd6a0', glow: 'rgba(255,130,90,0.5)', dark: 0.12 }
  };
  function gradeOf(sc, plan, override) {
    if (override && override !== 'auto') return override;
    const hs = sc.photos.map((id) => plan.photos[id].hour); const h = hs.length ? hs.reduce((a, b) => a + b, 0) / hs.length : 13;
    return h < 9 ? 'sunrise' : h < 16 ? 'noon' : h < 19.5 ? 'golden' : 'dusk';
  }
  SC.day1 = {
    pos(n, k) { return [[[0.5, 0.53]], [[0.34, 0.48], [0.66, 0.62]], [[0.27, 0.43], [0.54, 0.55], [0.77, 0.67]]][Math.max(0, n - 1)][k] || [0.5, 0.5]; },
    cam(sc, u) { const p = sat(u / sc.dur); return camClamp({ s: 1.02 + p * 0.06, cx: 0.5, cy: 0.52 - p * 0.04 }); },
    slot(sc, u, k) { const c = this.cam(sc, u), n = sc.photos.length, q = this.pos(n, k), sp = toScreen(c, q[0] * W, q[1] * H); return { x: sp[0], y: sp[1], w: W * (n === 1 ? 0.44 : 0.34) * c.s, rot: [-0.1, 0.07, -0.05][k] }; },
    draw(ctx, sc, u, T, plan, hide, env) {
      const D = sc.dur, c = this.cam(sc, u), G = GRADES[gradeOf(sc, plan, env.grade)];
      cam(ctx, c); plate(ctx, 'p03');
      // grade
      ctx.save(); ctx.globalCompositeOperation = 'multiply'; ctx.globalAlpha = G.a;
      let g = ctx.createLinearGradient(0, 0, 0, H); g.addColorStop(0, G.top); g.addColorStop(0.6, G.mid); g.addColorStop(1, G.bot); ctx.fillStyle = g; ctx.fillRect(-W, -H, W * 3, H * 3); ctx.restore();
      if (G.dark) { ctx.save(); ctx.fillStyle = 'rgba(30,20,50,' + G.dark + ')'; ctx.fillRect(-W, -H, W * 3, H * 3); ctx.restore(); }
      // sun on its arc
      const p = sat(u / D), sx = (G.sun[0] + (p - 0.5) * 0.12) * W, sy = (G.sun[1] - Math.sin(p * Math.PI) * 0.015 + (p - 0.5) * G.sun[2]) * H;
      ctx.save(); ctx.globalCompositeOperation = 'screen'; const R = W * 0.36; ctx.globalAlpha = 0.9;
      const sg = ctx.createRadialGradient(sx, sy, 0, sx, sy, R); sg.addColorStop(0, G.glow); sg.addColorStop(1, 'rgba(255,200,150,0)'); ctx.fillStyle = sg; ctx.fillRect(sx - R, sy - R, R * 2, R * 2); ctx.restore();
      ctx.save(); ctx.beginPath(); ctx.rect(-W, -H, W * 3, H * 0.82 + H); ctx.clip(); ctx.fillStyle = G.sunCol; ctx.shadowColor = G.sunCol; ctx.shadowBlur = 30; ctx.beginPath(); ctx.arc(sx, sy, W * 0.055, 0, 6.283); ctx.fill(); ctx.restore();
      // clouds drift
      for (let i = 0; i < 4; i++) { ctx.save(); ctx.globalAlpha = 0.5 + 0.2 * Math.sin(T * 0.3 + i); const x = ((h2(i, 21) * 1.4 + T * (0.012 + i * 0.004)) % 1.6 - 0.3) * W, y = H * (0.08 + h2(i, 22) * 0.45); ctx.drawImage(TEX.cloud, x, y, 300 * (0.7 + h2(i, 23) * 0.5), 120 * 0.8); ctx.restore(); }
      sceneBalloon(ctx, sc, u, T);
      hand(ctx, 'Day ' + sc.day + ' · ' + (plan.photos[sc.photos[0]] || {}).place, W * 0.5, H * 0.2, 54, E.sine(seg(u, 0.2, 1.7)), { shadow: 'rgba(255,240,220,0.9)' });
      // prints rise on warm air
      const n = sc.photos.length;
      sc.photos.forEach((id, k) => {
        if (hide === id) return; const ph = pr(plan, id), q = this.pos(n, k), t0 = D * 0.18 + k * 0.45, a = E.out(seg(u, t0, t0 + 1.9));
        if (a <= 0) return;
        const x = q[0] * W + Math.sin(u * 0.8 + k) * 4, y = lerp(H * 1.08, q[1] * H, a) + Math.sin(u * 1.1 + k * 2) * 4;
        drawPrint(ctx, ph, x, y, W * (n === 1 ? 0.44 : 0.34), [-0.1, 0.07, -0.05][k] + (1 - a) * 0.4 * (k % 2 ? 1 : -1) + Math.sin(u * 0.9 + k) * 0.015, { caption: capOf(ph), capP: seg(u, t0 + 1.4, t0 + 2.2), scale: 1 + 0.015 * Math.sin(u * 1.3 + k) });
      });
    }
  };

  // 4 DAY PAGE, 2+ PLACES (envelope)
  SC.env = {
    pos(n, k) { return [[], [], [[0.3, 0.42], [0.68, 0.66]], [[0.28, 0.38], [0.7, 0.52], [0.34, 0.7]], [[0.26, 0.36], [0.72, 0.44], [0.3, 0.6], [0.72, 0.74]]][clamp(n, 2, 4)][k] || [0.5, 0.5]; },
    cam(sc, u) { const p = sat(u / sc.dur); return camClamp({ s: 1.08 + p * 0.05, cx: 0.5 + Math.sin(u * 0.4) * 0.02, cy: lerp(0.44, 0.58, (E.sine(p) + p) / 2) }); },
    tArr(sc, k) { const n = sc.photos.length, D = sc.dur; return D * 0.12 + k * (D * 0.68 / Math.max(1, n - 1)); },
    slot(sc, u, k) { const c = this.cam(sc, u), q = this.pos(sc.photos.length, k), sp = toScreen(c, q[0] * W, (q[1] - 0.09) * H); return { x: sp[0], y: sp[1], w: W * 0.25 * c.s, rot: 0.08 * (k % 2 ? -1 : 1) }; },
    draw(ctx, sc, u, T, plan, hide) {
      const D = sc.dur, c = this.cam(sc, u), n = sc.photos.length; cam(ctx, c); plate(ctx, 'p04');
      leafShadow(ctx, T, 0.95, 0.12, 1.4, 0.16, 5); leafShadow(ctx, T, 0.05, 0.85, 1.4, 0.16, 6);
      sceneBalloon(ctx, sc, u, T);
      // scrolling airmail border
      ctx.save(); const off = (T * 10) % 40, bw = 13;
      ctx.beginPath(); ctx.rect(0, 0, W, H); ctx.rect(bw, bw, W - bw * 2, H - bw * 2); ctx.clip('evenodd');
      for (let i = -2; i < 60; i++) { ctx.fillStyle = i % 2 ? C.turq : C.coral; ctx.globalAlpha = 0.85; const y = i * 40 + off - 40; ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(W + 40, y - 30); ctx.lineTo(W + 40, y - 14); ctx.lineTo(0, y + 16); ctx.fill(); }
      ctx.restore();
      hand(ctx, 'Day ' + sc.day, W * 0.14, H * 0.23, 52, E.sine(seg(u, 0.1, 1.0)), { align: 'left' });
      // route
      const pts = sc.photos.map((id, k) => { const q = this.pos(n, k); return [q[0] * W, q[1] * H]; });
      const segs = []; for (let k = 1; k < pts.length; k++) { const a = pts[k - 1], b = pts[k]; segs.push([a, [(a[0] + b[0]) / 2 + (k % 2 ? 50 : -50), (a[1] + b[1]) / 2 - 30], b]); }
      const qb = (s, t) => [(1 - t) * (1 - t) * s[0][0] + 2 * (1 - t) * t * s[1][0] + t * t * s[2][0], (1 - t) * (1 - t) * s[0][1] + 2 * (1 - t) * t * s[1][1] + t * t * s[2][1]];
      let plane = null;
      segs.forEach((s, k) => {
        const p = E.io(seg(u, this.tArr(sc, k) + 0.5, this.tArr(sc, k + 1)));
        ctx.save(); ctx.fillStyle = C.ink; ctx.globalAlpha = 0.65;
        for (let t = 0; t <= p; t += 0.035) { const q = qb(s, t); ctx.beginPath(); ctx.arc(q[0], q[1], 1.8, 0, 6.283); ctx.fill(); }
        ctx.restore();
        if (p > 0 && p < 1) { const q = qb(s, p), q2 = qb(s, Math.min(1, p + 0.02)); plane = [q[0], q[1], Math.atan2(q2[1] - q[1], q2[0] - q[0])]; }
      });
      if (!plane && pts.length) { const k0 = seg(u, 0, this.tArr(sc, 0) + 0.5), last = u > this.tArr(sc, n - 1); const pp = last ? pts[n - 1] : pts[0];
        plane = last ? [pp[0] + (u - this.tArr(sc, n - 1)) * 60, pp[1] - (u - this.tArr(sc, n - 1)) * 70 - 20, -0.85] : [lerp(-40, pp[0], E.out(k0)), lerp(pp[1] + 80, pp[1], E.out(k0)) - 20, -0.3]; }
      // stops: pocket slit + print sliding half-out + place name
      sc.photos.forEach((id, k) => {
        const ph = pr(plan, id), q = pts[k], ta = this.tArr(sc, k), sl = id === sc.carryIn ? 1 : E.back(seg(u, ta + 0.35, ta + 1.05));
        ctx.save(); ctx.fillStyle = C.coral; ctx.beginPath(); ctx.arc(q[0], q[1] + 14, 5 * sat((u - ta) * 3), 0, 6.283); ctx.fill(); ctx.restore();
        if (hide !== id && sl > 0) {
          ctx.save(); ctx.beginPath(); ctx.rect(q[0] - W * 0.25, q[1] - H * 0.4, W * 0.5, H * 0.4); ctx.clip();
          drawPrint(ctx, ph, q[0] + Math.sin(u + k) * 1.5, q[1] + lerp(H * 0.12, -H * 0.09, sl), W * 0.25, 0.08 * (k % 2 ? -1 : 1) * sat(sl), { shadow: 8 });
          ctx.restore();
        }
        ctx.save(); ctx.strokeStyle = 'rgba(90,60,40,0.55)'; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(q[0] - W * 0.15 * sat((u - ta + 0.3) * 3), q[1]); ctx.lineTo(q[0] + W * 0.15 * sat((u - ta + 0.3) * 3), q[1]); ctx.stroke(); ctx.restore();
        hand(ctx, ph.place, q[0], q[1] + 40, 26, seg(u, ta + 0.4, ta + 1.3), {});
      });
      if (plane) { ctx.save(); ctx.translate(plane[0], plane[1]); ctx.rotate(plane[2]); ctx.shadowColor = 'rgba(80,50,30,0.35)'; ctx.shadowBlur = 6; ctx.shadowOffsetY = 6;
        ctx.fillStyle = '#ffffff'; ctx.beginPath(); ctx.moveTo(18, 0); ctx.lineTo(-14, -11); ctx.lineTo(-8, 0); ctx.lineTo(-14, 11); ctx.closePath(); ctx.fill();
        ctx.shadowColor = 'transparent'; ctx.fillStyle = '#e6dccb'; ctx.beginPath(); ctx.moveTo(18, 0); ctx.lineTo(-8, 0); ctx.lineTo(-14, 11); ctx.fill(); ctx.restore(); }
    }
  };

  // 5 HERO
  const HW = { x: 0.351, y: 0.402, w: 0.302, h: 0.169 };
  SC.hero = {
    cam(sc, u) { const p = sat(u / sc.dur); return camClamp({ s: 1.02 + p * 0.2, cx: 0.5 + Math.sin(u * 0.55) * 0.02, cy: 0.5 - p * 0.02 + Math.sin(u * 0.4) * 0.01 }); },
    slot(sc, u) { const c = this.cam(sc, u), sp = toScreen(c, W * 0.5, H * 0.505); return { x: sp[0], y: sp[1], w: W * 0.34 * c.s, rot: 0 }; },
    draw(ctx, sc, u, T, plan, hide) {
      const D = sc.dur, c = this.cam(sc, u); cam(ctx, c); plate(ctx, 'p05');
      const ph = pr(plan, sc.photos[0]), dev = seg(u, D * 0.14, D * 0.14 + 2.0);
      const lift = E.sine(seg(u, D * 0.8, D * 0.95)) * (1 - seg(u, D * 0.97, D * 1.1) * 0.5) + Math.max(0, Math.sin(u * 3)) * 0.15 * seg(u, D * 0.8, D);
      if (ph && hide !== ph.id) {
        const x = HW.x * W, y = HW.y * H, w = HW.w * W, h = HW.h * H;
        if (lift > 0) { ctx.save(); ctx.fillStyle = 'rgba(90,55,30,' + 0.18 * lift + ')'; ctx.filter = 'blur(6px)'; ctx.fillRect(W * 0.34, H * 0.6, W * 0.32, H * 0.03 * lift); ctx.restore(); }
        ctx.save(); if (lift > 0) { ctx.translate(W * 0.5, H * 0.39); ctx.transform(1, 0, 0.02 * lift, 1 - 0.012 * lift, 0, 0); ctx.translate(-W * 0.5, -H * 0.39); }
        photoInto(ctx, ph, x, y, w, h); developFx(ctx, x, y, w, h, dev);
        sweep(ctx, x, y, w, h, seg(u, D * 0.45, D * 0.75), 0.35);
        ctx.restore();
      }
      // leaf shadows across the photo + dappled light
      [[0.58, 0.36, 1.6, 0.36, 7, 1.1], [0.3, 0.6, 1.25, 0.26, 8, 0.8]].forEach(([lx, ly, sc2, al, sd, sp]) => { ctx.save(); ctx.globalCompositeOperation = 'multiply'; ctx.globalAlpha = al;
        ctx.translate(lx * W + Math.sin(T * sp * 1.6 + sd) * 18 + Math.sin(T * 3.1 + sd) * 7, ly * H + Math.cos(T * sp * 1.3 + sd) * 12 + Math.sin(T * 2.7) * 4); ctx.rotate(sd + Math.sin(T * sp * 1.4) * 0.1); ctx.scale(sc2, sc2); ctx.drawImage(TEX.leaf, -300, -300); ctx.restore(); });
      dapple(ctx, T * 1.7, 11, 11, [0.2, 0.25, 0.6, 0.45], 0.42);
      dust(ctx, T, 13, 18, 0.5);
      if (ph) hand(ctx, capOf(ph), W * 0.5, H * 0.67, 34, E.sine(seg(u, D * 0.45, D * 0.45 + 1.2)), {});
    }
  };

  // 6 PAIR
  const PW = [{ x: 0.114, y: 0.39, w: 0.333, h: 0.199 }, { x: 0.553, y: 0.39, w: 0.334, h: 0.199 }];
  SC.pair = {
    cam(sc, u) { const p = sat(u / sc.dur); return camClamp({ s: 1.16 + p * 0.03, cx: lerp(0.4, 0.6, p), cy: 0.47 + Math.sin(u * 0.5) * 0.008 }); },
    slot(sc, u, k) { const c = this.cam(sc, u); if (k === 2) { const sp = toScreen(c, W * 0.8, H * 0.57); return { x: sp[0], y: sp[1], w: W * 0.36 * c.s, rot: 0.2 }; } const q = PW[k], sp = toScreen(c, (q.x + q.w / 2) * W, (0.5075) * H); return { x: sp[0], y: sp[1], w: W * 0.383 * c.s, rot: 0 }; },
    draw(ctx, sc, u, T, plan, hide) {
      const D = sc.dur, c = this.cam(sc, u), n = sc.photos.length; cam(ctx, c); plate(ctx, 'p06');
      // swaying glass shadow
      ctx.save(); ctx.globalCompositeOperation = 'multiply'; ctx.globalAlpha = 0.22; ctx.filter = 'blur(10px)'; ctx.fillStyle = '#7a5134';
      ctx.translate(W * 0.62, H * 0.17); ctx.rotate(0.6 + Math.sin(T * 0.8) * 0.06); ctx.beginPath(); ctx.ellipse(40, 0, 70, 22, 0, 0, 6.283); ctx.fill(); ctx.restore();
      leafShadow(ctx, T, 0.9, 0.8, 1.3, 0.12, 9);
      const order = n === 3 ? [0, 1, 2] : [0, 1];
      order.forEach((k) => {
        const id = sc.photos[k]; if (id == null || hide === id) return; const ph = pr(plan, id), carried = id === sc.carryIn;
        if (k < 2) {
          const q = PW[k], x = q.x * W, y = q.y * H, w = q.w * W, h = q.h * H, t0 = D * 0.1 + k * BEAT * 0.5;
          photoInto(ctx, ph, x, y, w, h); if (!carried) developFx(ctx, x, y, w, h, seg(u, t0, t0 + 2));
          sweep(ctx, x, y, w, h, seg(u, D * 0.55 + k * 0.4, D * 0.8 + k * 0.4), 0.3);
          hand(ctx, capOf(ph), x + w / 2, H * 0.625, 24, seg(u, t0 + 1.6, t0 + 2.6), { color: C.inkSoft });
        } else {
          const t0 = D * 0.42, a = carried ? 1 : E.out(seg(u, t0, t0 + 0.9));
          if (a > 0) drawPrint(ctx, ph, lerp(W * 1.35, W * 0.8, a), H * 0.57 + Math.sin(u) * 2, W * 0.36, 0.2 + (1 - a) * 0.3, { caption: capOf(ph), capP: carried ? 1 : seg(u, t0 + 0.8, t0 + 1.6), scale: 1 + 0.012 * Math.sin(u * 1.4) });
        }
      });
      // glass foreground: parallax + ice clink + condensation drop
      fg(ctx, 'coffee', c, 1.12);
      ctx.save(); cam(ctx, c, 1.12); ctx.globalCompositeOperation = 'screen';
      const clink = Math.floor(u / 1.6), ck = (u % 1.6) / 1.6;
      for (let i = 0; i < 3; i++) { const jx = (h2(clink, i) - 0.5) * 8 * (1 - E.out(sat(ck * 3))), x = W * (0.43 + i * 0.06) + jx, y = H * (0.035 + (i % 2) * 0.03);
        ctx.globalAlpha = 0.35 + 0.35 * (1 - sat(ck * 4)); ctx.fillStyle = '#fffaf0'; ctx.beginPath(); ctx.roundRect ? ctx.roundRect(x, y, 22, 18, 5) : ctx.rect(x, y, 22, 18); ctx.fill(); }
      ctx.globalCompositeOperation = 'source-over';
      const dp = (u * 0.35) % 1, dx = W * 0.636, dy = H * lerp(0.03, 0.16, E.in(dp));
      ctx.globalAlpha = 0.6; ctx.strokeStyle = 'rgba(255,255,255,0.5)'; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(dx, H * 0.03); ctx.lineTo(dx, dy); ctx.stroke();
      ctx.fillStyle = 'rgba(255,255,255,0.85)'; ctx.beginPath(); ctx.arc(dx, dy, 3.2, 0, 6.283); ctx.fill();
      ctx.restore();
    }
  };

  // 7 RACK
  const RY = (k) => 0.14 + k * 0.0955, RX = [0.545, 0.77];
  SC.rack = {
    cam(sc, u) { const D = sc.dur, a = E.io(seg(u, D * 0.5, D * 0.65)); return camClamp({ s: lerp(1.12 + sat(u / D) * 0.08, 1.04, a), cx: lerp(0.62, 0.5, a), cy: lerp(0.46, 0.5, a) + Math.sin(u * 0.4) * 0.005 }); },
    rows: [3, 1, 5, 2, 6, 4],
    fan(n, k) { const span = Math.min(0.9, 0.22 * (n - 1)), a = -span / 2 + (n === 1 ? 0 : k * span / (n - 1)); return { x: W * 0.47 + Math.sin(a) * W * 0.5, y: H * 0.98 - Math.cos(a) * H * 0.4, rot: a }; },
    slot(sc, u, k) { const D = sc.dur, n = sc.photos.length, pullStart = D * 0.46 + 0.1, pullPer = (D * 0.92 - pullStart) / n;
      if (u < pullStart + k * pullPer) { const c = this.cam(sc, u), sp = toScreen(c, (RX[0] + RX[1]) / 2 * W, (RY(this.rows[k]) + 0.044) * H); return { x: sp[0], y: sp[1], w: (RX[1] - RX[0]) * W * c.s, rot: 0, kind: 'postcard' }; }
      const f = this.fan(n, k); return { x: f.x, y: f.y, w: W * 0.4, rot: f.rot, kind: 'postcard' }; },
    draw(ctx, sc, u, T, plan, hide) {
      const D = sc.dur, c = this.cam(sc, u), n = sc.photos.length; cam(ctx, c); plate(ctx, 'p07');
      // street bokeh flicker
      ctx.save(); ctx.globalCompositeOperation = 'screen';
      for (let i = 0; i < 10; i++) { const r = 8 + h2(i, 40) * 16; ctx.globalAlpha = 0.25 + 0.35 * vnoise(T * 2 + i * 9, 41); ctx.drawImage(TEX.glow, W * (0.02 + h2(i, 42) * 0.3) - r, H * (0.33 + h2(i, 43) * 0.4) - r, r * 2, r * 2); }
      ctx.restore();
      // awning stripe shadow moving
      ctx.save(); ctx.globalCompositeOperation = 'multiply'; ctx.globalAlpha = 0.12; ctx.fillStyle = '#9a5a3c'; ctx.beginPath(); ctx.rect(0, H * 0.72, W, H * 0.28); ctx.clip();
      const so = (T * 6) % 60; for (let i = -2; i < 14; i++) { ctx.beginPath(); ctx.moveTo(i * 60 + so, H * 0.72); ctx.lineTo(i * 60 + so + 30, H * 0.72); ctx.lineTo(i * 60 + so - 60, H); ctx.lineTo(i * 60 + so - 90, H); ctx.fill(); }
      ctx.restore();
      sceneBalloon(ctx, sc, u, T);
      // spin: turns with horizontal squash; each turn reveals the next postcard facing camera
      const spinEnd = D * 0.46, per = spinEnd / n;
      const turn = Math.floor(u / per), tp = (u % per) / per, squash = u < spinEnd ? Math.abs(Math.cos(seg(tp, 0, 0.35) * Math.PI)) : 1;
      const showN = u < spinEnd ? turn + (tp > 0.175 ? 1 : 0) : n;
      const pullStart = spinEnd + 0.1, pullPer = (D * 0.92 - pullStart) / n;
      for (let r = 0; r < 8; r++) {
        const y = RY(r) * H, x0 = RX[0] * W, w = (RX[1] - RX[0]) * W, h = 0.088 * H, cx = x0 + w / 2;
        ctx.save(); ctx.translate(cx, y + h / 2); ctx.scale(Math.max(0.04, squash), 1);
        const k = this.rows.indexOf(r);
        if (k >= 0 && k < n && k < showN) {
          const id = sc.photos[k], pulled = seg(u, pullStart + k * pullPer, pullStart + k * pullPer + 0.2);
          if (pulled <= 0 && hide !== id) { ctx.fillStyle = '#fbf3e3'; ctx.fillRect(-w / 2, -h / 2, w, h); photoInto(ctx, pr(plan, id), -w / 2 + 4, -h / 2 + 4, w - 8, h - 8); }
          else { ctx.fillStyle = 'rgba(70,45,25,0.18)'; ctx.fillRect(-w / 2, -h / 2, w, h * 0.15); }
        } else if (u < spinEnd) { ctx.fillStyle = '#fbf3e6'; ctx.fillRect(-w / 2, -h / 2, w, h); }
        ctx.restore();
      }
      if (u < spinEnd) { ctx.save(); ctx.globalCompositeOperation = 'screen'; const bx = (RX[0] + (RX[1] - RX[0]) * tp) * W, g = ctx.createLinearGradient(bx - 30, 0, bx + 30, 0); g.addColorStop(0, 'rgba(255,255,255,0)'); g.addColorStop(0.5, 'rgba(255,245,220,0.5)'); g.addColorStop(1, 'rgba(255,255,255,0)'); ctx.fillStyle = g; ctx.fillRect(bx - 30, H * 0.13, 60, H * 0.78); ctx.restore(); }
      // pulled out one by one, fanned like a hand of postcards (screen space)
      ctx.setTransform(1, 0, 0, 1, 0, 0);
      sc.photos.forEach((id, k) => {
        if (hide === id) return; const r = this.rows[k], t0 = pullStart + k * pullPer, a = E.io(seg(u, t0, t0 + 0.9)); if (a <= 0) return;
        const src = toScreen(c, (RX[0] + RX[1]) / 2 * W, (RY(r) + 0.044) * H), f = this.fan(n, k);
        const x = lerp(src[0], f.x, a), y = lerp(src[1], f.y, a) - Math.sin(a * Math.PI) * 40, w = lerp((RX[1] - RX[0]) * W * c.s, W * 0.4, a);
        drawPrint(ctx, pr(plan, id), x + Math.sin(u + k) * 1.5, y, w, lerp(0, f.rot, a) + Math.sin(u * 0.9 + k) * 0.01, { kind: 'postcard', caption: capOf(pr(plan, id)), capP: seg(u, t0 + 0.8, t0 + 1.5) });
      });
    }
  };

  // 8 MONTAGE
  SC.montage = {
    shots(sc) { const n = sc.photos.length, D = sc.dur, gap = Math.min(BEAT * 1.4, (D * 0.82) / n); const ts = []; for (let k = 0; k < n; k++) ts.push(D * 0.06 + k * gap); return ts; },
    pos(k) { return { x: W * (0.5 + (h2(k, 61) - 0.5) * 0.22), y: H * (0.33 + (h2(k, 62) - 0.5) * 0.12), rot: (h2(k, 63) - 0.5) * 0.5 }; },
    cam(sc, u) { const ts = this.shots(sc); let sh = 0; ts.forEach((t) => { const d = u - t; if (d >= 0 && d < 0.5) sh += Math.sin(d * 50) * Math.exp(-d * 9); }); return camClamp({ s: 1.05 + sat(u / sc.dur) * 0.09, cx: 0.5 + Math.sin(u * 0.6) * 0.015, cy: 0.5, dx: sh * 5, dy: sh * 3 }); },
    slot(sc, u, k) { const p = this.pos(k); return { x: p.x, y: p.y, w: W * 0.5, rot: p.rot }; },
    draw(ctx, sc, u, T, plan, hide) {
      const D = sc.dur, c = this.cam(sc, u), ts = this.shots(sc); cam(ctx, c); plate(ctx, 'p08');
      // bokeh breathes
      ctx.save(); ctx.globalCompositeOperation = 'screen';
      for (let i = 0; i < 16; i++) { const r = (16 + h2(i, 70) * 34) * (1 + 0.25 * Math.sin(T * 1.6 + i)); ctx.globalAlpha = 0.3 + 0.25 * Math.sin(T * 1.4 + i * 2); ctx.drawImage(TEX.glow, ((h2(i, 71) + T * 0.02 * (i % 2 ? 1 : -1)) % 1 + 1) % 1 * W - r, H * h2(i, 72) * 0.6 + Math.sin(T * 0.7 + i) * 12 - r, r * 2, r * 2); }
      ctx.restore();
      fg(ctx, 'camera', c, 1.06);
      // film wheel ticks
      const fired = ts.filter((t) => u >= t).length;
      ctx.save(); cam(ctx, c, 1.06); ctx.translate(W * 0.393, H * 0.903); ctx.rotate(fired * 0.7 + E.back(sat((u - (ts[fired - 1] || -9)) * 4)) * 0.0); ctx.strokeStyle = 'rgba(255,255,255,0.35)'; ctx.lineWidth = 2;
      for (let i = 0; i < 8; i++) { ctx.rotate(Math.PI / 4); ctx.beginPath(); ctx.moveTo(10, 0); ctx.lineTo(19, 0); ctx.stroke(); }
      ctx.restore();
      // stack (screen space so the shake doesn't wobble the prints)
      ctx.setTransform(1, 0, 0, 1, 0, 0);
      sc.photos.forEach((id, k) => {
        if (hide === id) return; const ph = pr(plan, id), carried = id === sc.carryIn && k === 0, p = this.pos(k), a = carried ? 1 : seg(u, ts[k], ts[k] + 0.32);
        if (a <= 0) return;
        const b = E.back(a);
        const br = 1 + 0.03 * Math.sin(u * 1.1 + k * 0.7);
        drawPrint(ctx, ph, p.x + Math.sin(u * 0.9 + k) * 4, lerp(-H * 0.25, p.y, b) + Math.cos(u * 0.8 + k) * 3, W * 0.5, p.rot + (1 - a) * 0.5 + Math.sin(u * 0.9 + k) * 0.025, { scale: lerp(1.15, 1, a) * br, caption: capOf(ph), capP: seg(u, ts[k] + 0.3, ts[k] + 0.9), sweep: ((u - ts[k]) * 0.45) % 1.6 });
      });
      // flash bloom
      ts.forEach((t, k) => { const d = u - t; if (d < -0.02 || d > 0.4) return; const f = Math.exp(-Math.max(0, d) * 11);
        ctx.save(); const fp = toScreen(c, W * 0.375, H * 0.845); ctx.globalCompositeOperation = 'lighter'; ctx.globalAlpha = f;
        const R = W * 1.1, g = ctx.createRadialGradient(fp[0], fp[1], 0, fp[0], fp[1], R); g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(0.3, 'rgba(255,250,235,0.6)'); g.addColorStop(1, 'rgba(255,240,220,0)');
        ctx.fillStyle = g; ctx.fillRect(0, 0, W, H); ctx.fillStyle = 'rgba(255,255,255,0.35)'; ctx.fillRect(0, 0, W, H); ctx.restore(); });
    }
  };

  // 9 NOTE PAGE (condensation)
  SC.note = {
    cam(sc, u) { const p = sat(u / sc.dur); return camClamp({ s: 1.03 + E.sine(p) * 0.1, cx: 0.5 + Math.sin(u * 0.45) * 0.012, cy: 0.5 + Math.sin(u * 0.33) * 0.01 }); },
    slot(sc, u) { const c = this.cam(sc, u), sp = toScreen(c, W * 0.5, H * 0.64); return { x: sp[0], y: sp[1], w: W * 0.5 * c.s, rot: -0.03 }; },
    layout(sc) {
      const lines = []; const ctx = TEX.tmp.getContext('2d'); ctx.font = '700 50px ' + HAND;
      sc.note.split('\n').forEach((para) => { let cur = ''; para.split(' ').forEach((w) => { const t = cur ? cur + ' ' + w : w; if (ctx.measureText(t).width > W * 0.58 && cur) { lines.push(cur); cur = w; } else cur = t; }); if (cur) lines.push(cur); });
      const total = lines.reduce((a, l) => a + l.length, 0); let acc = 0; const D = sc.dur, a0 = D * 0.06, a1 = D * 0.78;
      return lines.map((l, i) => { const s = a0 + (acc / total) * (a1 - a0); acc += l.length; return { text: l, t0: s, t1: a0 + (acc / total) * (a1 - a0), i }; });
    },
    // drips keep forming under every written line for as long as the page is on screen
    drips(l, x, w, y, u) {
      const out = [];
      for (let d = 0; d < 6; d++) {
        const ds = l.t0 + (l.t1 - l.t0) * (0.25 + (d % 3) * 0.3) + 0.25 + Math.floor(d / 3) * 2.3 + h2(l.i, d + 20) * 0.6, dp = sat((u - ds) / 3.2); if (dp <= 0) continue;
        const dx = x + w * (0.12 + (d % 3) * 0.33 + h2(l.i, d) * 0.14), len = E.out(dp) * H * (0.07 + h2(l.i, d + 5) * 0.09);
        out.push({ x: dx, y: y + 8, len, wob: Math.sin(dp * 5 + d) * 2.5, a: 1 - seg(dp, 0.85, 1) * 0.4 });
      }
      return out;
    },
    draw(ctx, sc, u, T, plan, hide) {
      const D = sc.dur, c = this.cam(sc, u); cam(ctx, c); plate(ctx, 'p09');
      // palm/straw shadow sway behind
      ctx.save(); ctx.globalCompositeOperation = 'multiply'; ctx.globalAlpha = 0.16; ctx.fillStyle = '#7a5134'; ctx.translate(W * 0.5, H * 1.1); ctx.rotate(-0.5 + Math.sin(T * 0.7) * 0.06); ctx.fillRect(-14, -H * 1.2, 28, H * 1.2); ctx.restore();
      // the drink seen through a cleared streak: deeper and more saturated than the fogged glass
      ctx.save(); ctx.globalCompositeOperation = 'multiply'; ctx.globalAlpha = 0.5; ctx.fillStyle = '#ea8c58'; ctx.fillRect(W * 0.15, H * 0.06, W * 0.72, H * 0.9); ctx.restore();
      ctx.save(); ctx.globalCompositeOperation = 'saturation'; ctx.globalAlpha = 0.35; ctx.fillStyle = '#ff6a1a'; ctx.fillRect(W * 0.15, H * 0.06, W * 0.72, H * 0.9); ctx.restore();
      // fog with finger-written letters + drips
      const lines = this.layout(sc), LH = 56, zoneTop = H * 0.24, zoneBot = H * 0.74;
      const writtenH = lines.filter((l) => u > l.t0).length * LH; const scroll = Math.max(0, zoneTop + writtenH - zoneBot);
      const fc = TEX.fogLayer, f = fc.getContext('2d'); f.setTransform(1, 0, 0, 1, 0, 0); f.clearRect(0, 0, W, H);
      f.globalCompositeOperation = 'source-over'; f.globalAlpha = 0.94; if (TEX.fog) f.drawImage(TEX.fog, 0, 0);
      f.globalAlpha = 1; f.globalCompositeOperation = 'destination-out';
      f.font = '700 50px ' + HAND; f.lineJoin = 'round'; f.lineCap = 'round';
      const allDrips = [];
      lines.forEach((l) => {
        const p = seg(u, l.t0, l.t1); if (p <= 0) return; const y = zoneTop + l.i * LH + 40 - scroll * E.sine(sat((u - l.t0) / 1.2));
        const refog = sat((u - l.t1) / (D * 2)) * 0.3;
        f.globalAlpha = 1 - refog; const w = f.measureText(l.text).width, x = W * 0.5 - w / 2;
        f.save(); f.beginPath(); f.rect(x - 10, y - 60, (w + 20) * p, 100); f.clip(); f.lineWidth = 4; f.strokeText(l.text, x, y); f.fillText(l.text, x, y); f.restore();
        this.drips(l, x, w * p, y, u).forEach((d) => { allDrips.push(d); f.globalAlpha = d.a; f.lineWidth = 5; f.beginPath(); f.moveTo(d.x, d.y); f.quadraticCurveTo(d.x + d.wob, d.y + d.len * 0.5, d.x + d.wob * 0.5, d.y + d.len); f.stroke(); f.beginPath(); f.arc(d.x + d.wob * 0.5, d.y + d.len + 2, 6, 0, 6.283); f.fill(); });
      });
      f.globalCompositeOperation = 'source-over';
      // fog re-forms, creeping in from the edges
      const ef = 0.15 + seg(u, D * 0.2, D * 1.2) * 0.4; if (TEX.fog) { f.save(); f.globalAlpha = ef; f.globalCompositeOperation = 'source-atop'; const r0 = W * (0.42 - 0.1 * seg(u, 0, D)) + Math.sin(T * 0.8) * 6, g = f.createRadialGradient(W / 2, H / 2, r0, W / 2, H / 2, W * 0.8); g.addColorStop(0, 'rgba(250,240,230,0)'); g.addColorStop(1, 'rgba(250,240,230,1)'); f.fillStyle = g; f.fillRect(0, 0, W, H); f.restore(); }
      ctx.drawImage(fc, 0, 0);
      // optional photo, seen through the liquid: lens bulge, slow ripple, tinted by the drink, low opacity
      const id = sc.photos[0];
      if (id != null && hide !== id) {
        const ph = pr(plan, id), pc = photoCanvas(ph), w = W * 0.5, h = w * pc.height / pc.width, cx0 = W * 0.5 + Math.sin(T * 0.37) * 10, cy0 = H * 0.64 + Math.sin(T * 0.29) * 12;
        const tx = TEX.tmp.getContext('2d'); tx.setTransform(1, 0, 0, 1, 0, 0); tx.globalCompositeOperation = 'source-over'; tx.globalAlpha = 1; tx.clearRect(0, 0, W, H);
        const GX = 12, GY = 14, k = 0.22 + Math.sin(T * 0.5) * 0.06;
        const map = (nx, ny) => { const ax = nx * 2 - 1, ay = ny * 2 - 1, r2 = Math.min(1, ax * ax * 0.8 + ay * ay * 0.8), m = 1 + k * (1 - r2);
          return [cx0 + ax * w / 2 * m + Math.sin(ny * 3.2 + T * 0.9) * 6, cy0 + ay * h / 2 * m + Math.sin(nx * 2.6 + T * 0.7) * 5]; };
        for (let gy = 0; gy < GY; gy++) for (let gx = 0; gx < GX; gx++) {
          const a = map(gx / GX, gy / GY), b = map((gx + 1) / GX, (gy + 1) / GY);
          tx.drawImage(pc, gx / GX * pc.width, gy / GY * pc.height, pc.width / GX, pc.height / GY, a[0], a[1], b[0] - a[0] + 1, b[1] - a[1] + 1);
        }
        tx.globalCompositeOperation = 'source-atop'; tx.fillStyle = 'rgba(236,134,78,0.5)'; tx.fillRect(0, 0, W, H);
        tx.globalCompositeOperation = 'destination-in'; const g = tx.createRadialGradient(cx0, cy0, Math.min(w, h) * 0.25, cx0, cy0, Math.max(w, h) * 0.62); g.addColorStop(0, 'rgba(0,0,0,1)'); g.addColorStop(1, 'rgba(0,0,0,0)'); tx.fillStyle = g; tx.fillRect(0, 0, W, H);
        tx.globalCompositeOperation = 'source-over';
        ctx.save(); ctx.globalAlpha = 0.55 * seg(u, 0, 0.5); ctx.filter = 'blur(1.2px)'; ctx.drawImage(TEX.tmp, 0, 0); ctx.filter = 'none'; ctx.restore();
      }
      // drip highlights and bubbles, visible over the fog
      ctx.save(); ctx.fillStyle = '#ffffff'; ctx.strokeStyle = 'rgba(255,255,255,0.7)'; ctx.lineWidth = 1.2;
      allDrips.forEach((d) => { ctx.globalAlpha = 0.75 * d.a; ctx.beginPath(); ctx.arc(d.x + d.wob * 0.5 - 1.8, d.y + d.len, 1.8, 0, 6.283); ctx.fill(); ctx.globalAlpha = 0.35 * d.a; ctx.beginPath(); ctx.moveTo(d.x - 1.5, d.y + 4); ctx.lineTo(d.x + d.wob * 0.5 - 1.5, d.y + d.len - 4); ctx.stroke(); });
      ctx.restore();
      ctx.save(); ctx.lineWidth = 1.6;
      for (let i = 0; i < 36; i++) { const sp = 0.05 + h2(i, 80) * 0.09, q = (h2(i, 81) + T * sp) % 0.8, y = H * (0.95 - q), x = W * (0.2 + h2(i, 82) * 0.6) + Math.sin(T * 2.4 + i) * 4, r = 2 + h2(i, 83) * 4.5, a = 0.8 * (1 - seg(q, 0.65, 0.8));
        ctx.globalAlpha = a; ctx.strokeStyle = 'rgba(255,255,255,0.9)'; ctx.beginPath(); ctx.arc(x, y, r, 0, 6.283); ctx.stroke();
        ctx.fillStyle = 'rgba(255,255,255,0.85)'; ctx.beginPath(); ctx.arc(x - r * 0.35, y - r * 0.35, r * 0.3, 0, 6.283); ctx.fill(); }
      ctx.restore();
      dust(ctx, T, 85, 10, 0.4);
    }
  };

  // 10 WATER
  SC.water = {
    pos(n, k) { return [[0.3, 0.38], [0.68, 0.54], [0.38, 0.72], [0.72, 0.83]][k]; },
    cam(sc, u) { const q = sat(u / sc.dur), p = (E.sine(q) + q) / 2; return camClamp({ s: 1.14, cx: 0.5 + Math.sin(u * 0.3) * 0.02, cy: lerp(0.64, 0.4, p) }); },
    slot(sc, u, k) { const c = this.cam(sc, u), q = this.pos(sc.photos.length, k), sp = toScreen(c, q[0] * W, q[1] * H); return { x: sp[0], y: sp[1], w: W * 0.33 * c.s, rot: [0.12, -0.15, 0.08, -0.1][k] }; },
    caustics(ctx, T, alpha, y0) {
      if (!TEX.caustic) return; ctx.save(); ctx.globalCompositeOperation = 'screen';
      for (let l = 0; l < 2; l++) { ctx.globalAlpha = alpha * (l ? 0.7 : 1); const S = l ? 230 : 180, ox = (T * (l ? -14 : 11)) % S, oy = (T * (l ? 9 : -7)) % S;
        for (let y = y0 - S; y < H + S; y += S) for (let x = -S; x < W + S; x += S) ctx.drawImage(TEX.caustic, x + ox, y + oy, S, S); }
      ctx.restore();
    },
    draw(ctx, sc, u, T, plan, hide, env) {
      const D = sc.dur, c = this.cam(sc, u), n = sc.photos.length; cam(ctx, c); plate(ctx, 'p10');
      ctx.save(); ctx.beginPath(); ctx.rect(0, H * 0.36, W, H * 0.64); ctx.clip(); this.caustics(ctx, T, env.tier === 'low' ? 0.28 : 0.42, H * 0.36); ctx.restore();
      // surface glitter
      ctx.save(); ctx.globalCompositeOperation = 'screen'; ctx.fillStyle = '#ffffff';
      for (let i = 0; i < (env.tier === 'low' ? 12 : 30); i++) { ctx.globalAlpha = Math.max(0, Math.sin(T * 4 + i * 3.1)) * 0.7; ctx.fillRect(W * h2(i, 90), H * h2(i, 91) * 0.42, 3, 1.5); }
      ctx.restore();
      sceneBalloon(ctx, sc, u, T);
      sc.photos.forEach((id, k) => {
        if (hide === id) return; const ph = pr(plan, id), q = this.pos(n, k), t0 = id === sc.carryIn ? -9 : D * 0.08 + k * 0.6, a = E.out(seg(u, t0, t0 + 0.8));
        if (a <= 0) return;
        const x = q[0] * W + Math.sin(u * 0.7 + k * 2) * 6, y = q[1] * H + Math.sin(u * 1.3 + k) * 4, rot = [0.12, -0.15, 0.08, -0.1][k] + u * 0.03 * (k % 2 ? -1 : 1) + Math.sin(u * 0.9 + k) * 0.04;
        // ripple rings
        ctx.save(); ctx.strokeStyle = 'rgba(255,255,255,0.6)'; ctx.lineWidth = 1.5;
        for (let r = 0; r < 3; r++) { const rp = ((u - t0) * 0.45 + r / 3) % 1; ctx.globalAlpha = (1 - rp) * 0.55 * a; ctx.beginPath(); ctx.ellipse(x, y + 10, W * 0.17 + rp * 70, W * 0.13 + rp * 46, rot, 0, 6.283); ctx.stroke(); }
        ctx.restore();
        drawPrint(ctx, ph, x, y, W * 0.33, rot, { scale: lerp(1.2, 1, a), alpha: sat(a * 2), shadow: 18, caption: capOf(ph), capP: seg(u, t0 + 0.6, t0 + 1.4) });
      });
      ctx.save(); ctx.beginPath(); ctx.rect(0, H * 0.2, W, H); ctx.clip(); this.caustics(ctx, T + 3, 0.14, 0); ctx.restore();
    }
  };

  // 11 SUMMER NIGHT
  const BULBS = [[.006, .167], [.043, .2], [.065, .236], [.099, .133], [.111, .216], [.127, .27], [.172, .3], [.198, .252], [.244, .321], [.295, .277], [.305, .334], [.346, .259], [.39, .335], [.406, .29], [.47, .318], [.496, .326], [.517, .293], [.583, .339], [.586, .293], [.629, .269], [.669, .341], [.703, .249], [.757, .328], [.786, .221], [.804, .307], [.857, .276], [.874, .158], [.897, .242], [.921, .207], [.949, .166], [.978, .114]];
  const STR = [[0, 0.15], [0.1, 0.2], [0.33, 0.3], [0.47, 0.345], [0.58, 0.36], [0.78, 0.31], [1, 0.22]];
  const strY = (x) => { for (let i = 1; i < STR.length; i++) if (x <= STR[i][0]) { const a = STR[i - 1], b = STR[i]; return lerp(a[1], b[1], (x - a[0]) / (b[0] - a[0])); } return 0.08; };
  SC.night = {
    pegX(n, k) { return (n === 2 ? [0.3, 0.7] : [0.2, 0.5, 0.78])[k]; },
    cam(sc, u) { const q = sat(u / sc.dur), p = (E.io(q) + q) / 2; return camClamp({ s: lerp(1.3, 1.06, p), cx: 0.5 + Math.sin(u * 0.4) * 0.01, cy: lerp(0.78, 0.4, p) }); },
    slot(sc, u, k) { const c = this.cam(sc, u), px = this.pegX(sc.photos.length, k), sp = toScreen(c, px * W, strY(px) * H + W * 0.17); return { x: sp[0], y: sp[1], w: W * 0.26 * c.s, rot: 0 }; },
    draw(ctx, sc, u, T, plan, hide, env) {
      const D = sc.dur, c = this.cam(sc, u), n = sc.photos.length; cam(ctx, c); plate(ctx, 'p11');
      // bulbs flicker
      ctx.save(); ctx.globalCompositeOperation = 'lighter';
      BULBS.forEach((b, i) => { const fl = 0.55 + 0.45 * vnoise(T * 3 + i * 13, 100 + i) - (vnoise(T * 9 + i * 7, 200 + i) > 0.92 ? 0.3 : 0); const r = 26; ctx.globalAlpha = 0.28 * fl; ctx.drawImage(TEX.glow, b[0] * W - r, b[1] * H - r, r * 2, r * 2); });
      ctx.restore();
      sceneBalloon(ctx, sc, u, T);
      // prints clipped to the string, swinging
      sc.photos.forEach((id, k) => {
        if (hide === id) return; const ph = pr(plan, id), px = this.pegX(n, k) * W, py = strY(px / W) * H, carried = id === sc.carryIn;
        const t0 = D * 0.15 + k * 0.7, a = carried ? 1 : E.back(seg(u, t0, t0 + 1.0)); if (a <= 0) return;
        const swing = (Math.sin(u * 1.6 + k * 1.9) * 0.08 + wob(u, 0.5, k) * 0.04) * (carried ? 1 : 1);
        ctx.save(); ctx.translate(px, lerp(py + H * 0.7, py, a)); ctx.rotate(swing);
        const d = printDims(ph, W * 0.26, 'print');
        drawPrint(ctx, ph, 0, d.h / 2 + 4, W * 0.26, 0, { peg: true, caption: capOf(ph), capP: seg(u, t0 + 0.8, t0 + 1.6), light: 0.05 + 0.04 * Math.sin(T * 3 + k) });
        ctx.restore();
      });
      // fireflies
      ctx.save(); ctx.globalCompositeOperation = 'lighter';
      const nf = env.tier === 'low' ? 7 : 16;
      for (let i = 0; i < nf; i++) { const x = W * (0.1 + h2(i, 110) * 0.8) + Math.sin(T * 0.5 + i * 2) * 40 + Math.sin(T * 1.3 + i) * 12, y = H * (0.42 + h2(i, 111) * 0.36) + Math.cos(T * 0.4 + i * 3) * 30;
        const bl = Math.max(0, Math.sin(T * 1.7 + i * 2.3)); ctx.globalAlpha = 0.25 + bl * 0.75; const r = 7 + bl * 5; ctx.drawImage(TEX.glow, x - r, y - r, r * 2, r * 2); }
      ctx.restore();
      // candle: breathing flame + light pool (foreground parallax)
      fg(ctx, 'candle', c, 1.1);
      ctx.save(); cam(ctx, c, 1.1); ctx.globalCompositeOperation = 'lighter'; const br = 1 + 0.12 * Math.sin(T * 5) + 0.08 * wob(T, 3, 7);
      ctx.globalAlpha = 0.55; const r = 50 * br; ctx.drawImage(TEX.glow, W * 0.497 - r, H * 0.9 - r, r * 2, r * 2);
      ctx.globalAlpha = 0.22 * br; ctx.save(); ctx.translate(W * 0.5, H * 0.968); ctx.scale(2.6, 0.45); ctx.drawImage(TEX.glow, -70, -70, 140, 140); ctx.restore(); ctx.restore();
    }
  };

  // 12 FINALE
  SC.finale = {
    ray(n, k, u, D) { const R = W * 0.33, done = D * 0.08 + n * 0.32 + 1.0, rotA = Math.max(0, u - done) * 0.09; const a = -Math.PI / 2 + k * 2 * Math.PI / n + rotA; return { x: W * 0.5 + Math.cos(a) * R, y: H * 0.64 + Math.sin(a) * R, rot: a + Math.PI / 2 }; },
    cam(sc, u) { const p = sat(u / sc.dur); return camClamp({ s: 1.02 + p * 0.07, cx: 0.5, cy: 0.56 + p * 0.03 }); },
    slot(sc, u, k) { const c = this.cam(sc, u), r = this.ray(sc.photos.length, k, u, sc.dur), sp = toScreen(c, r.x, r.y); return { x: sp[0], y: sp[1], w: W * 0.17 * c.s, rot: r.rot }; },
    draw(ctx, sc, u, T, plan, hide, env, buf) {
      const D = sc.dur, c = this.cam(sc, u), n = sc.photos.length, p = sat(u / D); cam(ctx, c); plate(ctx, 'p12');
      // sun swell + bloom
      const sw = 1 + E.sine(seg(u, D * 0.4, D)) * 0.35;
      ctx.save(); ctx.globalCompositeOperation = 'screen'; const R = W * 0.13 * 3.2 * sw; ctx.globalAlpha = 0.55 + 0.3 * seg(u, D * 0.4, D);
      const g = ctx.createRadialGradient(W * 0.5, H * 0.64, W * 0.1, W * 0.5, H * 0.64, R); g.addColorStop(0, 'rgba(255,250,225,0.95)'); g.addColorStop(0.4, 'rgba(255,214,150,0.5)'); g.addColorStop(1, 'rgba(255,180,110,0)');
      ctx.fillStyle = g; ctx.fillRect(W * 0.5 - R, H * 0.64 - R, R * 2, R * 2); ctx.restore();
      ctx.save(); ctx.fillStyle = '#fffbe9'; ctx.shadowColor = '#fff3c4'; ctx.shadowBlur = 40; ctx.beginPath(); ctx.arc(W * 0.5, H * 0.64, W * 0.13 * (1 + (sw - 1) * 0.4), 0, 6.283); ctx.fill(); ctx.restore();
      sceneBalloon(ctx, sc, u, T, sc.balloonCarryOut && u > D - TR / 2);
      // heat shimmer at the horizon (slice displacement)
      if (buf) { const tmp = TEX.tmp, tx = tmp.getContext('2d'); tx.setTransform(1, 0, 0, 1, 0, 0); tx.clearRect(0, 0, W, H); tx.drawImage(buf, 0, 0);
        ctx.save(); ctx.setTransform(1, 0, 0, 1, 0, 0); const hy = toScreen(c, 0, H * 0.79)[1];
        for (let y = hy - 26; y < hy + 30; y += 3) { const o = Math.sin(y * 0.35 + T * 6) * 2.2 * (1 - Math.abs(y - hy) / 30); ctx.drawImage(tmp, 0, y, W, 3, o, y, W, 3); }
        ctx.restore(); cam(ctx, c); }
      // rays fly in from every edge
      ctx.setTransform(1, 0, 0, 1, 0, 0);
      const edges = [[0.5, -0.2], [1.25, 0.3], [1.2, 1.1], [0.5, 1.25], [-0.25, 1.0], [-0.25, 0.3], [1.2, -0.1], [-0.2, -0.1]];
      sc.photos.forEach((id, k) => {
        if (hide === id) return; const ph = pr(plan, id), carried = id === sc.carryIn && k === 0, t0 = D * 0.08 + k * 0.32, a = carried ? 1 : E.out(seg(u, t0, t0 + 1.0)); if (a <= 0) return;
        const r = this.ray(n, k, u, D), dst = toScreen(c, r.x, r.y), e = edges[k % edges.length];
        drawPrint(ctx, ph, lerp(e[0] * W, dst[0], a), lerp(e[1] * H, dst[1], a), W * 0.17 * c.s, lerp(r.rot + 1.5, r.rot, a), { shadow: 10, light: 0.08 + 0.25 * seg(u, D * 0.5, D) });
      });
      // screen warms
      ctx.save(); ctx.globalCompositeOperation = 'soft-light'; ctx.globalAlpha = 0.5 * seg(u, D * 0.45, D); ctx.fillStyle = '#ff9a4a'; ctx.fillRect(0, 0, W, H); ctx.restore();
    }
  };

  // 13 ENDING
  SC.ending = {
    cam(sc, u) { const p = sat(u / sc.dur); return camClamp({ s: 1.04 + p * 0.08, cx: 0.5 + Math.sin(u * 0.4) * 0.01, cy: 0.54 - p * 0.05 }); },
    draw(ctx, sc, u, T, plan, hide) {
      const D = sc.dur, c = this.cam(sc, u), p = sat(u / D); cam(ctx, c); plate(ctx, 'p13');
      // stars appear at the top
      ctx.save(); ctx.globalCompositeOperation = 'screen'; ctx.fillStyle = '#fffbe8';
      for (let i = 0; i < 40; i++) { const st = seg(u, D * 0.25 + h2(i, 120) * D * 0.5, D * 0.3 + h2(i, 120) * D * 0.5 + 0.6); if (st <= 0) continue; ctx.globalAlpha = st * (0.5 + 0.5 * Math.sin(T * (2 + h2(i, 121) * 3) + i)); ctx.beginPath(); ctx.arc(W * h2(i, 122), H * h2(i, 123) * 0.32, 0.8 + h2(i, 124) * 1.4, 0, 6.283); ctx.fill(); }
      ctx.restore();
      for (let i = 0; i < 7; i++) { ctx.save(); ctx.globalAlpha = 0.5 + 0.2 * Math.sin(T * 0.8 + i); const x = ((h2(i, 131) * 1.4 + T * (0.06 + i * 0.012) * (i % 2 ? 1 : 0.7)) % 1.6 - 0.3) * W, y = H * (0.25 + h2(i, 132) * 0.6); ctx.drawImage(TEX.cloud, x, y, 300 * (0.8 + h2(i, 133) * 0.6), 110); ctx.restore(); }
      { ctx.save(); ctx.globalCompositeOperation = 'screen'; const gl = 0.35 + 0.25 * Math.sin(u * 1.4), R = W * (0.55 + 0.08 * Math.sin(u * 0.9)); ctx.globalAlpha = gl; ctx.drawImage(TEX.glow, W * (0.5 + Math.sin(u * 0.5) * 0.05) - R, H * 0.9 - R * 0.6, R * 2, R * 1.2); ctx.restore(); }
      sceneBalloon(ctx, sc, u, T, sc.balloonCarry && u < TR / 2);
      ctx.setTransform(1, 0, 0, 1, 0, 0);
      // warm then dim
      ctx.save(); ctx.globalCompositeOperation = 'soft-light'; ctx.globalAlpha = 0.5 * Math.sin(seg(u, 0, D * 0.7) * Math.PI); ctx.fillStyle = '#ff9d55'; ctx.fillRect(0, 0, W, H); ctx.restore();
      ctx.save(); ctx.fillStyle = 'rgba(40,24,40,1)'; ctx.globalAlpha = 0.18 * E.sine(seg(u, D * 0.1, D * 0.4)) + 0.4 * E.sine(seg(u, D * 0.55, D)); ctx.fillRect(0, 0, W, H); ctx.restore();
      const tc = p > 0.6 ? '#fff4e2' : C.ink;
      hand(ctx, TRIP.title, W * 0.5, H * 0.45, 70, E.sine(seg(u, D * 0.12, D * 0.12 + 1.3)), { color: '#fff6e8', shadow: 'rgba(90,40,50,0.85)' });
      hand(ctx, TRIP.dates.toLowerCase().replace('jul', 'July'), W * 0.5, H * 0.51, 30, E.sine(seg(u, D * 0.3, D * 0.3 + 0.9)), { color: '#fff6e8', weight: 500, shadow: 'rgba(90,40,50,0.85)' });
      hand(ctx, TRIP.brand, W * 0.5, H * 0.86, 26, E.sine(seg(u, D * 0.5, D * 0.5 + 0.9)), { color: tc === C.ink ? '#fff1dc' : tc, weight: 500 });
    }
  };

  // ---------- transitions ----------
  function composite(ctx, A, Bc, p, kind, T) {
    ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over';
    if (kind === 'leak') {
      ctx.drawImage(A, 0, 0); ctx.globalAlpha = E.sine(seg(p, 0.3, 0.7)); ctx.drawImage(Bc, 0, 0); ctx.globalAlpha = 1;
      const I = Math.sin(Math.PI * p); ctx.save(); ctx.globalCompositeOperation = 'screen';
      [[lerp(-0.3, 1.2, p), 0.3, '255,120,40'], [lerp(-0.1, 1.4, p), 0.7, '255,190,80'], [lerp(1.2, -0.2, p), 0.5, '255,90,60']].forEach(([x, y, col], i) => {
        const R = W * (0.7 + i * 0.2), g = ctx.createRadialGradient(x * W, y * H, 0, x * W, y * H, R); g.addColorStop(0, 'rgba(' + col + ',' + (0.95 * I) + ')'); g.addColorStop(1, 'rgba(' + col + ',0)'); ctx.fillStyle = g; ctx.fillRect(0, 0, W, H); });
      ctx.restore();
    } else if (kind === 'flare') {
      ctx.drawImage(A, 0, 0); const d = lerp(-0.25, 1.25, E.io(p));
      ctx.save(); ctx.beginPath(); ctx.moveTo(0, 0); ctx.lineTo((d * 2) * W, 0); ctx.lineTo(0, (d * 2) * H * 0.75); ctx.closePath(); ctx.clip(); ctx.drawImage(Bc, 0, 0); ctx.restore();
      const I = Math.sin(Math.PI * p); ctx.save(); ctx.globalCompositeOperation = 'screen';
      const cx = d * W, cy = d * H * 0.75; ctx.translate(cx, cy); ctx.rotate(Math.atan2(-H * 0.75, W) + 0);
      const g = ctx.createLinearGradient(0, -60, 0, 60); g.addColorStop(0, 'rgba(255,230,180,0)'); g.addColorStop(0.5, 'rgba(255,245,220,' + I + ')'); g.addColorStop(1, 'rgba(255,230,180,0)'); ctx.fillStyle = g; ctx.fillRect(-W * 1.5, -60, W * 3, 120);
      ctx.setTransform(1, 0, 0, 1, 0, 0); const R = W * 0.5; const gg = ctx.createRadialGradient(cx, cy, 0, cx, cy, R); gg.addColorStop(0, 'rgba(255,255,240,' + I + ')'); gg.addColorStop(1, 'rgba(255,200,120,0)'); ctx.fillStyle = gg; ctx.fillRect(cx - R, cy - R, R * 2, R * 2);
      for (let i = 1; i < 4; i++) { const gx = lerp(cx, W - cx, i / 4), gy = lerp(cy, H - cy, i / 4), r = 14 + i * 10; ctx.globalAlpha = 0.35 * I; ctx.fillStyle = ['#ffd48a', '#9fe0d8', '#ffb08a'][i - 1]; ctx.beginPath(); ctx.arc(gx, gy, r, 0, 6.283); ctx.fill(); }
      ctx.restore();
    } else if (kind === 'flash') {
      if (p < 0.5) { ctx.drawImage(A, 0, 0); ctx.fillStyle = 'rgba(255,255,255,' + E.in(seg(p, 0.1, 0.5)) + ')'; ctx.fillRect(0, 0, W, H); }
      else { ctx.drawImage(Bc, 0, 0); ctx.fillStyle = 'rgba(255,253,245,' + Math.pow(1 - seg(p, 0.5, 0.95), 2) + ')'; ctx.fillRect(0, 0, W, H); }
    } else { // splash ripple
      const amp = 16 * Math.sin(Math.PI * p), src = p < 0.5 ? A : Bc, other = p < 0.5 ? Bc : A, mix = p < 0.5 ? E.sine(seg(p, 0.3, 0.5)) * 0.5 : 0.5 * (1 - E.sine(seg(p, 0.5, 0.7)));
      ctx.drawImage(src, 0, 0);
      for (let y = 0; y < H; y += 6) { const dy = y - H / 2, o = amp * Math.sin(y * 0.045 - p * 18) * (0.6 + 0.4 * Math.cos(dy * 0.004)); ctx.globalAlpha = 1; ctx.drawImage(src, 0, y, W, 6, o, y, W, 6); if (mix > 0) { ctx.globalAlpha = mix; ctx.drawImage(other, 0, y, W, 6, -o, y, W, 6); } }
      ctx.globalAlpha = 1; ctx.save(); ctx.strokeStyle = 'rgba(255,255,255,0.7)';
      for (let r = 0; r < 4; r++) { const rp = sat(p * 1.4 - r * 0.12); if (rp <= 0 || rp >= 1) continue; ctx.globalAlpha = (1 - rp) * 0.8; ctx.lineWidth = 3 * (1 - rp) + 0.5; ctx.beginPath(); ctx.ellipse(W / 2, H * 0.55, rp * W * 0.9, rp * W * 0.65, 0, 0, 6.283); ctx.stroke(); }
      ctx.restore();
    }
  }

  // ---------- frame ----------
  const BUF = {};
  function bufs() { if (!BUF.a) { BUF.a = mk(W, H); BUF.b = mk(W, H); } return BUF; }
  function sceneAt(plan, T) { const S = plan.scenes; for (let i = 0; i < S.length; i++) if (T < S[i].start + S[i].dur) return i; return S.length - 1; }
  function renderScene(cv, sc, u, T, plan, hide, env) {
    const ctx = cv.getContext('2d'); ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over'; ctx.filter = 'none';
    ctx.fillStyle = '#f3dfc0'; ctx.fillRect(0, 0, W, H);
    SC[sc.type].draw(ctx, sc, u, T, plan, hide, env, cv);
    ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over'; ctx.filter = 'none';
  }
  function poseOf(sc, id, u) { const def = SC[sc.type]; if (!def.slot) return null; const k = sc.photos.indexOf(id); const s = def.slot(sc, u, k < 0 ? 0 : k); return s; }

  // renderFrame(T): pure function of film time T. Returns the scene index.
  function renderFrame(out, plan, T, env, sampler) {
    const ctx = out.getContext('2d'); const S = plan.scenes; T = clamp(T, 0, plan.total - 1e-4);
    if (!loaded) { ctx.fillStyle = '#f3dfc0'; ctx.fillRect(0, 0, W, H); return 0; }
    const { a, b } = bufs(); const i = sceneAt(plan, T), sc = S[i];
    let A = null, Bs = null, p = 0;
    if (i < S.length - 1 && T > sc.start + sc.dur - TR / 2) { A = sc; Bs = S[i + 1]; }
    else if (i > 0 && T < sc.start + TR / 2) { A = S[i - 1]; Bs = sc; }
    if (A) {
      const bnd = Bs.start; p = sat((T - (bnd - TR / 2)) / TR);
      const carry = Bs.carryIn;
      renderScene(a, A, T - A.start, T, plan, carry, env);
      renderScene(b, Bs, T - Bs.start, T, plan, carry, env);
      composite(ctx, a, b, p, Bs.tIn, T);
      // carried photo flies across the cut
      if (carry != null) {
        const from = poseOf(A, carry, A.dur - TR / 2), to = poseOf(Bs, carry, TR / 2);
        if (from && to) {
          const e = E.io(p), ph = plan.photos[carry], arc = Math.sin(Math.PI * e);
          const kind = e < 0.5 ? (from.kind || 'print') : (to.kind || 'print');
          drawPrint(ctx, ph, lerp(from.x, to.x, e), lerp(from.y, to.y, e) - arc * 60, lerp(from.w, to.w, e) * (1 + arc * 0.18), lerp(from.rot, to.rot, e) + arc * 0.25 * (from.x < to.x ? 1 : -1), { kind, shadow: 14 + arc * 26, fall: arc * 18, caption: kind === 'print' ? ph.place : null, capP: 1 });
        }
      }
      if (Bs.balloonCarry) {
        const f = balloonPath(A.type, A.dur - TR / 2, A.dur), t2 = balloonPath(Bs.type, TR / 2, Bs.dur), e = E.sine(p);
        if (f && t2) drawBalloon(ctx, lerp(f.x, t2.x, e), lerp(f.y, t2.y, e), lerp(f.s, t2.s, e), T, {});
      }
    } else {
      renderScene(a, sc, T - sc.start, T, plan, null, env); ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over'; ctx.drawImage(a, 0, 0);
    }
    // global layers: warm vignette + film grain (grain changes 24×/s, seeded by frame)
    ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalAlpha = 1;
    const v = ctx.createRadialGradient(W / 2, H * 0.48, W * 0.42, W / 2, H * 0.5, H * 0.72); v.addColorStop(0, 'rgba(90,40,10,0)'); v.addColorStop(1, 'rgba(90,40,10,0.32)');
    ctx.fillStyle = v; ctx.fillRect(0, 0, W, H);
    const fi = Math.floor(T * 24) + ((env && env.grainShift) || 0), gt = TEX.grain[fi % 4], ox = -Math.floor(h2(fi, 1) * 192), oy = -Math.floor(h2(fi, 2) * 192);
    ctx.globalCompositeOperation = 'overlay'; for (let y = oy; y < H; y += 192) for (let x = ox; x < W; x += 192) ctx.drawImage(gt, x, y);
    ctx.globalCompositeOperation = 'source-over';
    if (sampler) sampler(out);
    return i;
  }

  // ---------- stillness meter ----------
  function makeMeter() {
    const sw = 68, sh = 120, c = mk(sw, sh), x = c.getContext('2d', { willReadFrequently: true });
    let prev = null;
    return {
      reset() { prev = null; },
      sample(src) {
        x.imageSmoothingEnabled = true; x.imageSmoothingQuality = 'high'; x.drawImage(src, 0, 0, sw, sh); const d = x.getImageData(0, 0, sw, sh).data; let ch = 0;
        if (prev) { for (let i = 0; i < d.length; i += 4) { if (Math.abs(d[i] - prev[i]) + Math.abs(d[i + 1] - prev[i + 1]) + Math.abs(d[i + 2] - prev[i + 2]) > PIX) ch++; } }
        const had = !!prev; prev = new Uint8ClampedArray(d); return had ? (ch / (sw * sh)) * 100 : null;
      }
    };
  }
  const PIX = 10; // per-pixel RGB-sum change that counts as motion; grain alone stays under it
  const THRESH = 1.0; // % of pixels changed frame-to-frame (30 fps); below this counts as "still"

  return { TEX, W, H, BEAT, TR, THRESH, loadAll, isLoaded: () => loaded, buildPlan, renderFrame, sceneAt, makeMeter, band, BALLOON, BEATS, RANGE, NAME, gradeOf, TRIP };
})();
