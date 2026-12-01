/* last-round.jsx — "Last Round" film template (Storyni).
   Same skeleton as neon-night.jsx: one tree, every value a pure function of authored T,
   same beat-based cue table. Only look, motion character, music, finale and ending change.
   120 bpm. All hits are in beats from a scene cue (lb = local beat).
   Spec: LAST_ROUND_SPEC.md */

const { useComposition, Shot, Easing, clamp, CompositionStage,
        useTweaks, TweaksPanel, TweakSection, TweakSlider, TweakToggle } = window;

const W = 1080, H = 1920, FPS = 30;
const BPM = 120, BEAT = 60 / BPM, BAR = BEAT * 4;

const C = {
  night: '#0E0604', wall: '#1C0D07', wood: '#3A1D0E', whisky: '#8A4A1C', amber: '#FFB347', brass: '#C9A15A',
  neon: '#FF2E2E', neonCore: '#FFE3DC', red: '#D6262B', chalk: '#F1ECE0', chalkY: '#F4D77A', board: '#1B1D1A',
  paper: '#F4F0E6', print: '#F6F3EC', ink: '#2A2420', kraft: '#B48C5C', cream: '#EAD9B8', white: '#FFFFFF',
};
const ACC = [C.amber, '#FF6A4D', C.chalkY, C.cream];
const SCRIPT = "'Neonderthaw','Yellowtail',cursive";
const HAND = "'Permanent Marker','Marker Felt',cursive";
const MONO = "'IBM Plex Mono',ui-monospace,monospace";

/* ── data the app fills ───────────────────────────────────────────── */
const DATA = {
  title: 'FRIDAY DRINKS', date: 'FRI 13 NOV', monthYear: 'NOV 2026', firstName: 'Leo',
  notesTotal: 6, videos: 0, firstPhoto: '19:10', lastPhoto: '00:40', funLine: 'SANG ANYWAY.',
  plan: [
    { time: '19:00', item: 'PINTS AT THE ANCHOR', done: true },
    { time: '21:00', item: 'KARAOKE SIGN-UP', done: true },
    { time: '22:30', item: 'DANCE ON TABLES', done: true },
    { time: '00:00', item: 'KEBAB RUN', done: false },
    { time: '01:00', item: 'WALK HOME', done: false },
  ],
  chapters: [
    { title: 'THE ANCHOR', from: '19:10', to: '21:00', mins: 110, share: 0.34, color: ACC[0],
      note: 'QUEUE AT THE BAR. WORTH IT.',
      split: { label: '20:07 · THE ANCHOR', pick: [0.1, 0.35, 0.6] },
      burst: { label: '4 PRINTS · 20:41', pick: [0.45, 0.6, 0.75, 0.9] } },
    { title: 'KARAOKE', from: '21:00', to: '22:30', mins: 90, share: 0.22, color: ACC[1],
      note: null,
      timeline: ['21:04', '21:12', '21:26', '21:40', '21:52', '22:03', '22:15', '22:28'] },
    { title: 'LAST ORDERS', from: '22:30', to: '00:40', mins: 130, share: 0.44, color: ACC[2],
      note: 'ZOE LOST HER COAT. FOUND A FRIEND.',
      peak: { label: '6 PRINTS · 23:30', pick: [0.05, 0.22, 0.4, 0.57, 0.75, 0.92] } },
  ],
  noteMoment: { lines: ['GOT KICKED OUT', 'OF KARAOKE.', 'SANG ANYWAY.', 'BEST NIGHT', 'OF THE YEAR.'],
                tag: 'NOTE 04 · 22:31', circle: 3 },
  headline: 'ONE MORE ROUND',
};

/* ── seeded random + motion ───────────────────────────────────────── */
function rng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6D2B79F5) >>> 0; let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
const MOTION = {
  enter: (p) => Easing.easeOutCubic(clamp(p, 0, 1)),
  pop: (p) => Easing.easeOutBack(clamp(p, 0, 1)),
  slam: (p) => Easing.easeOutExpo(clamp(p, 0, 1)),
  inQ: (p) => Easing.easeInCubic(clamp(p, 0, 1)),
};
const P = (T, s, d) => clamp((T - s) / d, 0, 1);
const flare = (T, at, tau = 0.22) => (T < at ? 0 : Math.exp(-(T - at) / tau));
const beatEnv = (T) => { const f = ((T / BEAT) % 1 + 1) % 1; return Math.exp(-f * BEAT / 0.14); };
const lerp = (a, b, e) => a + (b - a) * e;
const fit = (text, maxW, maxSize, k) => Math.min(maxSize, maxW / (Math.max(1, text.length) * k));
const longest = (ls) => ls.reduce((a, l) => (l.length > a.length ? l : a), '');
const titleCase = (s) => s.toLowerCase().replace(/(^|\s)\S/g, (m) => m.toUpperCase());

/* ── textures ─────────────────────────────────────────────────────── */
const svgUrl = (s) => `url("data:image/svg+xml;utf8,${s}")`;
const GRAIN = svgUrl("<svg xmlns='http://www.w3.org/2000/svg' width='240' height='240'><filter id='n'><feTurbulence type='fractalNoise' baseFrequency='.9' numOctaves='2' stitchTiles='stitch'/><feColorMatrix values='0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 .6 0'/></filter><rect width='100%' height='100%' filter='url(%23n)'/></svg>");
const CHALK = svgUrl("<svg xmlns='http://www.w3.org/2000/svg' width='160' height='160'><filter id='c'><feTurbulence type='fractalNoise' baseFrequency='1.3' numOctaves='2' stitchTiles='stitch'/><feColorMatrix values='0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  -2.6 0 0 0 2.15'/></filter><rect width='100%' height='100%' filter='url(%23c)'/></svg>");
const WALL_BG = 'repeating-linear-gradient(90deg, rgba(0,0,0,0) 0 148px, rgba(0,0,0,.55) 148px 154px), repeating-linear-gradient(90deg, rgba(255,190,120,.035) 0 2px, rgba(0,0,0,0) 2px 9px, rgba(0,0,0,.09) 9px 12px, rgba(0,0,0,0) 12px 19px), linear-gradient(180deg, #33190D 0%, #1C0D07 100%)';
const TABLE_BG = 'repeating-linear-gradient(0deg, rgba(0,0,0,0) 0 318px, rgba(0,0,0,.5) 318px 322px), repeating-linear-gradient(2deg, rgba(255,190,120,.05) 0 3px, rgba(0,0,0,0) 3px 12px, rgba(0,0,0,.12) 12px 14px, rgba(0,0,0,0) 14px 27px), repeating-linear-gradient(-1deg, rgba(0,0,0,0) 0 61px, rgba(25,8,0,.2) 61px 66px, rgba(0,0,0,0) 66px 141px), radial-gradient(ellipse 30% 8% at 70% 30%, rgba(0,0,0,.18), rgba(0,0,0,0)), radial-gradient(ellipse 25% 6% at 30% 70%, rgba(0,0,0,.16), rgba(0,0,0,0)), linear-gradient(180deg, #5A3018 0%, #40200E 55%, #2A1408 100%)';
const PRINT_BG = 'linear-gradient(170deg, #FBF9F3, #ECE6DA)';

/* ── placeholder photo (warm tungsten + flash hotspot) ────────────── */
const PAL = ['#FFB347', '#E8442E', '#FFD27A', '#B5562A', '#7A2E1E', '#F08A4B'];
const _bg = new Map();
function photoBg(i) {
  if (_bg.has(i)) return _bg.get(i);
  const r = rng(i * 977 + 13);
  const a = PAL[Math.floor(r() * 6)], b = PAL[Math.floor(r() * 6)];
  const x1 = (r() * 100) | 0, y1 = (r() * 55) | 0, x2 = (r() * 100) | 0, y2 = (35 + r() * 50) | 0, fx = (25 + r() * 50) | 0, fy = (30 + r() * 35) | 0;
  const v = `linear-gradient(0deg, rgba(10,4,2,.72) 0%, rgba(10,4,2,0) 45%), radial-gradient(circle at ${fx}% ${fy}%, rgba(255,248,232,.42) 0%, rgba(255,248,232,0) 20%), radial-gradient(ellipse at ${x1}% ${y1}%, ${a}d0 0%, ${a}00 46%), radial-gradient(ellipse at ${x2}% ${y2}%, ${b}b0 0%, ${b}00 52%), linear-gradient(180deg, #3A1A0E 0%, #120704 100%)`;
  _bg.set(i, v); return v;
}
function Photo({ i, kb = 0, bright = 1, blur = 0, style }) {
  const f = (bright !== 1 || blur) ? `brightness(${bright}) contrast(${bright > 1.2 ? 0.9 : 1})${blur ? ` blur(${blur}px)` : ''}` : undefined;
  return (
    <div style={{ position: 'absolute', overflow: 'hidden', ...style }}>
      <div style={{ position: 'absolute', inset: 0, background: photoBg(i), transform: `scale(${1 + kb})`, filter: f }} />
    </div>
  );
}
/* Instant print: outer box w×h; pad 5% w, bottom strip 15% w (caption area). */
function Print({ i, x, y, w, h, rot = 0, fl = 0, lift = 0, cap, capSize, capColor = C.ink, capOp = 1, kb = 0, bright = 1, op = 1, z, tf = '', origin = '50% 50%', tape }) {
  const pad = Math.max(4, w * 0.05), bot = Math.max(10, w * 0.15);
  return (
    <div style={{ position: 'absolute', left: x, top: y, width: w, height: h, opacity: op, zIndex: z, transformOrigin: origin,
      transform: `${tf} rotate(${rot}deg)`, background: PRINT_BG,
      boxShadow: `0 ${3 + 18 * lift}px ${8 + 30 * lift}px rgba(0,0,0,${0.5 + 0.15 * lift}), 0 1px 2px rgba(0,0,0,.4)` }}>
      <Photo i={i} kb={kb} bright={bright * (1 + 0.55 * fl)} style={{ left: pad, top: pad, width: w - 2 * pad, height: h - pad - bot }} />
      {fl > 0.02 && <div style={{ position: 'absolute', left: pad, top: pad, width: w - 2 * pad, height: h - pad - bot, opacity: fl * 0.8, mixBlendMode: 'screen',
        background: 'radial-gradient(circle at 68% 26%, rgba(255,255,250,.95), rgba(255,250,235,0) 62%)' }} />}
      {cap && <div style={{ position: 'absolute', left: pad, right: pad, top: h - bot, height: bot, display: 'flex', alignItems: 'center', justifyContent: 'center',
        fontFamily: HAND, fontSize: capSize || bot * 0.5, color: capColor, whiteSpace: 'nowrap', opacity: capOp }}>{cap}</div>}
      {tape && <div style={{ position: 'absolute', left: w / 2 - w * 0.2, top: -w * 0.05, width: w * 0.4, height: w * 0.1, transform: `rotate(${tape}deg)`,
        background: 'rgba(236,224,196,.78)', boxShadow: '0 1px 2px rgba(0,0,0,.2)' }} />}
    </div>
  );
}
/* Camera-flash bloom: a hot white core, warm falloff and three streaks. */
function FlashPop({ x, y, s, a }) {
  if (a <= 0.01) return null;
  return (
    <div style={{ position: 'absolute', left: x - s / 2, top: y - s / 2, width: s, height: s, opacity: Math.min(1, a), pointerEvents: 'none', mixBlendMode: 'screen', zIndex: 20 }}>
      <div style={{ position: 'absolute', inset: 0, borderRadius: '50%', background: 'radial-gradient(circle, #fff 0%, rgba(255,246,228,.9) 9%, rgba(255,214,160,.35) 28%, rgba(255,180,100,0) 64%)' }} />
      {[15, 75, 135].map((r) => <div key={r} style={{ position: 'absolute', left: 0, top: s / 2 - 2, width: s, height: 4, transform: `rotate(${r}deg)`,
        background: 'linear-gradient(90deg, rgba(255,255,255,0), #fff 50%, rgba(255,255,255,0))', filter: 'blur(1px)' }} />)}
    </div>
  );
}

/* ── type ─────────────────────────────────────────────────────────── */
function Chalk({ children, size, color = C.chalk, lh = 1, op = 1, style }) {
  return (
    <div style={{ fontFamily: HAND, fontSize: size, lineHeight: lh, color, whiteSpace: 'pre', opacity: op, WebkitMaskImage: CHALK, maskImage: CHALK,
      textShadow: `0 0 1px ${color}, 0 0 10px rgba(255,255,255,.06)`, ...style }}>{children}</div>
  );
}
function Marker({ children, size, color = C.ink, lh = 1.1, style }) {
  return <div style={{ fontFamily: HAND, fontSize: size, lineHeight: lh, color, whiteSpace: 'pre', ...style }}>{children}</div>;
}
function NeonScript({ children, size, op = 1, glow = 1, style }) {
  return (
    <div style={{ fontFamily: SCRIPT, fontSize: size, lineHeight: 1.1, color: C.neonCore, whiteSpace: 'pre', opacity: op,
      textShadow: `0 0 3px ${C.neon}, 0 0 ${10 * glow}px ${C.neon}, 0 0 ${26 * glow}px ${C.neon}, 0 0 ${60 * glow}px rgba(255,46,46,.6)`, ...style }}>{children}</div>
  );
}
/* Receipt slip: printer mono on thermal paper. */
function Slip({ children, size = 36, rot = 0, style }) {
  return (
    <div style={{ fontFamily: MONO, fontWeight: 500, fontSize: size, letterSpacing: 2, lineHeight: 1.3, color: C.ink, background: C.paper,
      padding: '12px 22px', whiteSpace: 'pre', transform: `rotate(${rot}deg)`, boxShadow: '0 6px 14px rgba(0,0,0,.5)', ...style }}>{children}</div>
  );
}
/* Write-on: chalk / marker / neon revealed left→right. */
function Reveal({ p, children, style }) {
  return <div style={{ position: 'absolute', clipPath: `inset(-25% ${(1 - clamp(p, 0, 1)) * 100}% -25% -6%)`, ...style }}>{children}</div>;
}

/* ── scene furniture ──────────────────────────────────────────────── */
/* The whole film sits on one bar table: dark sticky wood, rings, caps, a bottle, napkins, wet spots. */
function Wet({ x, y, w, h, rot = 0 }) {
  return <div style={{ position: 'absolute', left: x, top: y, width: w, height: h, borderRadius: '46% 54% 50% 50% / 55% 45% 55% 45%', transform: `rotate(${rot}deg)`,
    background: 'radial-gradient(ellipse at 35% 30%, rgba(255,214,150,.30), rgba(60,24,6,.22) 45%, rgba(20,8,2,.28) 100%)', boxShadow: 'inset 0 0 6px rgba(255,200,130,.25)' }} />;
}
function Napkin({ x, y, w, h, rot = 0 }) {
  return <div style={{ position: 'absolute', left: x, top: y, width: w, height: h, transform: `rotate(${rot}deg)`, filter: 'drop-shadow(0 6px 10px rgba(0,0,0,.45))',
    clipPath: 'polygon(6% 10%, 30% 0, 62% 6%, 92% 2%, 100% 34%, 94% 62%, 100% 92%, 66% 100%, 38% 94%, 8% 100%, 0 70%, 5% 40%)',
    background: 'linear-gradient(130deg, #F4F1EA 0%, #D9D3C7 30%, #F2EEE6 48%, #CFC8BB 70%, #EFEBE2 100%)' }} />;
}
function Bottle({ x, y, rot }) {
  return (
    <div style={{ position: 'absolute', left: x, top: y, width: 520, height: 170, transform: `rotate(${rot}deg)`, filter: 'drop-shadow(0 14px 18px rgba(0,0,0,.6))' }}>
      <div style={{ position: 'absolute', left: 0, top: 0, width: 330, height: 170, borderRadius: '30px 60px 60px 30px', background: 'linear-gradient(180deg, #3A1E0C 0%, #8A4E1E 30%, #2A1406 60%, #120802 100%)' }}>
        <div style={{ position: 'absolute', left: 120, top: 20, width: 170, height: 130, background: 'linear-gradient(180deg, #C9B48A, #9C8660)', opacity: 0.85 }} />
      </div>
      <div style={{ position: 'absolute', left: 310, top: 50, width: 190, height: 70, borderRadius: '10px 26px 26px 10px', background: 'linear-gradient(180deg, #3A1E0C 0%, #9A5A26 35%, #1E0E04 100%)' }} />
      <div style={{ position: 'absolute', left: 30, top: 30, width: 460, height: 10, borderRadius: 5, background: 'rgba(255,220,170,.35)' }} />
    </div>
  );
}
function TableDeco() {
  return (
    <React.Fragment>
      <Ring x={190} y={260} d={300} o={0.5} /><Ring x={230} y={300} d={210} o={0.35} /><Ring x={580} y={190} d={250} o={0.4} />
      <Ring x={70} y={1090} d={280} o={0.45} /><Ring x={120} y={1720} d={320} o={0.42} /><Ring x={600} y={1740} d={290} o={0.4} /><Ring x={990} y={1320} d={230} o={0.35} />
      <Wet x={10} y={1300} w={180} h={110} rot={-20} /><Wet x={60} y={560} w={120} h={70} rot={30} /><Wet x={880} y={560} w={160} h={90} rot={12} /><Wet x={420} y={1460} w={140} h={80} rot={-8} />
      <Bottle x={-260} y={1720} rot={-28} />
    </React.Fragment>
  );
}
function Table({ top = 0, deco = true, children }) {
  return (
    <div style={{ position: 'absolute', left: 0, top, width: W, height: H - top, background: '#140805', overflow: 'hidden' }}>
      <div style={{ position: 'absolute', left: 0, top: -top, width: W, height: H, backgroundImage: "url('./assets/pub-bg-2.jpg')", backgroundSize: 'cover', backgroundPosition: '50% 50%',
        filter: 'saturate(1.05) contrast(1.05) brightness(.85)', transform: 'scale(1.04)' }} />
      <div style={{ position: 'absolute', left: 0, top: -top, width: W, height: H, background: 'linear-gradient(180deg, rgba(14,6,4,.35) 0%, rgba(14,6,4,.15) 35%, rgba(14,6,4,.45) 75%, rgba(14,6,4,.75) 100%), radial-gradient(ellipse 70% 40% at 30% 18%, rgba(255,160,70,.22), rgba(255,160,70,0)), radial-gradient(ellipse 90% 70% at 50% 50%, rgba(0,0,0,0) 55%, rgba(0,0,0,.6) 100%)' }} />
      {deco && <div style={{ position: 'absolute', left: 0, top: -top, width: W, height: H }}><TableDeco /></div>}
      {children}
    </div>
  );
}
function Wall() { return <Table />; }
function Counter() { return null; }
function Ring({ x, y, d, o = 0.45 }) {
  return <div style={{ position: 'absolute', left: x - d / 2, top: y - d / 2, width: d, height: d, borderRadius: '50%', border: `${d * 0.045}px solid rgba(40,14,3,${o})`,
    filter: 'blur(1.2px)', boxShadow: `inset 0 0 ${d * 0.08}px rgba(40,14,3,${o * 0.6})` }} />;
}
function Cap({ x, y, d = 74, rot = 0 }) {
  return (
    <div style={{ position: 'absolute', left: x - d / 2, top: y - d / 2, width: d, height: d, borderRadius: '50%', transform: `rotate(${rot}deg)`,
      background: 'repeating-conic-gradient(#B39A6C 0 7deg, #6A5536 7deg 14deg)', boxShadow: '0 4px 8px rgba(0,0,0,.55)' }}>
      <div style={{ position: 'absolute', inset: d * 0.12, borderRadius: '50%', background: 'radial-gradient(circle at 40% 35%, #E6D8B5, #9C8660 70%, #6E5A3B)' }} />
    </div>
  );
}
function Board({ x, y, w, h }) {
  return (
    <div style={{ position: 'absolute', left: x, top: y, width: w, height: h, borderRadius: 6, background: 'linear-gradient(135deg, #6A3E20, #3E2210)', padding: 20, boxSizing: 'border-box',
      boxShadow: '0 18px 40px rgba(0,0,0,.6), inset 0 0 0 2px rgba(255,210,150,.12)' }}>
      <div style={{ position: 'relative', width: '100%', height: '100%', background: `radial-gradient(ellipse at 30% 28%, rgba(255,255,255,.08), rgba(255,255,255,0) 60%), radial-gradient(ellipse at 72% 78%, rgba(255,255,255,.05), rgba(255,255,255,0) 55%), repeating-linear-gradient(168deg, rgba(255,255,255,.022) 0 42px, rgba(255,255,255,0) 42px 96px), ${C.board}`,
        boxShadow: 'inset 0 0 40px rgba(0,0,0,.7)' }} />
    </div>
  );
}
function Pint({ x, y, w, h, rot = 0, fill = 1, op = 1, origin = '50% 100%', z }) {
  const clip = 'polygon(0 0,100% 0,87% 100%,13% 100%)', bh = fill * h * 0.94, foam = Math.min(h * 0.12, bh * 0.35);
  return (
    <div style={{ position: 'absolute', left: x, top: y, width: w, height: h, opacity: op, zIndex: z, transform: `rotate(${rot}deg)`, transformOrigin: origin }}>
      <div style={{ position: 'absolute', inset: 0, clipPath: clip, background: 'linear-gradient(90deg, rgba(255,235,210,.24), rgba(255,235,210,.05) 40%, rgba(255,235,210,.16))' }}>
        <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, height: bh, background: 'linear-gradient(180deg, #F7A526 0%, #C8670E 100%)' }}>
          <div style={{ position: 'absolute', left: 0, right: 0, top: 0, height: foam, background: 'linear-gradient(180deg, #FFF8E8, #EEDDB8)' }} />
        </div>
        <div style={{ position: 'absolute', left: '18%', top: '4%', width: '7%', height: '88%', background: 'rgba(255,255,255,.28)' }} />
      </div>
      <svg viewBox={`0 0 ${w} ${h}`} style={{ position: 'absolute', inset: 0, width: w, height: h, overflow: 'visible' }}>
        <polygon points={`1,1 ${w - 1},1 ${w * 0.87},${h - 1} ${w * 0.13},${h - 1}`} fill="none" stroke="rgba(255,240,220,.7)" strokeWidth={Math.max(1.5, w / 60)} strokeLinejoin="round" />
      </svg>
    </div>
  );
}

/* ── neon balloon bar sign (viewBox 200×300) ──────────────────────── */
const ENV = 'M100 12 C44 12 12 58 12 112 C12 160 46 192 74 226 L126 226 C154 192 188 160 188 112 C188 58 156 12 100 12 Z';
const GORES = ['M100 12 C72 40 66 160 88 226', 'M100 12 C128 40 134 160 112 226', 'M100 12 C52 30 38 150 78 224', 'M100 12 C148 30 162 150 122 224'];
const BANDS = ['M24 78 Q100 96 176 78', 'M14 132 Q100 152 186 132', 'M30 180 Q100 198 170 180'];
const NECK = 'M76 226 L124 226 L120 244 L80 244 Z';
const ROPES = 'M82 244 L88 262 M118 244 L112 262';
const BASKET = 'M84 262 L116 262 L113 292 L87 292 Z';
const FLAME = 'M100 260 C94 253 95 246 100 240 C105 246 106 253 100 260 Z';
const TUBES = [
  { k: 'env', d: [ENV], c: C.neon }, { k: 'gore', d: GORES, c: C.neon }, { k: 'band', d: BANDS, c: C.neon },
  { k: 'neck', d: [NECK, ROPES], c: C.neon }, { k: 'basket', d: [BASKET], c: C.amber }, { k: 'flame', d: [FLAME], c: C.amber },
];
function Balloon({ x, y, w, lit, glow = 1, op = 1 }) {
  const s = w / 200, px = 4.5 + 6.5 * clamp((w - 130) / 470, 0, 1), sw = px / s, std = (6 * glow) / s;
  const avg = TUBES.reduce((a, t) => a + (lit[t.k] ?? 1), 0) / TUBES.length;
  const plate = clamp((330 - w) / 130, 0, 1);
  return (
    <React.Fragment>
      <div style={{ position: 'absolute', left: x + w / 2 - w * 1.3, top: y + w * 0.75 - w * 1.3, width: w * 2.6, height: w * 2.6, borderRadius: '50%', opacity: 0.4 * avg * op,
        background: 'radial-gradient(circle, rgba(255,46,30,.55), rgba(255,46,30,0) 62%)', pointerEvents: 'none' }} />
      {plate > 0 && <div style={{ position: 'absolute', left: x - w * 0.12, top: y - w * 0.08, width: w * 1.24, height: w * 1.62, borderRadius: w * 0.06, opacity: plate * op,
        background: 'rgba(22,6,5,.62)', border: '1px solid rgba(255,140,120,.2)', boxShadow: '0 8px 20px rgba(0,0,0,.5)' }} />}
      <svg viewBox="0 0 200 300" style={{ position: 'absolute', left: x, top: y, width: w, height: w * 1.5, overflow: 'visible', opacity: op }}>
        <defs>
          <filter id="lrGlow" x="-60%" y="-60%" width="220%" height="220%">
            <feGaussianBlur in="SourceGraphic" stdDeviation={std} result="a" />
            <feGaussianBlur in="SourceGraphic" stdDeviation={std * 3} result="b" />
            <feMerge><feMergeNode in="b" /><feMergeNode in="a" /><feMergeNode in="SourceGraphic" /></feMerge>
          </filter>
        </defs>
        <g filter="url(#lrGlow)" fill="none" strokeLinecap="round" strokeLinejoin="round">
          {TUBES.map((t) => (
            <g key={t.k} opacity={Math.max(0.08, lit[t.k] ?? 1)}>
              {t.d.map((d, j) => <path key={j} d={d} stroke={t.c} strokeWidth={sw} />)}
              {t.d.map((d, j) => <path key={'c' + j} d={d} stroke="#FFF1EC" strokeOpacity={0.85} strokeWidth={sw * 0.4} />)}
            </g>
          ))}
        </g>
      </svg>
    </React.Fragment>
  );
}
function tubeOn(T, at, reduced) {
  if (T < at) return 0;
  const dt = T - at;
  if (reduced) return P(T, at, 0.3);
  if (dt < 0.07) return 0.75;
  if (dt < 0.17) return 0.12;
  if (dt < 0.32) return 0.12 + 0.88 * ((dt - 0.17) / 0.15);
  return 1;
}
const POSE = { IGN: { x: 315, y: 150, w: 450 }, COR: { x: 884, y: 64, w: 130 }, END: { x: 80, y: 430, w: 320 } };
const lerpPose = (a, b, e) => ({ x: lerp(a.x, b.x, e), y: lerp(a.y, b.y, e), w: lerp(a.w, b.w, e) });
function balloonPose(T, CU) {
  if (T < CU.Plan - BEAT) return POSE.IGN;
  if (T < CU.Ending) return lerpPose(POSE.IGN, POSE.COR, MOTION.enter(P(T, CU.Plan - BEAT, BEAT)));
  return lerpPose(POSE.COR, POSE.END, MOTION.enter(P(T, CU.Ending + BEAT, 1.5 * BEAT)));
}
function BalloonSticker({ d }) {
  return (
    <div style={{ width: d, height: d, borderRadius: '50%', background: 'radial-gradient(circle at 40% 35%, #F6EEDC, #E4D5B6)', boxShadow: '0 6px 16px rgba(0,0,0,.45), inset 0 0 0 3px rgba(214,38,43,.25)',
      display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
      <svg viewBox="0 0 200 300" style={{ width: d * 0.48, height: d * 0.72 }} fill="none" stroke={C.red} strokeWidth="9" strokeLinecap="round" strokeLinejoin="round">
        <path d={ENV} />{GORES.slice(0, 2).map((g, k) => <path key={k} d={g} />)}<path d={NECK} /><path d={ROPES} /><path d={BASKET} />
      </svg>
    </div>
  );
}
const toMin = (s) => { const [h, m] = s.split(':').map(Number); return h * 60 + m; };
const fmtMin = (m) => { m = ((Math.round(m) % 1440) + 1440) % 1440; return String(Math.floor(m / 60)).padStart(2, '0') + ':' + String(m % 60).padStart(2, '0'); };

/* ── light + smoke + grain ────────────────────────────────────────── */
function Smoke({ T, amt = 1 }) {
  return [0, 1, 2].map((k) => {
    const cx = [260, 820, 480][k] + 120 * Math.sin(T * 0.11 + k * 2), cy = [480, 1060, 1580][k] + 60 * Math.cos(T * 0.09 + k);
    return <div key={k} style={{ position: 'absolute', left: cx - 700, top: cy - 420, width: 1400, height: 840, borderRadius: '50%', opacity: amt, pointerEvents: 'none',
      background: 'radial-gradient(closest-side, rgba(255,214,170,.11), rgba(255,214,170,0))', transform: `rotate(${-12 + 6 * k}deg)`, mixBlendMode: 'screen' }} />;
  });
}
function Grain({ T, amt }) {
  const r = rng(Math.floor(T * FPS) * 7 + 3);
  return <div style={{ position: 'absolute', inset: 0, backgroundImage: GRAIN, backgroundPosition: `${(r() * 240) | 0}px ${(r() * 240) | 0}px`, opacity: amt, mixBlendMode: 'overlay', pointerEvents: 'none' }} />;
}

/* ── chapters model ───────────────────────────────────────────────── */
function buildChapters(N, ch3Note) {
  let start = 0;
  return DATA.chapters.map((c, k, arr) => {
    const count = k === arr.length - 1 ? N - start : Math.max(1, Math.round(N * c.share));
    const ch = { ...c, n: k + 1, start, count, note: k === 2 && !ch3Note ? null : c.note };
    ch.pick = (f) => start + Math.min(count - 1, Math.floor(f * count));
    start += count;
    return ch;
  });
}

/* ── 1 · Opening ──────────────────────────────────────────────────── */
function Opening({ T, t0, reduced }) {
  const b = (n) => t0 + n * BEAT, out = 1 - P(T, b(7.4), 0.5);
  const text = titleCase(DATA.title), tSize = fit(text, 940, 200, 0.5);
  const wp = P(T, b(4), 1.5 * BEAT), buzz = T >= b(5.5) ? tubeOn(T, b(5.5), reduced) : 1;
  const mat = MOTION.pop(P(T, b(6), 0.5));
  return (
    <div style={{ position: 'absolute', inset: 0 }}>
      <Wall />
      <Counter y={1660} />
      <Ring x={600} y={1800} d={190} />
      <div style={{ position: 'absolute', inset: 0, opacity: out }}>
        <Reveal p={reduced ? 1 : wp} style={{ left: 0, top: 870, width: W, display: 'flex', justifyContent: 'center', opacity: reduced ? P(T, b(4), 0.3) : 1 }}>
          <NeonScript size={tSize} op={buzz} glow={0.9 + 0.3 * beatEnv(T)}>{text}</NeonScript>
        </Reveal>
        <div style={{ position: 'absolute', left: 540 - 180, top: 1190, width: 360, height: 360, borderRadius: '50%', opacity: clamp(mat * 2, 0, 1),
          transform: `perspective(1200px) rotateY(${(1 - mat) * 90}deg) rotate(-4deg)`,
          background: 'radial-gradient(circle at 38% 32%, #CFAB7A, #A98454 75%, #8E6B40)', boxShadow: '0 14px 30px rgba(0,0,0,.6)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
          <Chalk size={fit(longest(DATA.date.split(' ').length > 2 ? [DATA.date.split(' ')[0], DATA.date.split(' ').slice(1).join(' ')] : [DATA.date]), 270, 96, 0.72)} lh={1.1} style={{ textAlign: 'center' }}>{DATA.date.replace(' ', '\n')}</Chalk>
        </div>
      </div>
    </div>
  );
}

/* ── 2 · Tonight's specials ───────────────────────────────────────── */
function Plan({ T, t0, reduced }) {
  const b = (n) => t0 + n * BEAT;
  const rows = DATA.plan.slice(0, 5), more = DATA.plan.length - rows.length;
  const out = 1 - P(T, b(11.4), 0.5);
  const hd = "TONIGHT'S SPECIALS", hSize = fit(hd, 820, 110, 0.7);
  let d = 0;
  return (
    <div style={{ position: 'absolute', inset: 0 }}>
      <Wall />
      <div style={{ position: 'absolute', left: 280, top: 160, width: 520, height: 300, borderRadius: '50%', background: 'radial-gradient(closest-side, rgba(255,190,100,.35), rgba(255,190,100,0))' }} />
      <div style={{ position: 'absolute', inset: 0, opacity: out, transform: `scale(${1 + 0.03 * P(T, b(11.4), 0.5)})` }}>
        <Board x={50} y={290} w={980} h={1300} />
        <Reveal p={reduced ? 1 : P(T, b(0), 0.5)} style={{ left: 0, top: 360, width: W, display: 'flex', justifyContent: 'center', opacity: reduced ? P(T, b(0), 0.3) : 1 }}>
          <Chalk size={hSize}>{hd}</Chalk>
        </Reveal>
        <div style={{ position: 'absolute', left: 140, top: 360 + hSize * 1.1, width: 800 * MOTION.enter(P(T, b(0.5), 0.4)), height: 6, borderRadius: 3, background: C.chalk, opacity: 0.8, WebkitMaskImage: CHALK, maskImage: CHALK }} />
        {rows.map((r, i) => {
          const y = 600 + i * 180, wp = P(T, b(1) + i * 0.1, 0.45);
          const at = r.done ? b(3 + d) : Infinity;
          if (r.done) d++;
          const on = r.done ? (reduced ? P(T, at, 0.2) : (T >= at ? 1 : 0)) : 0;
          const fl = reduced ? 0 : flare(T, at, 0.25);
          const iSize = fit(r.item, 480, 84, 0.7);
          const op = r.done ? 0.78 + 0.22 * on : 0.34;
          return (
            <div key={i} style={{ position: 'absolute', inset: 0, opacity: op, filter: r.done ? 'none' : 'blur(0.8px)' }}>
              <Reveal p={reduced ? 1 : wp} style={{ left: 110, top: y, opacity: reduced ? wp : 1 }}>
                <div style={{ display: 'flex', alignItems: 'baseline', gap: 26 }}>
                  <Chalk size={84} color={C.chalkY}>{r.time}</Chalk>
                  <Chalk size={iSize} style={{ transform: `scale(${1 + 0.05 * fl})`, transformOrigin: '0 60%' }}>{r.item}</Chalk>
                </div>
              </Reveal>
              {r.done && T >= at && (
                <svg viewBox="0 0 80 72" style={{ position: 'absolute', left: 900, top: y - 6, width: 92, height: 84, overflow: 'visible', WebkitMaskImage: CHALK, maskImage: CHALK }}>
                  <path d="M4 40 L28 66 L76 6" fill="none" stroke={C.chalk} strokeWidth="9" strokeLinecap="round" strokeLinejoin="round" strokeDasharray="120" strokeDashoffset={(1 - P(T, at, 0.25)) * 120} />
                </svg>
              )}
            </div>
          );
        })}
        {more > 0 && <div style={{ position: 'absolute', left: 380, top: 1480, opacity: 0.45 * P(T, b(2), 0.4) }}><Chalk size={48}>+{more} MORE</Chalk></div>}
      </div>
    </div>
  );
}

/* ── 3 · Chapter card (reusable) — "Round one" ────────────────────── */
const WORDS = ['ONE', 'TWO', 'THREE', 'FOUR', 'FIVE'];
function cardTiles(n) {
  const cnt = n >= 6 ? Math.min(18, Math.floor(n / 6) * 6) : n;
  const PW = 156, PH = 180, PX = 168, PY = 196, X0 = (W - (6 * PX - 12)) / 2, rows = Math.ceil(cnt / 6), Y0 = 958 + Math.max(0, (588 - rows * PY) / 2);
  return Array.from({ length: cnt }, (_, k) => ({ x: X0 + (k % 6) * PX, y: Y0 + Math.floor(k / 6) * PY, w: PW, h: PH }));
}
function MarkerCircle({ x, y, w, h, p, color = C.red, sw = 5, op = 1, neon }) {
  return (
    <svg viewBox={`0 0 ${w} ${h}`} style={{ position: 'absolute', left: x, top: y, width: w, height: h, overflow: 'visible', zIndex: 8, pointerEvents: 'none', opacity: op,
      filter: neon ? `drop-shadow(0 0 6px ${color}) drop-shadow(0 0 18px ${color})` : 'none' }}>
      <ellipse cx={w / 2} cy={h / 2} rx={w / 2} ry={h / 2} fill="none" stroke={color} strokeWidth={sw} strokeLinecap="round" pathLength="1" strokeDasharray="1.08" strokeDashoffset={1.08 * (1 - p)} transform={`rotate(-8 ${w / 2} ${h / 2})`} />
      {neon && <ellipse cx={w / 2} cy={h / 2} rx={w / 2} ry={h / 2} fill="none" stroke="#FFE3DC" strokeWidth={sw * 0.35} pathLength="1" strokeDasharray="1.08" strokeDashoffset={1.08 * (1 - p)} transform={`rotate(-8 ${w / 2} ${h / 2})`} />}
    </svg>
  );
}
function TornTag({ x, y, w, size = 40, rot = 0, children }) {
  const zig = `linear-gradient(135deg, ${C.paper} 50%, rgba(0,0,0,0) 50%) 0 0 / 16px 12px repeat-x, linear-gradient(225deg, ${C.paper} 50%, rgba(0,0,0,0) 50%) 0 0 / 16px 12px repeat-x`;
  return (
    <div style={{ position: 'absolute', left: x, top: y, width: w, transform: `rotate(${rot}deg)`, filter: 'drop-shadow(0 8px 12px rgba(0,0,0,.5))', zIndex: 4 }}>
      <div style={{ background: C.paper, padding: '30px 32px 16px', fontFamily: MONO, fontWeight: 500, fontSize: size, lineHeight: 1.3, letterSpacing: 2, color: C.ink, whiteSpace: 'pre' }}>{children}</div>
      <div style={{ height: 12, background: zig }} />
    </div>
  );
}
function zoomPicks(seed, n, pool) {
  const zr = rng(seed), out = [];
  while (out.length < n && pool > n) { const k = Math.floor(zr() * pool); if (!out.includes(k)) out.push(k); }
  return out;
}
function ChapterCard({ T, t0, t1, ch, total, reduced }) {
  const b = (n) => t0 + n * BEAT;
  const lb = (T - t0) / BEAT, beats = Math.round((t1 - t0) / BEAT);
  const col = ch.color, out = 1 - P(T, t1 - 0.18, 0.18);
  const fl0 = flare(T, b(0), reduced ? 0.4 : 0.16);
  const tiles = cardTiles(ch.count);
  const zoomAt = beats >= 16 && tiles.length >= 4 ? [6, 9, 12] : [];
  const zTiles = zoomPicks(ch.n * 77 + 1, zoomAt.length, tiles.length);
  const hlEnd = zoomAt.length ? zoomAt[0] : beats;
  const span = (toMin(ch.to) - toMin(ch.from) + 1440) % 1440;
  const hl = [];
  for (let j = 0; j <= Math.floor(lb) - 4 && 4 + j < hlEnd && tiles.length; j++) {
    let k = Math.floor(rng(ch.n * 1000 + j)() * tiles.length);
    if (hl.length && k === hl[hl.length - 1].k) k = (k + 3) % tiles.length;
    hl.push({ k, at: b(4 + j) });
  }
  const hlOf = (k) => {
    if (zoomAt.length && T >= b(hlEnd)) return { h: 0 };
    for (let q = hl.length - 1, age = 0; q >= 0 && age < 3; q--, age++) if (hl[q].k === k) {
      const base = [1, 0.5, 0.25][age];
      return { h: reduced ? base * P(T, hl[q].at, 0.15) : base, age, at: hl[q].at };
    }
    return { h: 0 };
  };
  const word = WORDS[ch.n - 1] || String(ch.n);
  const tileRot = (k) => rng(ch.n * 500 + k)() * 6 - 3;
  const typed = Math.max(0, Math.floor((T - b(4)) * FPS)), noteIn = MOTION.enter(P(T, b(4) - 0.15, 0.3));
  const noteSize = ch.note ? fit(ch.note, 960, 36, 0.6) : 36;
  const segW = (628 - (total - 1) * 10) / total;
  const numP = reduced ? 1 : MOTION.slam(P(T, b(0), 0.25));
  return (
    <div style={{ position: 'absolute', inset: 0, opacity: out }}>
      <Wall />
      <Board x={-30} y={300} w={770} h={660} />
      <Counter y={930} />
      <Ring x={60} y={1260} d={240} o={0.3} /><Ring x={1020} y={1180} d={220} o={0.3} />
      <div style={{ position: 'absolute', left: 200, top: 290, clipPath: `inset(0 0 ${(1 - numP) * 100}% 0)`, opacity: reduced ? P(T, b(0), 0.3) : 1 }}>
        <Chalk size={330} color="transparent" style={{ fontFamily: MONO, fontWeight: 700, WebkitTextStroke: `7px ${C.chalk}`, backgroundImage: 'repeating-linear-gradient(-55deg, rgba(241,236,224,.55) 0 3px, rgba(0,0,0,0) 3px 11px)', WebkitBackgroundClip: 'text', backgroundClip: 'text', transform: `scale(${1 + 0.05 * fl0})`, transformOrigin: '0 100%' }}>{String(ch.n)}</Chalk>
      </div>
      <Reveal p={reduced ? 1 : P(T, b(1), 0.5)} style={{ left: 70, top: 640, opacity: reduced ? P(T, b(1), 0.3) : 1 }}>
        <Chalk size={fit('ROUND', 520, 140, 0.72)} lh={0.98} style={{ textShadow: '0 0 2px #fff' }}>{'ROUND\n ' + word}</Chalk>
      </Reveal>
      <div style={{ position: 'absolute', left: 590, top: 740, width: 220, height: 220, borderRadius: 16, transform: `rotate(5deg) scale(${MOTION.pop(P(T, b(1.5), 0.4))})`,
        background: 'radial-gradient(ellipse at 40% 35%, #EEDDBA, #D4BC8E)', boxShadow: '0 10px 20px rgba(0,0,0,.5)' }}>
        <div style={{ position: 'absolute', left: 30, top: 30, width: 150, height: 150, borderRadius: '50%', border: '8px solid rgba(140,90,40,.35)', filter: 'blur(1px)' }} />
      </div>
      <div style={{ transform: `translateY(${(1 - MOTION.enter(P(T, b(0.5), 0.3))) * -260}px)` }}>
        <TornTag x={70} y={16} w={500} size={36}>{`CH ${String(ch.n).padStart(2, '0')}/${String(total).padStart(2, '0')}\n${ch.title}\n${ch.from} – ${ch.to}`}</TornTag>
      </div>
      {tiles.map((t, k) => {
        const p = P(T, b(2) + k * 0.03, 0.28), e = MOTION.enter(p), { h, age, at } = hlOf(k), rot = tileRot(k);
        const fl = h && age === 0 ? flare(T, at, 0.3) * (reduced ? 0.4 : 1) : 0;
        return (
          <React.Fragment key={k}>
            <Print i={ch.start + k} x={t.x} y={t.y - (1 - e) * 40} w={t.w} h={t.h} rot={rot * (1 - 0.7 * h)} op={clamp(p * 3, 0, 1)} z={h ? 3 : 1}
              tf={`scale(${lerp(1.3, 1, e) * (1 + 0.1 * h)})`} lift={0.2 + 0.8 * h} fl={fl} bright={1 + 0.25 * h} />
            {h > 0 && age === 0 && <MarkerCircle x={t.x - 18} y={t.y - 18} w={t.w + 36} h={t.h + 36} p={P(T, at, 0.2)} />}
            {fl > 0.02 && <FlashPop x={t.x + t.w * 0.75} y={t.y + t.h * 0.25} s={t.w * 2.2} a={fl} />}
          </React.Fragment>
        );
      })}
      {ch.note && (
        <div style={{ position: 'absolute', left: 0, top: 1576, width: W, height: 96, transform: `translateX(${(1 - noteIn) * -1100}px)`, display: 'flex', alignItems: 'center',
          background: 'linear-gradient(180deg, #F3EFE6, #E6E0D4)', boxShadow: '0 8px 18px rgba(0,0,0,.5)', paddingLeft: 60, boxSizing: 'border-box', zIndex: 4 }}>
          <div style={{ fontFamily: MONO, fontWeight: 500, fontSize: noteSize, letterSpacing: 2, color: C.ink, whiteSpace: 'nowrap' }}>{ch.note.slice(0, typed)}</div>
        </div>
      )}
      <div style={{ position: 'absolute', left: 0, top: 1690, width: W, height: 230, background: 'linear-gradient(180deg, #140B06, #060302)', boxShadow: '0 -6px 14px rgba(0,0,0,.5)' }} />
      <div style={{ position: 'absolute', left: 72, top: 1790, display: 'flex', gap: 10, opacity: P(T, b(3), 0.4) }}>
        {Array.from({ length: total }, (_, k) => {
          const fill = k < ch.n - 1 ? 1 : k === ch.n - 1 ? MOTION.enter(P(T, b(3), 2 * BEAT)) : 0;
          return (
            <div key={k} style={{ position: 'relative', width: segW, height: 22, border: `3px solid ${C.amber}`, boxSizing: 'border-box' }}>
              <div style={{ position: 'absolute', left: 0, top: 0, bottom: 0, width: `${fill * 100}%`, background: C.amber, boxShadow: `0 0 14px ${C.amber}` }} />
            </div>
          );
        })}
      </div>
      {zTiles.map((k, i) => {
        const c = b(zoomAt[i]), t = tiles[k];
        if (T < c || T > c + 3 * BEAT) return null;
        const z = MOTION.enter(P(T, c + 0.5 * BEAT, 0.5 * BEAT)) * (1 - Easing.easeInOutCubic(P(T, c + 2.5 * BEAT, 0.5 * BEAT)));
        const r = { x: lerp(t.x, 90, z), y: lerp(t.y, 430, z), w: lerp(t.w, 900, z), h: lerp(t.h, 1030, z) };
        const fl = (reduced ? 0.4 : 1) * Math.max(flare(T, c, 0.25), flare(T, c + 0.5 * BEAT, 0.3));
        return (
          <React.Fragment key={'z' + i}>
            <div style={{ position: 'absolute', inset: 0, background: 'rgba(12,5,2,.72)', opacity: z, zIndex: 5 }} />
            <FlashPop x={t.x + t.w / 2} y={t.y + t.h / 2} s={320} a={(reduced ? 0.4 : 1) * flare(T, c, 0.25)} />
            <Print i={ch.start + k} x={r.x} y={r.y} w={r.w} h={r.h} rot={lerp(tileRot(k), -2, z)} lift={z} fl={fl} z={6}
              kb={0.08 * z * (1 - P(T, c + BEAT, 2 * BEAT))} cap={fmtMin(toMin(ch.from) + span * ((k + 0.5) / tiles.length))} capSize={r.w * 0.075} capOp={P(T, c + BEAT, 0.3)} />
          </React.Fragment>
        );
      })}
      <div style={{ position: 'absolute', inset: 0, pointerEvents: 'none', opacity: (reduced ? 0.12 : 0.35) * fl0, zIndex: 9,
        background: 'radial-gradient(circle at 82% 12%, #FFFFFF, rgba(255,214,160,.5) 22%, rgba(255,180,100,0) 62%)' }} />
    </div>
  );
}

/* ── 3b · Wall of shame (Ch 2 card) — corkboard, random prints zoom ── */
function WallOfShame({ T, t0, t1, ch, total, reduced }) {
  const b = (n) => t0 + n * BEAT, out = 1 - P(T, t1 - 0.18, 0.18);
  const avail = ch.start + ch.count;
  const cnt = Math.min(30, avail >= 6 ? Math.floor(avail / 6) * 6 : avail), rows = Math.ceil(cnt / 6);
  const PX = 163, PY = 226, PW = 150, PH = 196, BX = 40, BY = 410, BW = 1000, BH = rows * PY + 70;
  const X0 = BX + (BW - (6 * PX - 13)) / 2, Y0 = BY + 44;
  const tiles = Array.from({ length: cnt }, (_, k) => {
    const r = rng(ch.n * 600 + k);
    return { x: X0 + (k % 6) * PX + (r() * 10 - 5), y: Y0 + Math.floor(k / 6) * PY + (r() * 10 - 5), rot: r() * 6 - 3, pin: ['#D6262B', '#2F6FD0', '#F2C230', '#2F9A55'][Math.floor(r() * 4)],
      id: k < ch.count ? ch.start + k : (k - ch.count) % Math.max(1, ch.start), tape: r() > 0.8 };
  });
  const zoomAt = [2, 4, 6], zTiles = zoomPicks(ch.n * 77 + 1, 3, Math.min(ch.count, cnt));
  const span = (toMin(ch.to) - toMin(ch.from) + 1440) % 1440;
  const signIn = MOTION.slam(P(T, b(0), 0.3)), env = beatEnv(T);
  const bulbs = Array.from({ length: 9 }, (_, k) => { const t = (k + 0.5) / 9, x = lerp(60, 1020, t), y = BY + 30 + 4 * 60 * t * (1 - t); return { x, y }; });
  return (
    <div style={{ position: 'absolute', inset: 0, opacity: out }}>
      <Wall />
      <div style={{ position: 'absolute', left: BX, top: BY, width: BW, height: BH, boxSizing: 'border-box', border: '18px solid #5A3418', borderRadius: 6, boxShadow: '0 20px 40px rgba(0,0,0,.6), inset 0 0 30px rgba(0,0,0,.45)',
        background: 'radial-gradient(rgba(60,30,10,.28) 1px, rgba(0,0,0,0) 1.6px) 0 0 / 7px 7px, radial-gradient(rgba(255,220,170,.2) 1px, rgba(0,0,0,0) 1.6px) 3px 4px / 9px 9px, linear-gradient(180deg, #B07A44, #946234)' }} />
      {tiles.map((t, k) => {
        const p = P(T, b(0.25) + k * 0.025, 0.25), e = MOTION.slam(p);
        return (
          <React.Fragment key={k}>
            <Print i={t.id} x={t.x} y={t.y} w={PW} h={PH} rot={t.rot + (1 - e) * 10} op={clamp(p * 4, 0, 1)} tf={`scale(${lerp(1.25, 1, e)})`} lift={0.15 + 0.6 * (1 - e)} bright={0.9} tape={t.tape ? -4 : 0} />
            {!t.tape && <div style={{ position: 'absolute', left: t.x + PW / 2 - 9, top: t.y - 6, width: 18, height: 18, borderRadius: '50%', opacity: e, zIndex: 2,
              background: `radial-gradient(circle at 35% 35%, #fff8, ${t.pin} 45%)`, boxShadow: '0 3px 4px rgba(0,0,0,.5)' }} />}
          </React.Fragment>
        );
      })}
      <svg viewBox={`0 0 ${W} ${H}`} style={{ position: 'absolute', inset: 0, width: W, height: H, zIndex: 3, pointerEvents: 'none' }}>
        <path d={`M40 ${BY + 20} Q540 ${BY + 140} 1040 ${BY + 20}`} fill="none" stroke="#1A0E08" strokeWidth="3" />
      </svg>
      {bulbs.map((bl, k) => (
        <div key={k} style={{ position: 'absolute', left: bl.x - 60, top: bl.y - 50, width: 120, height: 120, zIndex: 3, pointerEvents: 'none' }}>
          <div style={{ position: 'absolute', inset: 0, borderRadius: '50%', opacity: 0.75 + 0.25 * env, background: 'radial-gradient(circle, rgba(255,200,110,.75), rgba(255,170,70,0) 62%)' }} />
          <div style={{ position: 'absolute', left: 50, top: 46, width: 20, height: 28, borderRadius: '50% 50% 45% 45%', background: 'radial-gradient(circle at 50% 60%, #FFF6D8, #FFC260)' }} />
        </div>
      ))}
      <div style={{ position: 'absolute', left: 250, top: 70, width: 580, height: 300, zIndex: 4, transform: `translateY(${(1 - signIn) * -420}px) rotate(-1.5deg)`,
        clipPath: 'polygon(0 4%, 6% 0, 40% 2%, 72% 0, 100% 3%, 98% 40%, 100% 78%, 97% 100%, 60% 97%, 30% 100%, 2% 97%, 0 60%)',
        background: 'radial-gradient(ellipse at 40% 30%, #CDA373, #A97C4C)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
        <Marker size={96} lh={1} color="#1E1611" style={{ textAlign: 'center' }}>{'THE WALL\nOF SHAME'}</Marker>
      </div>
      <div style={{ position: 'absolute', left: 48, top: Math.min(1650, BY + BH + 30), opacity: P(T, b(1), 0.3), zIndex: 4 }}>
        <Slip rot={-1.5} size={34}>{`CH ${String(ch.n).padStart(2, '0')}/${String(total).padStart(2, '0')} · ${ch.title}\n${ch.from} – ${ch.to}`}</Slip>
      </div>
      {zTiles.map((k, i) => {
        const c = b(zoomAt[i]), t = tiles[k];
        if (T < c || T > c + 2 * BEAT) return null;
        const z = MOTION.enter(P(T, c + 0.5 * BEAT, 0.5 * BEAT)) * (1 - Easing.easeInOutCubic(P(T, c + 1.5 * BEAT, 0.5 * BEAT)));
        const r = { x: lerp(t.x, 90, z), y: lerp(t.y, 430, z), w: lerp(PW, 900, z), h: lerp(PH, 1030, z) };
        const fl = (reduced ? 0.4 : 1) * Math.max(flare(T, c, 0.25), flare(T, c + 0.5 * BEAT, 0.3));
        const cx = t.x + PW / 2, cy = t.y + PH / 2, R = 150, side = cx > 540 ? -1 : 1, mark = 1 - P(T, c + 0.5 * BEAT, 0.25);
        const v = cy < 900 ? -1 : 1, sx = cx + side * 260, sy = cy - v * 300, ex = cx + side * (R * 0.75), ey = cy - v * R * 0.72;
        const ap = P(T, c, 0.25);
        return (
          <React.Fragment key={'z' + i}>
            <div style={{ position: 'absolute', inset: 0, background: 'rgba(12,5,2,.72)', opacity: z, zIndex: 5 }} />
            <MarkerCircle x={cx - R} y={cy - R} w={2 * R} h={2 * R} p={ap} color={C.neon} sw={7} op={mark} neon />
            <svg viewBox={`0 0 ${W} ${H}`} style={{ position: 'absolute', inset: 0, width: W, height: H, zIndex: 8, opacity: mark, overflow: 'visible', filter: `drop-shadow(0 0 6px ${C.neon}) drop-shadow(0 0 16px ${C.neon})` }}>
              <path d={`M${sx} ${sy} Q${sx + side * 30} ${ey + 20 * v} ${ex} ${ey}`} fill="none" stroke={C.neon} strokeWidth="7" strokeLinecap="round" pathLength="1" strokeDasharray="1" strokeDashoffset={1 - ap} />
              {ap >= 1 && <path d={`M${ex + side * 40} ${ey - 6 * v} L${ex} ${ey} L${ex + side * 18} ${ey - 40 * v}`} fill="none" stroke={C.neon} strokeWidth="7" strokeLinecap="round" strokeLinejoin="round" />}
            </svg>
            <FlashPop x={cx} y={cy} s={320} a={(reduced ? 0.4 : 1) * flare(T, c, 0.25)} />
            <Print i={t.id} x={r.x} y={r.y} w={r.w} h={r.h} rot={lerp(t.rot, -2, z)} lift={z} fl={fl} z={9}
              kb={0.06 * z} cap={fmtMin(toMin(ch.from) + span * ((k + 0.5) / Math.min(ch.count, cnt)))} capSize={r.w * 0.075} capOp={P(T, c + BEAT, 0.25)} />
          </React.Fragment>
        );
      })}
    </div>
  );
}

/* ── 4a · Split — torn diagonal: before → after ───────────────────── */
function TimeTag({ x, y, rot, p, children }) {
  return (
    <div style={{ position: 'absolute', left: x, top: y, transform: `rotate(${rot}deg) scale(${lerp(1.4, 1, MOTION.slam(p))})`, opacity: clamp(p * 4, 0, 1), zIndex: 6,
      clipPath: 'polygon(0 6%, 8% 0, 40% 4%, 70% 0, 100% 5%, 97% 50%, 100% 96%, 60% 100%, 30% 96%, 3% 100%, 0 50%)',
      background: 'linear-gradient(160deg, #FBF9F4, #E7E2D7)', padding: '26px 36px', fontFamily: MONO, fontWeight: 500, fontSize: 72, letterSpacing: 2, color: C.ink, boxShadow: '0 8px 14px rgba(0,0,0,.5)' }}>{children}</div>
  );
}
function Split({ T, t0, t1, ch, reduced }) {
  const b = (n) => t0 + n * BEAT;
  const ids = ch.split.pick.map(ch.pick).slice(0, 2), out = 1 - P(T, t1 - 0.18, 0.18);
  const span = (toMin(ch.to) - toMin(ch.from) + 1440) % 1440;
  const times = ch.split.pick.slice(0, 2).map((f) => fmtMin(toMin(ch.from) + span * f));
  const tear = reduced ? P(T, b(2), 0.3) : MOTION.enter(P(T, b(2), 0.45));
  const EDGE = [[0, 1500], [80, 1470], [150, 1490], [240, 1440], [330, 1452], [420, 1400], [520, 1398], [610, 1350], [700, 1352], [790, 1300], [880, 1290], [960, 1240], [1030, 1236], [1080, 1200]];
  const poly = (dy) => EDGE.map(([x, y]) => `${x}px ${y + dy}px`).join(', ');
  const lower = `polygon(${poly(0)}, 1080px 1920px, 0 1920px)`, rim = `polygon(${poly(-16)}, 1080px 1920px, 0 1920px)`;
  const fl = (i) => (reduced ? 0.5 : 1) * Math.max(flare(T, b(2 + i), 0.3), flare(T, b(5 + i), 0.3));
  const in0 = MOTION.enter(P(T, b(0), 0.45)), in1 = MOTION.enter(P(T, b(2.5), 0.45));
  const arrow = P(T, b(3), BEAT);
  return (
    <div style={{ position: 'absolute', inset: 0, opacity: out }}>
      <Table />
      <Photo i={ids[0]} blur={18} bright={0.55} style={{ left: -60, top: -60, width: W + 120, height: 1100 }} />
      <div style={{ position: 'absolute', left: 0, top: 0, width: W, height: 1100, background: 'linear-gradient(180deg, rgba(60,10,6,.35), rgba(30,12,4,0) 70%)' }} />
      <div style={{ position: 'absolute', inset: 0, transform: `translateY(${(1 - tear) * 900}px)` }}>
        <div style={{ position: 'absolute', inset: 0, clipPath: rim, background: '#F4F0E6', filter: 'drop-shadow(0 -6px 10px rgba(0,0,0,.5))' }} />
        <div style={{ position: 'absolute', inset: 0, clipPath: lower }}>
          <Photo i={ids[1] ?? ids[0]} blur={16} bright={0.7} style={{ left: -60, top: 1100, width: W + 120, height: 900 }} />
          <div style={{ position: 'absolute', left: 0, top: 1150, width: W, height: 770, background: 'radial-gradient(ellipse 60% 40% at 55% 20%, rgba(255,200,90,.55), rgba(255,170,60,0)), linear-gradient(180deg, rgba(120,70,10,.25), rgba(30,12,2,.5))' }} />
        </div>
      </div>
      <Print i={ids[0]} x={80} y={200 - (1 - in0) * 900} w={880} h={760} rot={-3} fl={fl(0)} lift={0.5 + 0.4 * fl(0)} tf={`scale(${1 + 0.03 * fl(0)})`} tape={-2} z={3}
        kb={0.12 * (1 - P(T, t0, t1 - t0))} />
      <FlashPop x={720} y={380} s={420} a={fl(0) * 0.9} />
      <TimeTag x={100} y={890} rot={-6} p={P(T, b(1), 0.28)}>{times[0]}</TimeTag>
      {ids[1] != null && T >= b(2.5) && (
        <React.Fragment>
          <Print i={ids[1]} x={70} y={1180 + (1 - in1) * 900} w={690} h={600} rot={-2} fl={fl(1)} lift={0.5 + 0.4 * fl(1)} tf={`scale(${1 + 0.03 * fl(1)})`} z={3}
            kb={0.12 * (1 - P(T, b(2.5), t1 - b(2.5)))} />
          <div style={{ position: 'absolute', left: 20, top: 1700, width: 220, height: 64, transform: 'rotate(-34deg)', background: 'rgba(236,224,196,.8)', zIndex: 4, opacity: in1 }} />
          <div style={{ position: 'absolute', left: 710, top: 1420, width: 64, height: 200, transform: 'rotate(4deg)', background: 'rgba(236,224,196,.75)', zIndex: 4, opacity: in1 }} />
          <FlashPop x={560} y={1330} s={400} a={fl(1) * 0.9} />
        </React.Fragment>
      )}
      <svg viewBox="0 0 160 340" style={{ position: 'absolute', left: 520, top: 880, width: 160, height: 340, overflow: 'visible', zIndex: 5 }}>
        <path d="M60 10 C70 110 90 210 80 320 M40 270 L80 322 L120 262" fill="none" stroke="#111" strokeWidth="9" strokeLinecap="round" strokeLinejoin="round" pathLength="1" strokeDasharray="1" strokeDashoffset={1 - arrow} />
        <path d="M74 14 C82 120 98 210 86 314" fill="none" stroke="#111" strokeWidth="4" strokeLinecap="round" pathLength="1" strokeDasharray="1" strokeDashoffset={1 - arrow} />
      </svg>
      <div style={{ position: 'absolute', left: 700, top: 1080, width: 90, height: 90, zIndex: 6, background: C.red, transform: `rotate(-10deg) scale(${MOTION.pop(P(T, b(4), 0.3))})`,
        clipPath: 'polygon(50% 0,61% 35%,98% 35%,68% 57%,79% 91%,50% 70%,21% 91%,32% 57%,2% 35%,39% 35%)' }} />
      {ids[1] != null && <TimeTag x={760} y={1060} rot={5} p={P(T, b(4), 0.28)}>{times[1]}</TimeTag>}
    </div>
  );
}

/* ── 4b · Burst — prints slapped on the table, one per beat ───────── */
const BURST = [[70, 180, 560, 600, -5], [450, 460, 560, 600, 4], [60, 800, 560, 600, -2.5], [380, 1060, 500, 540, 3.5]];
function Burst({ T, t0, t1, ch, reduced }) {
  const b = (n) => t0 + n * BEAT;
  const ids = ch.burst.pick.map(ch.pick).slice(0, 4), out = 1 - P(T, t1 - 0.18, 0.18);
  const span = (toMin(ch.to) - toMin(ch.from) + 1440) % 1440;
  const flSum = ids.reduce((a, _, i) => a + flare(T, b(1 + i), 0.35) + flare(T, b(5 + i), 0.35), 0);
  return (
    <div style={{ position: 'absolute', inset: 0, opacity: out }}>
      <Table>
        <Ring x={1000} y={960} d={260} /><Ring x={90} y={1600} d={220} o={0.35} /><Ring x={220} y={1790} d={240} o={0.3} />
        <div style={{ position: 'absolute', left: 160, top: 1150, width: 390, height: 390, borderRadius: '50%', background: 'radial-gradient(circle at 42% 38%, #EEDFBF, #D2BC92)', boxShadow: '0 8px 18px rgba(0,0,0,.45)' }}>
          <div style={{ position: 'absolute', inset: 22, borderRadius: '50%', border: '6px solid rgba(110,80,40,.45)' }} />
          <div style={{ position: 'absolute', left: 120, top: 150, width: 170, height: 120, borderRadius: '50%', background: 'radial-gradient(ellipse, rgba(150,100,40,.35), rgba(150,100,40,0) 70%)' }} />
        </div>
        
      </Table>
      <div style={{ position: 'absolute', left: 0, top: 0, width: W, height: 640, background: WALL_BG, boxShadow: '0 10px 30px rgba(0,0,0,.7)' }}>
        <div style={{ position: 'absolute', inset: 0, background: 'radial-gradient(ellipse 60% 70% at 18% 20%, rgba(255,178,80,.55), rgba(255,178,80,0))' }} />
        <div style={{ position: 'absolute', inset: 0, background: 'radial-gradient(ellipse 40% 60% at 90% 30%, rgba(255,60,40,.25), rgba(255,60,40,0))' }} />
        <div style={{ position: 'absolute', left: 0, bottom: 0, width: W, height: 26, background: 'linear-gradient(180deg, #6A3A1C, #2A1408)' }} />
      </div>
      <FlashPop x={600} y={640} s={760} a={0.45 + 0.35 * Math.min(1, flSum) * (reduced ? 0.4 : 1)} />
      {ids.map((id, i) => {
        const [x, y, w, h, rot] = BURST[i], at = b(1 + i), p = P(T, at, 0.28);
        if (T < at) return null;
        const re = b(5 + i), e = MOTION.slam(p);
        const fl = (reduced ? 0.5 : 1) * Math.max(flare(T, at, 0.3), flare(T, re, 0.35));
        const fwd = T >= re && T < re + BEAT ? 1 - P(T, re + 0.6 * BEAT, 0.4 * BEAT) : 0;
        const cap = fmtMin(toMin(ch.from) + span * ch.burst.pick[i]);
        return (
          <React.Fragment key={i}>
            <Print i={id} x={x} y={y} w={w} h={h} rot={rot + (1 - e) * (i % 2 ? 9 : -9)} fl={fl} lift={Math.max(1 - e, fwd)} z={fwd > 0 ? 10 : i + 1}
              tf={`scale(${lerp(1.35, 1, e) * (1 + 0.06 * fwd)})`} op={clamp(p * 4, 0, 1)} kb={0.1 * (1 - P(T, at, t1 - at))} cap={cap} capSize={48} capColor="#2B2233" />
            <FlashPop x={x + w * 0.72} y={y + h * 0.28} s={420} a={fl * 0.9} />
          </React.Fragment>
        );
      })}
      <div style={{ position: 'absolute', left: 48, top: 1760, opacity: P(T, b(1), 0.3), zIndex: 12 }}><Slip rot={1}>{ch.burst.label}</Slip></div>
    </div>
  );
}

/* ── 5b · Timeline — prints along the bar counter ─────────────────── */
function Timeline({ T, t0, t1, ch, reduced }) {
  const b = (n) => t0 + n * BEAT;
  const times = ch.timeline.slice(0, Math.min(8, ch.count)), m = times.length;
  const PW = 460, PH = 540, STEP = 540, X0 = 90, PY = 520, out = 1 - P(T, t1 - 0.18, 0.18);
  const cx = (i) => X0 + i * STEP + PW / 2;
  const minS = Math.min(0, W - 90 - (X0 + (m - 1) * STEP + PW));
  const tgt = (j) => (j < 0 ? 0 : clamp(540 - cx(Math.min(j, m - 1)), minS, 0));
  const j = Math.floor((T - b(2)) / BEAT), cur = j < 0 ? -1 : Math.min(j, m - 1);
  const sx = j < 0 ? 0 : lerp(tgt(j - 1), tgt(j), Easing.easeInOutCubic(P(T, b(2 + j), 0.35)));
  const mask = 'linear-gradient(to right, transparent 0, #000 70px, #000 1010px, transparent 1080px)';
  const tSize = fit(ch.title, 760, 130, 0.72);
  return (
    <div style={{ position: 'absolute', inset: 0, opacity: out }}>
      <Wall />
      <div style={{ position: 'absolute', inset: 0, WebkitMaskImage: mask, maskImage: mask }}>
        <div style={{ position: 'absolute', inset: 0, transform: `translateX(${sx}px)` }}>
          {times.map((tm, i) => {
            const p = MOTION.enter(P(T, b(1) + i * 0.06, 0.4)), on = i === cur;
            const hp = on ? (reduced ? P(T, b(2 + j), 0.15) : 1) : 0;
            const fl = hp * (reduced ? 0.4 : 1) * flare(T, b(2 + j), 0.3);
            const x = X0 + i * STEP, rot = rng(i * 41 + 7)() * 6 - 3;
            return (
              <div key={i} style={{ position: 'absolute', inset: 0, opacity: p, transform: `translateX(${(1 - p) * 140}px)` }}>
                <Print i={ch.pick(i / m)} x={x} y={PY - 30 * hp} w={PW} h={PH} rot={rot * (1 - 0.6 * hp)} lift={0.25 + 0.6 * hp} fl={fl}
                  bright={0.72 + 0.28 * hp} tf={`scale(${1 + 0.04 * hp})`} kb={0.08 * (1 - P(T, t0, t1 - t0))} />
                <FlashPop x={x + PW * 0.7} y={PY + 120} s={380} a={fl} />
                <div style={{ position: 'absolute', left: x, top: 1180, width: PW, display: 'flex', justifyContent: 'center' }}>
                  <Chalk size={72} color={hp > 0.5 ? C.chalkY : C.chalk} op={0.6 + 0.4 * hp}>{tm}</Chalk>
                </div>
                {on && <MarkerCircle x={x + PW / 2 - 150} y={1160} w={300} h={120} p={reduced ? hp : P(T, b(2 + j), 0.2)} color={C.chalkY} sw={5} />}
              </div>
            );
          })}
        </div>
      </div>
      <Reveal p={reduced ? 1 : P(T, b(0), 0.5)} style={{ left: 72, top: 150, opacity: reduced ? P(T, b(0), 0.3) : 1 }}>
        <Chalk size={tSize}>{ch.title}</Chalk>
      </Reveal>
    </div>
  );
}

/* ── 6b · Peak — "Whoops": the best shots slapped down and doodled on ─ */
const WH = [[120, 430, 430, 470, -5], [560, 490, 430, 470, 4], [80, 890, 430, 470, -2.5], [520, 950, 430, 470, 3], [130, 1330, 410, 450, -4], [570, 1210, 380, 420, 5]];
const DOODLE = {
  star: 'M50 5 L61 39 L97 39 L68 60 L79 95 L50 74 L21 95 L32 60 L3 39 L39 39 Z',
  crown: 'M5 85 L12 25 L33 55 L50 12 L67 55 L88 25 L95 85 Z',
  arrow: 'M8 75 Q45 15 92 32 M70 14 L92 32 L70 50',
  lines: 'M10 60 L42 22 M30 72 L62 34 M50 84 L82 46',
  hook: 'M30 90 Q80 70 60 20 M44 30 L60 18 L72 34',
};
/* per print: [shape, x, y (fractions of print box), size (fraction of w), colour, filled sticker?] */
const WH_DOODLES = [
  [['star', 0.1, 0.1, 0.13, '#fff'], ['star', 0.72, 0.1, 0.13, '#fff'], ['hook', 0.7, 0.55, 0.14, '#fff'], ['star', 0.5, 0.88, 0.1, '#2B2233']],
  [['crown', 0.68, 0.08, 0.2, '#fff'], ['lines', 0.1, 0.06, 0.14, '#fff']],
  [['lines', 0.08, 0.08, 0.18, '#fff'], ['smiley', 0.08, 0.82, 0.13, C.red, true]],
  [['star', 0.1, 0.86, 0.11, '#2B2233'], ['star', 0.72, 0.08, 0.12, '#fff']],
  [['blob', 0.66, 0.84, 0.18, '#E04AA0', true]],
  [['arrow', 0.34, 0.83, 0.26, '#2B2233'], ['crown', 0.74, 0.84, 0.13, '#F2C230', true], ['lines', 0.68, 0.06, 0.14, '#fff']],
];
function Doodle({ shape, x, y, s, col, filled, p }) {
  if (p <= 0) return null;
  if (shape === 'smiley') return (
    <svg viewBox="0 0 100 100" style={{ position: 'absolute', left: x, top: y, width: s, height: s, transform: `scale(${MOTION.pop(p)})`, filter: 'drop-shadow(0 2px 2px rgba(0,0,0,.35))' }}>
      <circle cx="50" cy="50" r="46" fill="#fff" /><circle cx="50" cy="50" r="40" fill={col} />
      <circle cx="36" cy="40" r="5" fill="#2B1A12" /><circle cx="64" cy="40" r="5" fill="#2B1A12" /><path d="M30 58 Q50 78 70 58" fill="none" stroke="#2B1A12" strokeWidth="6" strokeLinecap="round" />
    </svg>
  );
  if (shape === 'blob') return (
    <svg viewBox="0 0 120 80" style={{ position: 'absolute', left: x, top: y, width: s, height: s * 0.66, transform: `scale(${MOTION.pop(p)}) rotate(-8deg)`, filter: 'drop-shadow(0 2px 2px rgba(0,0,0,.35))' }}>
      <path d="M10 40 C10 10 50 4 70 16 C90 6 116 20 108 44 C102 70 60 76 40 66 C20 74 10 60 10 40 Z" fill="#fff" />
      <path d="M18 40 C18 16 50 12 68 22 C86 14 106 24 100 44 C94 64 60 68 42 60 C24 66 18 56 18 40 Z" fill={col} />
      <path d="M60 30 C70 34 80 30 88 36" fill="none" stroke="#F2C230" strokeWidth="7" strokeLinecap="round" />
    </svg>
  );
  if (filled) return (
    <svg viewBox="0 0 100 100" style={{ position: 'absolute', left: x, top: y, width: s, height: s, transform: `scale(${MOTION.pop(p)})`, filter: 'drop-shadow(0 2px 2px rgba(0,0,0,.35))' }}>
      <path d={DOODLE[shape]} fill={col} stroke="#2B2233" strokeWidth="5" strokeLinejoin="round" />
    </svg>
  );
  return (
    <svg viewBox="0 0 100 100" style={{ position: 'absolute', left: x, top: y, width: s, height: s, overflow: 'visible' }}>
      <path d={DOODLE[shape]} fill="none" stroke={col} strokeWidth="6" strokeLinecap="round" strokeLinejoin="round" pathLength="1" strokeDasharray="1" strokeDashoffset={1 - p} />
    </svg>
  );
}
function Peak({ T, t0, t1, ch, reduced }) {
  const b = (n) => t0 + n * BEAT;
  const ids = ch.peak.pick.map(ch.pick).slice(0, 6), n = ids.length;
  const out = 1 - P(T, t1 - 0.18, 0.18), tSize = fit(ch.title, 640, 200, 0.7);
  const flSum = ids.reduce((a, _, i) => a + flare(T, b(2 + i), 0.3), flare(T, b(0), 0.3) + flare(T, b(7), 0.3));
  return (
    <div style={{ position: 'absolute', inset: 0, opacity: out }}>
      <Table>
        <div style={{ position: 'absolute', left: 40, top: 860, width: 250, height: 330, borderRadius: 18, transform: 'rotate(-12deg)', background: 'linear-gradient(160deg, #E8C26E, #C99A44)', boxShadow: '0 8px 16px rgba(0,0,0,.45)' }}>
          <div style={{ position: 'absolute', inset: 16, borderRadius: 12, border: '4px solid rgba(110,70,20,.35)' }} />
        </div>
        <div style={{ position: 'absolute', left: -40, top: 1180, width: 230, height: 300, borderRadius: 18, transform: 'rotate(-8deg)', background: '#3E5B3A', boxShadow: '0 8px 16px rgba(0,0,0,.45)' }}>
          <div style={{ position: 'absolute', inset: 18, borderRadius: 12, border: '5px solid #D8C79A' }} />
        </div>
        <div style={{ position: 'absolute', left: 870, top: 900, width: 230, height: 470, transform: 'rotate(14deg)', background: 'repeating-linear-gradient(180deg, rgba(0,0,0,0) 0 26px, rgba(60,50,40,.16) 26px 29px), #F3EFE6', boxShadow: '0 8px 16px rgba(0,0,0,.4)' }} />
        <div style={{ position: 'absolute', left: 930, top: 1330, width: 300, height: 18, borderRadius: 9, transform: 'rotate(55deg)', transformOrigin: '0 50%', background: 'linear-gradient(180deg, #3A3A44, #15151A)', boxShadow: '0 4px 8px rgba(0,0,0,.5)' }} />
        <div style={{ position: 'absolute', left: 900, top: 1580, width: 300, height: 300, borderRadius: 22, transform: 'rotate(12deg)', background: '#3E5B3A', boxShadow: '0 8px 16px rgba(0,0,0,.45)' }}>
          <div style={{ position: 'absolute', inset: 40, borderRadius: '50%', background: '#D8C79A' }} />
        </div>
        
      </Table>
      <FlashPop x={90} y={140} s={560} a={0.55 + 0.35 * Math.min(1, flSum) * (reduced ? 0.4 : 1)} />
      {ids.map((id, i) => {
        const [x, y, w, h, rot] = WH[i], at = b(0.25 * i), p = P(T, at, 0.28), e = MOTION.slam(p);
        if (T < at) return null;
        const fl = (reduced ? 0.5 : 1) * Math.max(flare(T, b(2 + i), 0.3), flare(T, b(7), 0.3), 0.6 * flare(T, at, 0.25));
        const dp = reduced ? P(T, b(2 + i), 0.3) : P(T, b(2 + i), 0.35);
        return (
          <React.Fragment key={i}>
            <div style={{ position: 'absolute', inset: 0, zIndex: i + 1 }}>
              <Print i={id} x={x} y={y} w={w} h={h} rot={rot + (1 - e) * (i % 2 ? 10 : -10)} fl={fl} lift={Math.max(1 - e, 0.25 + 0.5 * flare(T, b(2 + i), 0.3))}
                tf={`scale(${lerp(1.35, 1, e) * (1 + 0.03 * flare(T, b(2 + i), 0.3))})`} op={clamp(p * 4, 0, 1)} kb={0.12 * (1 - P(T, t0, t1 - t0))} />
              <div style={{ position: 'absolute', left: x, top: y, width: w, height: h, transform: `rotate(${rot}deg)`, opacity: e }}>
                {(WH_DOODLES[i] || []).map(([shape, fx, fy, fs, col, filled], k) => <Doodle key={k} shape={shape} x={fx * w} y={fy * h} s={fs * w * (filled ? 1.5 : 1)} col={col} filled={filled} p={clamp(dp * 1.6 - k * 0.3, 0, 1)} />)}
              </div>
            </div>
            <FlashPop x={x + w * 0.7} y={y + h * 0.28} s={400} a={fl * 0.8} />
          </React.Fragment>
        );
      })}
      <Reveal p={reduced ? 1 : P(T, b(0), 0.5)} style={{ left: 0, top: 150, width: 1000, display: 'flex', justifyContent: 'center', opacity: reduced ? P(T, b(0), 0.3) : 1, zIndex: 20 }}>
        <Marker size={tSize} color={C.chalk} lh={1} style={{ textShadow: '0 4px 14px rgba(0,0,0,.6)' }}>{ch.title}</Marker>
      </Reveal>
      <svg viewBox="0 0 700 30" style={{ position: 'absolute', left: 160, top: 150 + tSize * 1.05, width: 680, height: 30, zIndex: 20, overflow: 'visible' }}>
        <path d="M5 18 Q350 4 695 14" fill="none" stroke={C.chalk} strokeWidth="9" strokeLinecap="round" pathLength="1" strokeDasharray="1" strokeDashoffset={1 - MOTION.enter(P(T, b(0.5), 0.4))} />
      </svg>
      <div style={{ position: 'absolute', left: 300, top: 1770, opacity: P(T, b(1), 0.4), zIndex: 20 }}>
        <Slip rot={-1}>{ch.peak.label}</Slip>
      </div>
    </div>
  );
}

/* ── 7 · Note — the owner's words printed on the check ────────────── */
function NoteMoment({ T, t0, t1, chs, reduced }) {
  const b = (n) => t0 + n * BEAT;
  const nm = DATA.noteMoment, lines = nm.lines.slice(0, 5), out = 1 - P(T, t1 - 0.25, 0.25);
  const head = nm.tag.split(' · ');
  const size = fit(longest(lines), 430, 64, 0.68), lh = size * 1.32;
  const RX = 270, RW = 540, RY = 930;
  const bodyTop = 70 + head.length * 62 + 44;
  const RH = bodyTop + lines.length * lh + 40 + 130;
  const ci = nm.circle ?? Math.max(0, lines.length - 2);
  const slide = MOTION.enter(P(T, t0, 0.35));
  const sigAt = b(1 + lines.length * 2);
  return (
    <div style={{ position: 'absolute', inset: 0, opacity: out }}>
      <Wall />
      <div style={{ position: 'absolute', left: 30, top: 120, width: 520, height: 380, transform: 'rotate(-1.2deg)', boxShadow: '0 10px 22px rgba(0,0,0,.55)' }}>
        <Photo i={chs[1].pick(0.5)} bright={0.85} style={{ inset: 0 }} />
        <div style={{ position: 'absolute', left: 180, top: -20, width: 180, height: 44, transform: 'rotate(-3deg)', background: 'rgba(236,224,196,.8)' }} />
      </div>
      
      <div style={{ position: 'absolute', left: 840, top: 1520, width: 380, height: 440, transform: 'rotate(-14deg)', background: 'repeating-linear-gradient(45deg, rgba(0,0,0,.03) 0 2px, rgba(0,0,0,0) 2px 7px), #F4F1EA', boxShadow: '0 8px 16px rgba(0,0,0,.45)' }} />
      <div style={{ position: 'absolute', left: 110, top: 1500, width: 560, height: 22, borderRadius: 11, transform: 'rotate(62deg)', transformOrigin: '0 50%', zIndex: 3,
        background: 'linear-gradient(180deg, rgba(240,245,250,.85), rgba(170,180,190,.7))', boxShadow: '0 6px 10px rgba(0,0,0,.45)' }}>
        <div style={{ position: 'absolute', left: 0, top: -2, width: 150, height: 26, borderRadius: 10, background: '#2848A8' }} />
      </div>
      <div style={{ position: 'absolute', left: RX, top: RY, width: RW, height: RH, transform: `translateY(${(1 - slide) * 900}px) rotate(-0.8deg)`, zIndex: 2,
        background: 'linear-gradient(180deg, #FAF8F2, #EEE9DE)', boxShadow: '0 16px 34px rgba(0,0,0,.55)' }}>
        {head.map((h, k) => (
          <div key={k} style={{ position: 'absolute', left: 0, top: 70 + k * 62, width: RW, textAlign: 'center', fontFamily: MONO, fontWeight: 600, fontSize: 52, letterSpacing: 4, color: C.ink, opacity: P(T, b(0.5), 0.2) }}>{h}</div>
        ))}
        <div style={{ position: 'absolute', left: 50, right: 50, top: bodyTop - 18, borderTop: '3px dashed rgba(42,36,32,.5)', opacity: P(T, b(0.5), 0.2) }} />
        {lines.map((l, i) => {
          const at = b(1 + i * 2), chars = reduced ? (T >= at ? l.length : 0) : Math.max(0, Math.floor((T - at) * FPS * 2));
          return (
            <div key={i} style={{ position: 'absolute', left: 50, top: bodyTop + i * lh, fontFamily: MONO, fontWeight: 700, fontSize: size, letterSpacing: 2, color: C.ink, whiteSpace: 'pre',
              opacity: reduced ? P(T, at, 0.3) : 1 }}>{l.slice(0, chars)}</div>
          );
        })}
        {lines[ci] && <MarkerCircle x={22} y={bodyTop + ci * lh - size * 0.32} w={lines[ci].length * size * 0.7 + 70} h={size * 1.95}
          p={reduced ? P(T, b(2 + ci * 2), 0.3) : P(T, b(2 + ci * 2), 0.3)} sw={6} />}
        <div style={{ position: 'absolute', left: 50, right: 50, top: bodyTop + lines.length * lh + 16, borderTop: '4px dotted rgba(42,36,32,.55)', opacity: P(T, b(0.5), 0.2) }} />
        <Reveal p={reduced ? 1 : P(T, sigAt, 0.4)} style={{ left: 0, top: bodyTop + lines.length * lh + 50, width: RW, display: 'flex', justifyContent: 'center', opacity: reduced ? P(T, sigAt, 0.4) : 1 }}>
          <Marker size={58} color={C.red}>— {DATA.firstName}</Marker>
        </Reveal>
      </div>
    </div>
  );
}

/* ── 8 · Finale — photos land into a balloon collage, cheers ──────── */
const BB = { x: 240, y: 300, s: 3 };
let _cells = null;
function balloonCells() {
  if (_cells) return _cells;
  const ctx = document.createElement('canvas').getContext('2d');
  const paths = [ENV, NECK, BASKET].map((d) => new Path2D(d));
  const inside = (x, y) => paths.some((p) => ctx.isPointInPath(p, (x - BB.x) / BB.s, (y - BB.y) / BB.s));
  const step = 150, cs = 140, w = 200 * BB.s, cols = Math.floor((w + 4) / step), off = (w - (cols * step - 4)) / 2, out = [];
  for (let y = BB.y; y + cs <= BB.y + 300 * BB.s; y += step) for (let x = BB.x + off; x + cs <= BB.x + w; x += step) {
    const corners = [[x + 30, y + 30], [x + cs - 30, y + 30], [x + 30, y + cs - 30], [x + cs - 30, y + cs - 30]].filter(([a, b]) => inside(a, b)).length;
    if (inside(x + cs / 2, y + cs / 2) && corners >= 2) out.push({ x, y });
  }
  _cells = out;
  return _cells;
}
let _order = null;
function cellOrder(n) {
  if (_order && _order.length === n) return _order;
  const r = rng(424242), idx = Array.from({ length: n }, (_, k) => k);
  for (let k = n - 1; k > 0; k--) { const j = Math.floor(r() * (k + 1)); [idx[k], idx[j]] = [idx[j], idx[k]]; }
  _order = new Array(n); idx.forEach((cell, rank) => { _order[cell] = rank; });
  return _order;
}
function Collage({ T, F, E, N, reduced }) {
  const cells = balloonCells(), n = cells.length, order = cellOrder(n);
  const gl = flare(T, F + 8 * BEAT, 0.5), outP = P(T, E, 1.5 * BEAT);
  const draw = MOTION.enter(P(T, F + 6 * BEAT, 2 * BEAT));
  let beat = 0;
  if (T >= F + 8 * BEAT) { const bt = F + Math.floor((T - F) / BEAT) * BEAT; beat = flare(T, bt, 0.12); }
  const sc = lerp(1, 0.85, outP) * (1 + (reduced ? 0.015 : 0.03) * beat);
  const g = (T >= F + 8 * BEAT ? 1.3 : 0.9) + (reduced ? 0.3 : 0.9) * gl;
  return (
    <div style={{ position: 'absolute', inset: 0, opacity: 1 - outP, transformOrigin: '540px 750px', transform: `scale(${sc})` }}>
      {cells.map((c, k) => {
        const appear = F + (0.5 + 5.5 * order[k] / n) * BEAT;
        if (T < appear) return null;
        const r = rng(k * 31 + 5), rotF = r() * 12 - 6, rot0 = rotF + (r() > 0.5 ? 28 : -28);
        const e = MOTION.slam(P(T, appear, 0.22)), fl = flare(T, appear, 0.25) * (reduced ? 0.4 : 1);
        return (
          <div key={k} style={{ position: 'absolute', left: c.x - 12, top: c.y - 16, width: 164, height: 182, background: PRINT_BG, zIndex: order[k],
            transform: `rotate(${lerp(rot0, rotF, e)}deg) scale(${lerp(1.5, 1, e)})`, boxShadow: `0 ${3 + 14 * (1 - e)}px ${6 + 20 * (1 - e)}px rgba(0,0,0,.55)` }}>
            <Photo i={Math.floor((k * N) / n) % N} bright={1 + 0.5 * gl + 0.5 * fl + (T > F + 8 * BEAT ? 0.1 : 0)} style={{ left: 9, top: 9, width: 146, height: 140 }} />
          </div>
        );
      })}
      <svg viewBox="0 0 200 300" style={{ position: 'absolute', left: BB.x, top: BB.y, width: 200 * BB.s, height: 300 * BB.s, overflow: 'visible', zIndex: 400 }}>
        <defs>
          <filter id="lrOutline" x="-30%" y="-30%" width="160%" height="160%">
            <feGaussianBlur in="SourceGraphic" stdDeviation={1.4 * g} result="a" />
            <feGaussianBlur in="SourceGraphic" stdDeviation={4.2 * g} result="b" />
            <feMerge><feMergeNode in="b" /><feMergeNode in="a" /><feMergeNode in="SourceGraphic" /></feMerge>
          </filter>
        </defs>
        <g transform="translate(-4 -6) scale(1.04)" filter="url(#lrOutline)" fill="none" strokeLinejoin="round" strokeLinecap="round">
          {[ENV, NECK, ROPES, BASKET].map((d, k) => (
            <React.Fragment key={k}>
              <path d={d} stroke={k === 3 ? C.amber : C.neon} strokeWidth="2.6" pathLength="1" strokeDasharray="1" strokeDashoffset={1 - draw} />
              <path d={d} stroke="#FFF1EC" strokeOpacity=".85" strokeWidth=".9" pathLength="1" strokeDasharray="1" strokeDashoffset={1 - draw} />
            </React.Fragment>
          ))}
        </g>
      </svg>
    </div>
  );
}
function Cheers({ T, F, reduced }) {
  const lb = (T - F) / BEAT;
  if (lb < 7 || lb > 15.6) return null;
  let sep;
  if (lb < 8) sep = 1100 * (1 - MOTION.inQ(lb - 7));
  else if (lb < 11) sep = 34 * Math.abs(Math.sin(Math.PI * (lb - 8) / 0.5)) * Math.exp(-(lb - 8) * 2.4);
  else if (lb < 11.6) sep = 90 * MOTION.enter((lb - 11) / 0.6);
  else if (lb < 12) sep = 90 * (1 - MOTION.inQ((lb - 11.6) / 0.4));
  else if (lb < 14) sep = 34 * Math.abs(Math.sin(Math.PI * (lb - 12) / 0.5)) * Math.exp(-(lb - 12) * 2.4);
  else sep = 1200 * MOTION.inQ((lb - 14) / 1.5);
  const GW = 230, GH = 390, Y = 1380;
  return (
    <React.Fragment>
      <Pint x={400 - GW / 2 - sep / 2} y={Y} w={GW} h={GH} rot={13} z={500} origin="50% 100%" />
      <Pint x={680 - GW / 2 + sep / 2} y={Y} w={GW} h={GH} rot={-13} z={500} origin="50% 100%" />
    </React.Fragment>
  );
}
function Splash({ T, at, seed, n = 60, ox = 540, oy = 1400 }) {
  if (T < at) return null;
  const t = T - at, o = 1 - P(t, 1.4, 1.2);
  if (o <= 0) return null;
  return Array.from({ length: n }, (_, k) => {
    const r = rng(seed * 1000 + k), a = -Math.PI / 2 + (r() - 0.5) * 2.6, sp = 500 + r() * 1100;
    const d = (1 - Math.exp(-2.6 * t)) / 2.6;
    const x = ox + Math.cos(a) * sp * d, y = oy + Math.sin(a) * sp * d + 900 * t * t;
    const s = 8 + r() * 14, col = r() > 0.45 ? '#FFF6E2' : '#F7A526';
    return <div key={k} style={{ position: 'absolute', left: x, top: y, width: s, height: s * 1.2, borderRadius: '50%', background: col, opacity: o * 0.95, zIndex: 510,
      boxShadow: '0 0 6px rgba(255,220,160,.6)' }} />;
  });
}
function FinaleText({ T, t0, t1, reduced }) {
  const b = (n) => t0 + n * BEAT, p = MOTION.pop(P(T, b(9), 0.4));
  const size = fit(DATA.headline, 620, 140, 0.7);
  return (
    <div style={{ position: 'absolute', inset: 0, opacity: 1 - P(T, t1, 1.5 * BEAT), zIndex: 600, pointerEvents: 'none' }}>
      <Reveal p={reduced ? 1 : P(T, b(9), 0.45)} style={{ left: 0, top: 110, width: W, display: 'flex', justifyContent: 'center', opacity: reduced ? P(T, b(9), 0.3) : 1 }}>
        <div style={{ transform: `scale(${lerp(1.3, 1, p)}) rotate(-3deg)` }}>
          <Marker size={size} color={C.white} lh={1} style={{ WebkitTextStroke: `${size * 0.09}px #A3121A`, paintOrder: 'stroke fill', textShadow: '0 8px 20px rgba(0,0,0,.6)' }}>{DATA.headline}</Marker>
        </div>
      </Reveal>
    </div>
  );
}

/* ── 9 · Ending — the receipt prints ──────────────────────────────── */
const dots = (label, val, width = 20) => `${label} ${'.'.repeat(Math.max(2, width - label.length - String(val).length - 2))} ${val}`;
function Ending({ T, t0, lines, reduced }) {
  const b = (n) => t0 + n * BEAT, bg = P(T, t0, 1.5 * BEAT);
  const RX = 430, RW = 600, RY = 170, LH = 60, PADT = 76;
  const printed = lines.filter((_, k) => T >= b(1.5 + 0.5 * k)).length;
  const feed = printed ? MOTION.enter(P(T, b(1.5 + 0.5 * (printed - 1)), 0.15)) : 0;
  const rh = PADT + Math.max(0, printed - 1 + feed) * LH + (printed ? LH : 0) + 50 + 230 * MOTION.enter(P(T, b(1.5 + 0.5 * lines.length), 0.3));
  const stampAt = b(1.5 + 0.5 * lines.length + 0.5), st = MOTION.slam(P(T, stampAt, 0.2));
  const ps = [8, 8.5].map((n) => MOTION.enter(P(T, b(n), 0.5)));
  const rise = (p) => ({ opacity: p, transform: `translateY(${(1 - p) * 24}px)` });
  return (
    <div style={{ position: 'absolute', inset: 0 }}>
      <div style={{ position: 'absolute', inset: 0, opacity: bg }}>
        <Wall /><Counter y={1680} />
        <Ring x={640} y={1820} d={200} o={0.35} />
      </div>
      <div style={{ position: 'absolute', left: RX, top: RY, width: RW, height: rh, opacity: bg, background: 'linear-gradient(180deg, #F7F4EC, #ECE7DC)', boxShadow: '0 16px 36px rgba(0,0,0,.55)' }}>
        {lines.slice(0, printed).map((l, k) => (
          <div key={k} style={{ position: 'absolute', left: 0, top: PADT + k * LH, width: RW, padding: '0 40px', boxSizing: 'border-box', fontFamily: MONO, fontWeight: l.bold ? 700 : 500,
            fontSize: l.size || 38, letterSpacing: 1, color: C.ink, whiteSpace: 'pre', textAlign: l.center ? 'center' : 'left', overflow: 'hidden' }}>{l.t}</div>
        ))}
        <div style={{ position: 'absolute', left: 0, bottom: -10, width: RW, height: 10, background: 'linear-gradient(135deg, #ECE7DC 50%, rgba(0,0,0,0) 50%) 0 0 / 20px 10px repeat-x, linear-gradient(225deg, #ECE7DC 50%, rgba(0,0,0,0) 50%) 0 0 / 20px 10px repeat-x' }} />
        {T >= stampAt && <div style={{ position: 'absolute', left: RW / 2 - 100, top: rh - 235, transform: `scale(${lerp(1.8, 1, st)}) rotate(${lerp(-30, 12, st)}deg)`, opacity: clamp(st * 3, 0, 1) }}>
          <BalloonSticker d={200} />
        </div>}
      </div>
      <div style={{ position: 'absolute', left: RX + RW / 2 - 60, top: RY - 46, width: 120, height: 70, borderRadius: 10, opacity: bg, background: 'linear-gradient(180deg, #B08850, #6E5228)', boxShadow: '0 6px 12px rgba(0,0,0,.5)' }}>
        <div style={{ position: 'absolute', left: 42, top: -30, width: 36, height: 36, borderRadius: '50%', border: '6px solid #8A6A3A', boxSizing: 'border-box' }} />
      </div>
      <div style={{ position: 'absolute', left: 0, top: 1300, width: W, display: 'flex', justifyContent: 'center', ...rise(ps[0]) }}>
        <NeonScript size={190} glow={1.1}>Storyni</NeonScript>
      </div>
      <div style={{ position: 'absolute', left: 0, top: 1540, width: W, textAlign: 'center', fontFamily: MONO, fontSize: 40, fontWeight: 500, letterSpacing: 3, color: C.cream, ...rise(ps[1]) }}>
        {DATA.firstName} · {titleCase(DATA.monthYear.split(' ')[0])} {DATA.monthYear.split(' ')[1]}
      </div>
    </div>
  );
}

/* ── piece ────────────────────────────────────────────────────────── */
function Piece({ reduced, N, grain, ch3Note, funLine, drift }) {
  const { T, CUES: CU } = useComposition();
  const END = CU.Ending + 12 * BEAT;
  const chs = buildChapters(N, ch3Note), total = chs.length;
  const pose = balloonPose(T, CU);
  const ib = (n) => CU.Ignition + n * BEAT, fb = (n) => CU.Finale + n * BEAT;
  const lit = T < CU.Plan ? { env: tubeOn(T, ib(0), reduced), gore: tubeOn(T, ib(1), reduced), band: tubeOn(T, ib(2), reduced),
    neck: tubeOn(T, ib(2.5), reduced), basket: tubeOn(T, ib(3), reduced), flame: tubeOn(T, ib(3.5), reduced) } : {};
  let glow = 0.9 + 0.3 * beatEnv(T);
  if (T >= CU.Finale && T < CU.Ending) glow += (reduced ? 0.3 : 0.9) * flare(T, fb(8), 0.5);
  if (T >= CU.Ending) glow = 1.15;
  const outro = P(T, END - 2 * BEAT, 2 * BEAT);
  const dropFl = flare(T, fb(0), reduced ? 0.4 : 0.12) * (reduced ? 0.12 : 0.5) + flare(T, fb(8), 0.3) * (reduced ? 0.08 : 0.22);
  /* receipt: only real data */
  const hrsMin = (toMin(DATA.lastPhoto) - toMin(DATA.firstPhoto) + 1440) % 1440;
  const hours = hrsMin >= 60 ? String(Math.floor(hrsMin / 60)) : `${hrsMin} MIN`;
  const rule = { t: '-'.repeat(22), center: true };
  const rlines = [
    { t: DATA.title, center: true, bold: true, size: fit(DATA.title, 510, 46, 0.7) },
    { t: `${DATA.date} · ${DATA.firstPhoto}`, center: true, size: 32 }, rule,
    { t: dots('PLACES', total) }, { t: dots('PHOTOS', N + DATA.videos) }, { t: dots('NOTES', DATA.notesTotal) }, { t: dots('HOURS OUT', hours) }, rule,
    funLine && DATA.funLine ? { t: `"${DATA.funLine}"`, center: true, size: 34 } : null,
    { t: 'TOTAL: ONE GREAT NIGHT', bold: true, size: 36 },
  ].filter(Boolean);
  /* hand-held drift + stamp thud */
  const k = (drift ? 1 : 0) * (reduced ? 0.5 : 1), tp = 2 * Math.PI * T;
  const stampAt = CU.Ending + (1.5 + 0.5 * rlines.length + 0.5) * BEAT;
  const thud = (reduced ? 0 : 7) * flare(T, stampAt, 0.09);
  const dx = k * (5 * Math.sin(tp / 7.3) + 3 * Math.sin(tp / 3.1 + 1)), dy = k * (4 * Math.sin(tp / 5.9 + 2) + 2 * Math.sin(tp / 2.3)) + thud, rz = k * 0.25 * Math.sin(tp / 9.7);
  const S = (a, z, el) => <Shot from={CU[a]} to={z === 'END' ? END : CU[z]}>{el}</Shot>;
  return (
    <div data-screen-label={`t=${Math.floor(T)}s`} style={{ position: 'absolute', inset: 0, width: W, height: H, overflow: 'hidden', background: C.night }}>
      <div style={{ position: 'absolute', inset: 0, transform: `translate(${dx}px, ${dy}px) rotate(${rz}deg) scale(1.03)` }}>
        {S('Ignition', 'Plan', <Opening T={T} t0={CU.Ignition} reduced={reduced} />)}
        {S('Plan', 'Ch1Card', <Plan T={T} t0={CU.Plan} reduced={reduced} />)}
        {S('Ch1Card', 'Ch1Split', <ChapterCard T={T} t0={CU.Ch1Card} t1={CU.Ch1Split} ch={chs[0]} total={total} reduced={reduced} />)}
        {S('Ch1Split', 'Ch1Burst', <Split T={T} t0={CU.Ch1Split} t1={CU.Ch1Burst} ch={chs[0]} reduced={reduced} />)}
        {S('Ch1Burst', 'Ch2Card', <Burst T={T} t0={CU.Ch1Burst} t1={CU.Ch2Card} ch={chs[0]} reduced={reduced} />)}
        {S('Ch2Card', 'Ch2Timeline', <WallOfShame T={T} t0={CU.Ch2Card} t1={CU.Ch2Timeline} ch={chs[1]} total={total} reduced={reduced} />)}
        {S('Ch2Timeline', 'Ch3Card', <Timeline T={T} t0={CU.Ch2Timeline} t1={CU.Ch3Card} ch={chs[1]} reduced={reduced} />)}
        {S('Ch3Card', 'Ch3Peak', <ChapterCard T={T} t0={CU.Ch3Card} t1={CU.Ch3Peak} ch={chs[2]} total={total} reduced={reduced} />)}
        {S('Ch3Peak', 'Note', <Peak T={T} t0={CU.Ch3Peak} t1={CU.Note} ch={chs[2]} reduced={reduced} />)}
        {S('Note', 'Finale', <NoteMoment T={T} t0={CU.Note} t1={CU.Finale} chs={chs} reduced={reduced} />)}
        {S('Finale', 'END', <Table><Ring x={150} y={1500} d={230} o={0.35} /></Table>)}
        {S('Finale', 'END', <Collage T={T} F={CU.Finale} E={CU.Ending} N={N} reduced={reduced} />)}
        {S('Finale', 'END', <React.Fragment><Cheers T={T} F={CU.Finale} reduced={reduced} /><Splash T={T} at={fb(8)} seed={1} /><Splash T={T} at={fb(12)} seed={2} n={40} /></React.Fragment>)}
        {S('Finale', 'END', <FinaleText T={T} t0={CU.Finale} t1={CU.Ending} reduced={reduced} />)}
        {S('Ending', 'END', <Ending T={T} t0={CU.Ending} lines={rlines} reduced={reduced} />)}
        <Smoke T={T} amt={1 - outro} />
        <Balloon x={pose.x} y={pose.y} w={pose.w} lit={lit} glow={glow} />
      </div>
      <div style={{ position: 'absolute', inset: 0, pointerEvents: 'none', opacity: dropFl,
        background: 'radial-gradient(circle at 50% 42%, #FFFFFF 0%, rgba(255,214,160,.75) 45%, rgba(255,170,80,0) 100%)' }} />
      <div style={{ position: 'absolute', inset: 0, pointerEvents: 'none', background: 'rgba(255,150,60,.08)', mixBlendMode: 'soft-light' }} />
      <Grain T={T} amt={grain} />
      <div style={{ position: 'absolute', inset: 0, pointerEvents: 'none', background: 'radial-gradient(ellipse at 50% 45%, rgba(0,0,0,0) 50%, rgba(10,3,0,.62) 100%)' }} />
      <div style={{ position: 'absolute', inset: 0, pointerEvents: 'none', background: '#000', opacity: outro }} />
    </div>
  );
}

function LastRound() {
  const [t, setTweak] = useTweaks(window.TWEAK_DEFAULTS);
  const N = Math.round(clamp(t.photoCount ?? 47, 20, 200));
  return (
    <React.Fragment>
      <CompositionStage width={W} height={H} bg={C.night} scenes={window.OM_SCENES} playback={window.OM_PLAYBACK}>
        <Piece reduced={!!t.reducedFlashing} N={N} grain={t.grain ?? 0.1} ch3Note={t.ch3Note !== false} funLine={t.funLine !== false} drift={t.handheld !== false} />
      </CompositionStage>
      <TweaksPanel>
        <TweakSection label="This night" />
        <TweakSlider label="Photos" value={N} min={20} max={200} step={1} onChange={(v) => setTweak('photoCount', v)} />
        <TweakToggle label="Chapter 3 has a note" value={t.ch3Note !== false} onChange={(v) => setTweak('ch3Note', v)} />
        <TweakToggle label="Fun line on receipt" value={t.funLine !== false} onChange={(v) => setTweak('funLine', v)} />
        <TweakSection label="Film" />
        <TweakToggle label="Reduced flashing" value={!!t.reducedFlashing} onChange={(v) => setTweak('reducedFlashing', v)} />
        <TweakToggle label="Hand-held drift" value={t.handheld !== false} onChange={(v) => setTweak('handheld', v)} />
        <TweakSlider label="Grain" value={t.grain} min={0} max={0.3} step={0.01} onChange={(v) => setTweak('grain', v)} />
        <TweakSection label="Editing" />
        <TweakToggle label="Motion editor" value={t.motionEditor} onChange={(v) => setTweak('motionEditor', v)} />
      </TweaksPanel>
    </React.Fragment>
  );
}
window.LastRound = LastRound;
