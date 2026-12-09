/* time-picker.jsx — Storyni shared time picker: the "sky dial".
   One bottom sheet for every time in the app: quest time, journal note time (+ day), photo time (+ day).
   Spec: TIME_PICKER_SPEC.md · Artwork: time-picker-art/*.svg (+ create-memory-art/balloon.svg) */
(function () {
const { useState, useRef, useEffect, useCallback } = React;

const C = {
  bg: '#0C0F27', surface: '#131736', border: 'rgba(29,34,72,.9)', primary: '#F29520', primaryLight: '#F2A65A',
  coral: '#FF6D79', purple: '#8962C5', text: '#FBFAF6', text2: '#AEACB7', muted: '#92909E', faint: '#6D6D7A', paper: '#FBFAF6',
};
const SERIF = "Fraunces, Georgia, serif", SANS = "Roboto, system-ui, sans-serif", MONO = "'JetBrains Mono', ui-monospace, monospace";
const PHONE_W = 402, PHONE_H = 874;
const ART = 'time-picker-art/';

/* dial geometry (358 × 172 card) */
const DW = 358, DH = 172, PAD = 20, HY = 126, DAY_H = 100, NIGHT_H = 64;
const STEP = 5;                         // drag snaps to 5-minute steps
const SUNRISE = 360, SUNSET = 1200;     // 06:00 / 20:00 — where the sun hands over to the moon
const xOf = (t) => PAD + (t / 1440) * (DW - 2 * PAD);
const alt = (t) => {
  if (t >= SUNRISE && t <= SUNSET) return { body: 'sun', a: Math.sin(Math.PI * (t - SUNRISE) / (SUNSET - SUNRISE)) };
  const p = ((t - SUNSET + 1440) % 1440) / (1440 - SUNSET + SUNRISE);
  return { body: 'moon', a: Math.sin(Math.PI * p) };
};
const yOf = (t) => { const { body, a } = alt(t); return HY - (body === 'sun' ? DAY_H : NIGHT_H) * a; };

/* sky colours by hour: [top, horizon] */
const SKY = [
  [0, '#060918', '#121638'], [4.5, '#0B1030', '#1E2350'], [5.5, '#1F2D5E', '#5A5A8C'],
  [6.5, '#3F64A8', '#E9B4A0'], [8, '#3C86CF', '#BFDDF2'], [12, '#2E8EE6', '#CDEBFF'],
  [15.5, '#3F82CC', '#E8D7B0'], [18, '#5A4C8C', '#F2A65A'], [19.5, '#3E2F6E', '#F29520'],
  [20.5, '#1A1A45', '#6A3550'], [21.5, '#0E1234', '#241E4E'], [24, '#060918', '#121638'],
];
const hx = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
const mix = (a, b, k) => { const A = hx(a), B = hx(b); return '#' + A.map((v, i) => Math.round(v + (B[i] - v) * k).toString(16).padStart(2, '0')).join(''); };
function skyAt(t) {
  const h = t / 60;
  for (let i = 0; i < SKY.length - 1; i++) {
    const [h0, a0, b0] = SKY[i], [h1, a1, b1] = SKY[i + 1];
    if (h >= h0 && h <= h1) { const k = (h - h0) / (h1 - h0); return [mix(a0, a1, k), mix(b0, b1, k)]; }
  }
  return [SKY[0][1], SKY[0][2]];
}
const nightness = (t) => { const h = t / 60; if (h < 4.5 || h > 21) return 1; if (h < 6.5) return (6.5 - h) / 2; if (h > 19.5) return (h - 19.5) / 1.5; return 0; };

const pad2 = (n) => String(n).padStart(2, '0');
const fmt = (t, h12) => {
  if (t == null) return 'No time';
  const h = Math.floor(t / 60), m = t % 60;
  return h12 ? ((h % 12) || 12) + ':' + pad2(m) + ' ' + (h < 12 ? 'AM' : 'PM') : pad2(h) + ':' + pad2(m);
};
const period = (t) => {
  const h = t / 60;
  if (h < 5) return 'Night'; if (h < 7) return 'Dawn'; if (h < 11.5) return 'Morning'; if (h < 14) return 'Midday';
  if (h < 17.5) return 'Afternoon'; if (h < 20) return 'Golden hour'; return 'Night';
};
const nowMin = () => { const d = new Date(); return d.getHours() * 60 + d.getMinutes(); };
const QUICK = [['now', 'Now', null], ['morning', 'Morning', 540], ['noon', 'Noon', 720], ['evening', 'Evening', 1140], ['night', 'Night', 1320]];

/* the memory these items belong to: Long overdue Bali, Mar 7 – 20 */
const DOWS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const DAYS = Array.from({ length: 14 }, (_, i) => { const d = new Date(Date.UTC(2026, 2, 7 + i)); return { i, label: 'Day ' + (i + 1) + ' · ' + DOWS[d.getUTCDay()] + ' ' + d.getUTCDate(), sr: 'Day ' + (i + 1) + ', ' + ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'][d.getUTCDay()] + ' ' + d.getUTCDate() + ' March' }; });

function vibrate(kind) { try { if (navigator.vibrate) navigator.vibrate(kind === 'tick' ? 5 : kind === 'strong' ? 22 : 10); } catch (e) {} }

const CSS = `
.tp-root *{box-sizing:border-box}
.tp-root button{font:inherit;color:inherit;background:none;border:0;padding:0;margin:0;cursor:pointer}
.tp-root button:focus-visible,.tp-root input:focus-visible,.tp-dial:focus-visible{outline:2px solid ${C.primaryLight};outline-offset:2px}
.tp-scroll{scrollbar-width:none}.tp-scroll::-webkit-scrollbar{display:none}
@keyframes tpSheet{from{opacity:.4;transform:translateY(40px)}to{opacity:1;transform:none}}
@keyframes tpFade{from{opacity:0}to{opacity:1}}
@keyframes tpShake{0%,100%{transform:none}25%{transform:translateX(-5px)}50%{transform:translateX(4px)}75%{transform:translateX(-2px)}}
@keyframes tpTwinkle{0%,100%{opacity:.35}50%{opacity:1}}
@keyframes tpBob{0%,100%{transform:translateY(0)}50%{transform:translateY(-2px)}}
@keyframes tpCaret{0%,49%{opacity:1}50%,100%{opacity:0}}
.tp-rm *{animation-duration:1ms!important;animation-iteration-count:1!important;transition-duration:1ms!important}
.tp-chip{transition:background 140ms,border-color 140ms,color 140ms}
.tp-step:active{background:rgba(242,149,32,.18)!important}
`;
const Eyebrow = ({ children, color, style }) => <div style={{ font: `500 9.5px ${MONO}`, letterSpacing: '.14em', textTransform: 'uppercase', color: color || C.faint, ...style }}>{children}</div>;
const srOnly = { position: 'absolute', width: 1, height: 1, overflow: 'hidden', clip: 'rect(0 0 0 0)', whiteSpace: 'nowrap' };

/* ── sky dial ─────────────────────────────────────────────────────── */
const STARS = Array.from({ length: 22 }, (_, i) => ({ x: (i * 97 + 23) % 340 + 9, y: (i * 53 + 11) % 96 + 8, r: i % 5 === 0 ? 1.4 : 0.9, d: (i % 7) * 0.45 }));
function trackPath(from, to) { let d = ''; for (let t = from; t <= to; t += 10) d += (d ? ' L' : 'M') + xOf(t).toFixed(1) + ' ' + yOf(t).toFixed(1); return d; }
const DAY_PATH = trackPath(SUNRISE, SUNSET), NIGHT_R = trackPath(SUNSET, 1440), NIGHT_L = trackPath(0, SUNRISE);

function SkyDial({ t, none, h12, onDrag, onDragEnd, onKeyStep, reduceMotion, tweening }) {
  const ref = useRef(null), last = useRef(null);
  const [drag, setDrag] = useState(false);
  const shown = none ? 720 : t;
  const [top, bot] = skyAt(shown);
  const nf = none ? 0 : nightness(shown);
  const { body, a } = alt(shown);
  const bx = xOf(shown), by = yOf(shown);
  const sunTint = mix('#F29520', '#FFE9A8', Math.min(1, a * 1.4));
  const fromX = (clientX) => {
    const r = ref.current.getBoundingClientRect(), k = r.width / DW;
    const x = (clientX - r.left) / k;
    const raw = ((x - PAD) / (DW - 2 * PAD)) * 1440;
    return Math.max(0, Math.min(1440 - STEP, Math.round(raw / STEP) * STEP));
  };
  const down = (e) => { e.preventDefault(); ref.current.setPointerCapture(e.pointerId); setDrag(true); const v = fromX(e.clientX); last.current = v; onDrag(v, true); };
  const move = (e) => { if (!drag) return; const v = fromX(e.clientX); if (v !== last.current) { last.current = v; onDrag(v, false); } };
  const up = () => { if (drag) { setDrag(false); onDragEnd(); } };
  const key = (e) => {
    const map = { ArrowLeft: -STEP, ArrowDown: -STEP, ArrowRight: STEP, ArrowUp: STEP, PageDown: -60, PageUp: 60 };
    if (map[e.key]) { e.preventDefault(); onKeyStep(map[e.key]); }
    else if (e.key === 'Home') { e.preventDefault(); onKeyStep('home'); }
    else if (e.key === 'End') { e.preventDefault(); onKeyStep('end'); }
  };
  const skyTrans = reduceMotion || drag || tweening ? 'none' : 'background 300ms linear';
  return (
    <div ref={ref} className="tp-dial" role="slider" tabIndex={0} aria-label="Time of day" aria-valuemin={0} aria-valuemax={1435}
      aria-valuenow={none ? undefined : t} aria-valuetext={none ? 'No time set' : fmt(t, h12) + ', ' + period(t).toLowerCase()}
      onPointerDown={down} onPointerMove={move} onPointerUp={up} onPointerCancel={up} onKeyDown={key}
      style={{ position: 'relative', width: DW, height: DH, borderRadius: 22, overflow: 'hidden', touchAction: 'none', cursor: drag ? 'grabbing' : 'pointer', userSelect: 'none', WebkitUserSelect: 'none', border: `1px solid ${C.border}` }}>
      <div style={{ position: 'absolute', inset: 0, background: `linear-gradient(to bottom, ${top} 0%, ${bot} ${(HY / DH) * 100}%)`, transition: skyTrans, filter: none ? 'saturate(.2) brightness(.55)' : 'none' }} />
      <svg aria-hidden="true" width={DW} height={DH} style={{ position: 'absolute', inset: 0 }}>
        {STARS.map((s, i) => <circle key={i} cx={s.x} cy={s.y} r={s.r} fill={C.paper} opacity={nf * 0.85} style={{ animation: reduceMotion ? 'none' : `tpTwinkle 3s ${s.d}s ease-in-out infinite`, transition: reduceMotion ? 'none' : 'opacity 300ms' }} />)}
        <path d={DAY_PATH} fill="none" stroke={C.paper} strokeOpacity={none ? .18 : .42} strokeWidth="1.5" strokeDasharray="0.1 5" strokeLinecap="round" />
        <path d={NIGHT_R} fill="none" stroke="#B89AE8" strokeOpacity={none ? .15 : .45} strokeWidth="1.5" strokeDasharray="0.1 5" strokeLinecap="round" />
        <path d={NIGHT_L} fill="none" stroke="#B89AE8" strokeOpacity={none ? .15 : .45} strokeWidth="1.5" strokeDasharray="0.1 5" strokeLinecap="round" />
      </svg>
      {!none && <div aria-hidden="true" style={{ position: 'absolute', left: bx - 24, top: by - 24, width: 48, height: 48, transform: drag ? 'scale(1.18)' : 'none', transition: 'transform 120ms' }}>
        {body === 'sun'
          ? <div style={{ position: 'relative', width: 48, height: 48 }}>
              <img src={ART + 'sun.svg'} alt="" style={{ width: 48, height: 48, display: 'block' }} />
              <span style={{ position: 'absolute', left: 13, top: 13, width: 22, height: 22, borderRadius: 11, background: sunTint, mixBlendMode: 'normal', boxShadow: `0 0 18px ${sunTint}` }} />
            </div>
          : <img src={ART + 'moon.svg'} alt="" style={{ width: 48, height: 48, display: 'block' }} />}
        {drag && <span style={{ position: 'absolute', inset: 4, borderRadius: 24, border: `1.5px solid ${C.paper}`, opacity: .6 }} />}
      </div>}
      <img src={ART + 'horizon.svg'} alt="" aria-hidden="true" style={{ position: 'absolute', left: 0, top: HY - 10, width: DW, height: DH - HY + 10, pointerEvents: 'none' }} />
      <div aria-hidden="true" style={{ position: 'absolute', left: 46, top: HY - 31, width: 22, height: 31, animation: reduceMotion ? 'none' : 'tpBob 4s ease-in-out infinite' }}>
        <img src="create-memory-art/balloon.svg" alt="" style={{ width: '100%', height: '100%', display: 'block' }} />
      </div>
      {[0, 6, 12, 18, 24].map((h) => (
        <span key={h} aria-hidden="true" style={{ position: 'absolute', top: HY + 20, left: xOf(h * 60) - 10, width: 20, textAlign: 'center', font: `500 9px ${MONO}`, color: C.muted, pointerEvents: 'none' }}>{pad2(h)}</span>
      ))}
      {none && <div aria-hidden="true" style={{ position: 'absolute', left: 0, right: 0, top: 44, textAlign: 'center', font: `400 12.5px/1.5 ${SANS}`, color: C.text, pointerEvents: 'none' }}>Untimed<br /><span style={{ color: C.text2, fontSize: 11 }}>Drag here or pick a time to set one</span></div>}
    </div>
  );
}

/* ── big time with typing + fine steps ─────────────────────────────── */
function BigTime({ t, none, h12, editing, setEditing, onType, onStep, onAmPm, typedDemo }) {
  const [draft, setDraft] = useState(typedDemo || '');
  const [err, setErr] = useState(null);
  const inRef = useRef(null);
  useEffect(() => { setDraft(editing && typedDemo ? typedDemo : ''); if (inRef.current) inRef.current.focus({ preventScroll: true }); }, [editing]);
  const h = none ? null : Math.floor(t / 60), m = none ? null : t % 60;
  const hText = none ? '––' : h12 ? String((h % 12) || 12) : pad2(h);
  const mText = none ? '––' : pad2(m);
  const commit = (which, val) => {
    if (val === '') { setEditing(null); return; }
    let v = parseInt(val, 10);
    if (which === 'h') {
      const max = h12 ? 12 : 23, min = h12 ? 1 : 0;
      if (v > max || v < min) { setErr(h12 ? 'Hours go from 1 to 12' : 'Hours go up to 23'); v = Math.min(max, Math.max(min, v)); }
      else setErr(null);
      onType('h', v);
      setEditing('m');
    } else {
      if (v > 59) { setErr('Minutes go up to 59'); v = 59; } else setErr(null);
      onType('m', v); setEditing(null);
    }
  };
  const change = (e) => {
    const d = e.target.value.replace(/\D/g, '').slice(0, 2);
    setDraft(d);
    const full = d.length === 2 || (editing === 'h' && d.length === 1 && +d > (h12 ? 1 : 2)) || (editing === 'm' && d.length === 1 && +d > 5);
    if (full) commit(editing, d);
  };
  const seg = (which, text, label) => editing === which
    ? <span style={{ position: 'relative', display: 'inline-flex' }}>
        <input ref={inRef} autoFocus value={draft} onChange={change} inputMode="numeric" pattern="[0-9]*" maxLength={2} aria-label={label} placeholder={text}
          onKeyDown={(e) => { if (e.key === 'Enter') commit(which, draft); if (e.key === 'Escape') setEditing(null); }}
          onBlur={() => { if (draft) commit(which, draft); else setEditing(null); }}
          style={{ width: 86, textAlign: 'center', font: `400 60px/1 ${SERIF}`, color: C.text, background: 'rgba(242,149,32,.16)', border: `1.5px solid ${C.primary}`, borderRadius: 16, outline: 'none', padding: '4px 0', caretColor: C.primary }} />
        {typedDemo && which === 'm' && <span aria-hidden="true" style={{ position: 'absolute', left: 54, top: 14, width: 2, height: 46, background: C.primary, animation: 'tpCaret 1s steps(1) infinite' }} />}
      </span>
    : <button onClick={() => setEditing(which)} aria-label={label + ', ' + (none ? 'not set' : text) + '. Double-tap to type.'}
        style={{ width: 86, textAlign: 'center', font: `400 60px/1 ${SERIF}`, color: none ? C.faint : C.text, borderRadius: 16, padding: '4px 0', background: 'transparent' }}>{text}</button>;
  return (
    <div>
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 8 }}>
        <StepBtn dir={-1} onStep={onStep} disabled={none} />
        <div key={err || 'ok'} style={{ display: 'flex', alignItems: 'center', animation: err ? 'tpShake 300ms' : 'none' }}>
          {seg('h', hText, 'Hours')}
          <span aria-hidden="true" style={{ font: `400 54px/1 ${SERIF}`, color: none ? C.faint : C.primaryLight, margin: '-6px 2px 0' }}>:</span>
          {seg('m', mText, 'Minutes')}
        </div>
        {h12 && !none && <div role="group" aria-label="AM or PM" style={{ display: 'flex', flexDirection: 'column', gap: 4, marginLeft: 2 }}>
          {['AM', 'PM'].map((k) => { const on = (h < 12) === (k === 'AM'); return <button key={k} aria-pressed={on} onClick={() => onAmPm(k)} style={{ width: 40, height: 26, borderRadius: 8, font: `600 11px ${MONO}`, color: on ? C.bg : C.text2, background: on ? C.primary : 'rgba(19,23,54,.9)', border: `1px solid ${on ? C.primary : C.border}` }}>{k}</button>; })}
        </div>}
        <StepBtn dir={1} onStep={onStep} disabled={none} />
      </div>
      <div aria-live="polite" style={{ marginTop: 6, textAlign: 'center', minHeight: 15, font: `500 10px ${MONO}`, letterSpacing: '.14em', textTransform: 'uppercase', color: err ? C.coral : C.faint }}>
        {err || (none ? 'Untimed' : editing ? (editing === 'h' ? 'Type the hour' : 'Type the minutes') : period(t))}
      </div>
    </div>
  );
}
function StepBtn({ dir, onStep, disabled }) {
  const timer = useRef(null);
  const stop = () => { clearTimeout(timer.current); clearInterval(timer.current); timer.current = null; };
  const start = (e) => {
    if (disabled) return; e.preventDefault(); onStep(dir, 'press');
    let n = 0;
    timer.current = setTimeout(() => { timer.current = setInterval(() => { n++; onStep(n > 15 ? dir * 5 : dir, 'repeat'); }, 70); }, 380);
  };
  useEffect(() => stop, []);
  return <button className="tp-step" aria-label={dir < 0 ? 'One minute earlier' : 'One minute later'} disabled={disabled}
    onPointerDown={start} onPointerUp={stop} onPointerLeave={stop} onPointerCancel={stop}
    onClick={(e) => { if (e.detail === 0) onStep(dir, 'press'); }}
    style={{ width: 44, height: 44, borderRadius: 22, flex: 'none', background: 'rgba(19,23,54,.9)', border: `1px solid ${C.border}`, font: `400 22px/1 ${SANS}`, color: disabled ? C.faint : C.text, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>{dir < 0 ? '−' : '+'}</button>;
}

/* ── the sheet ─────────────────────────────────────────────────────── */
const USE_LABEL = { quest: 'Quest time', note: 'Note time', photo: 'Photo day & time' };
const USE_ITEM = { quest: 'Sunrise trek, Mount Batur', note: 'Rice terraces before the rain', photo: 'IMG_2231 · no camera time' };

function TimeSheet({ use, init, h12, reduceMotion, haptic, onCancel, onDone, demo }) {
  const [t, setT] = useState(init.t == null ? (init.last != null ? init.last : 720) : init.t);
  const [none, setNone] = useState(init.t == null);
  const [day, setDay] = useState(init.day);
  const [editing, setEditing] = useState(demo && demo.editing || null);
  const [tween, setTween] = useState(false);
  const raf = useRef(0);
  const dayRef = useRef(null);
  const withDay = use !== 'quest';
  useEffect(() => { const el = dayRef.current && dayRef.current.querySelector('[aria-pressed="true"]'); if (el) el.scrollIntoView({ inline: 'center', block: 'nearest' }); }, []);
  const animateTo = (target) => {
    cancelAnimationFrame(raf.current);
    if (reduceMotion || none) { setT(target); return; }
    const from = t, t0 = performance.now(), dur = 300;
    setTween(true);
    const step = (now) => { const k = Math.min(1, (now - t0) / dur), e = 1 - Math.pow(1 - k, 3); setT(Math.round(from + (target - from) * e)); if (k < 1) raf.current = requestAnimationFrame(step); else { setT(target); setTween(false); } };
    raf.current = requestAnimationFrame(step);
  };
  useEffect(() => () => cancelAnimationFrame(raf.current), []);
  const setTime = (v) => { setNone(false); setT(((v % 1440) + 1440) % 1440); };
  const onDrag = (v, first) => { cancelAnimationFrame(raf.current); setTween(false); if (first && none) haptic('light', 'Time set from untimed'); setNone(false); setT(v); haptic('tick', fmt(v, h12)); setEditing(null); };
  const onStep = (d, how) => { if (none) return; setTime(t + d); haptic(how === 'repeat' ? 'tick' : 'light', (d > 0 ? '+' : '−') + Math.abs(d) + ' min → ' + fmt(((t + d) % 1440 + 1440) % 1440, h12)); };
  const onType = (which, v) => {
    const H = Math.floor(t / 60), M = t % 60;
    if (which === 'h') { let hh = v; if (h12) { const pm = H >= 12; hh = (v % 12) + (pm ? 12 : 0); } setTime(hh * 60 + M); }
    else setTime(H * 60 + v);
    haptic('light', 'Typed ' + (which === 'h' ? 'hour' : 'minutes'));
  };
  const onAmPm = (k) => { const H = Math.floor(t / 60); if (k === 'AM' && H >= 12) setTime(t - 720); if (k === 'PM' && H < 12) setTime(t + 720); haptic('light', k); };
  const quick = (id, v) => { const target = v == null ? nowMin() : v; setNone(false); setEditing(null); animateTo(target); haptic('medium', 'Quick pick · ' + fmt(target, h12)); };
  const toggleNone = () => { setNone(!none); setEditing(null); haptic('medium', none ? 'Time restored' : 'No time'); };
  const curQuick = none ? null : (QUICK.find(([id, , v]) => v === t) || [])[0];
  const live = none ? 'No time. This item stays untimed.' : fmt(t, h12) + (withDay ? ', ' + DAYS[day].sr : '');

  return (
    <div style={{ position: 'absolute', inset: 0, zIndex: 20 }}>
      <div onClick={onCancel} style={{ position: 'absolute', inset: 0, background: 'rgba(7,9,26,.72)', backdropFilter: 'blur(7px)', animation: 'tpFade 200ms both' }} />
      <div role="dialog" aria-modal="true" aria-label={USE_LABEL[use]}
        style={{ position: 'absolute', left: 0, right: 0, bottom: 0, borderRadius: '26px 26px 0 0', background: C.surface, border: `1px solid ${C.border}`, padding: '10px 22px 30px', animation: reduceMotion ? 'tpFade 200ms both' : 'tpSheet 320ms cubic-bezier(.2,.8,.2,1) both' }}>
        <div style={{ width: 38, height: 4, borderRadius: 4, background: 'rgba(174,172,183,.3)', margin: '0 auto' }} />
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginTop: 10 }}>
          <button onClick={onCancel} style={{ font: `600 13px ${SANS}`, color: C.text2, padding: '10px 4px 10px 0' }}>Cancel</button>
          <Eyebrow>{USE_LABEL[use]}</Eyebrow>
          <button onClick={() => onDone({ t: none ? null : t, day, last: t })} style={{ font: `600 13px ${SANS}`, color: C.primary, padding: '10px 0 10px 4px' }}>Done</button>
        </div>
        <div style={{ textAlign: 'center', font: `italic 400 14px ${SERIF}`, color: C.text2, margin: '0 0 8px' }}>{USE_ITEM[use]}</div>
        <BigTime t={t} none={none} h12={h12} editing={editing} setEditing={setEditing} onType={onType} onStep={onStep} onAmPm={onAmPm} typedDemo={demo && demo.typed} />
        <div style={{ marginTop: 12 }}>
          <SkyDial t={t} none={none} h12={h12} reduceMotion={reduceMotion} tweening={tween} onDrag={onDrag} onDragEnd={() => haptic('medium', 'Released · ' + fmt(t, h12))}
            onKeyStep={(d) => { if (d === 'home') setTime(0); else if (d === 'end') setTime(1435); else setTime((none ? 720 : t) + d); }} />
        </div>
        <div role="group" aria-label="Quick picks" style={{ display: 'grid', gridTemplateColumns: 'repeat(5, minmax(0, 1fr))', gap: 6, marginTop: 12 }}>
          {QUICK.map(([id, lab, v]) => {
            const on = curQuick === id;
            return <button key={id} className="tp-chip" aria-pressed={on} onClick={() => quick(id, v)} aria-label={lab + (v != null ? ', ' + fmt(v, h12) : '')}
              style={{ height: 48, borderRadius: 14, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 2, background: on ? 'rgba(242,149,32,.18)' : 'rgba(12,15,39,.6)', border: `1px solid ${on ? 'rgba(242,149,32,.55)' : C.border}`, color: on ? C.primary : C.text2 }}>
              <span style={{ font: `500 12px ${SANS}` }}>{lab}</span>
              <span style={{ font: `500 9.5px ${MONO}`, opacity: .75 }}>{v != null ? fmt(v, h12).replace(':00 AM', ' am').replace(':00 PM', ' pm') : '◷'}</span>
            </button>;
          })}
        </div>
        {withDay && <div style={{ marginTop: 14 }}>
          <Eyebrow>Day</Eyebrow>
          <div ref={dayRef} className="tp-scroll" role="radiogroup" aria-label="Day of the memory" style={{ display: 'flex', gap: 6, marginTop: 8, overflowX: 'auto' }}>
            {DAYS.map((d) => {
              const on = d.i === day;
              return <button key={d.i} role="radio" aria-checked={on} aria-pressed={on} aria-label={d.sr} className="tp-chip" onClick={() => { setDay(d.i); haptic('light', d.label); }}
                style={{ flex: 'none', padding: '8px 11px', borderRadius: 12, font: `500 11.5px ${SANS}`, whiteSpace: 'nowrap', background: on ? 'rgba(242,149,32,.18)' : 'rgba(12,15,39,.6)', border: `1px solid ${on ? 'rgba(242,149,32,.55)' : C.border}`, color: on ? C.primary : C.text2 }}>{d.label}</button>;
            })}
          </div>
        </div>}
        <button role="switch" aria-checked={none} onClick={toggleNone}
          style={{ marginTop: 14, width: '100%', display: 'flex', alignItems: 'center', gap: 12, padding: '12px 14px', borderRadius: 16, background: none ? 'rgba(137,98,197,.16)' : 'rgba(12,15,39,.6)', border: `1px solid ${none ? 'rgba(137,98,197,.5)' : C.border}`, textAlign: 'left' }}>
          <span style={{ flex: 1 }}>
            <span style={{ display: 'block', font: `500 13.5px ${SANS}`, color: C.text }}>No time</span>
            <span style={{ display: 'block', marginTop: 2, font: `400 11px ${SANS}`, color: C.muted }}>{use === 'quest' ? 'The quest sits in the day without a time' : 'Keeps it on the day, untimed'}</span>
          </span>
          <span style={{ width: 38, height: 22, borderRadius: 11, background: none ? C.purple : 'rgba(174,172,183,.25)', position: 'relative', flex: 'none' }}>
            <span style={{ position: 'absolute', top: 3, left: none ? 19 : 3, width: 16, height: 16, borderRadius: 8, background: '#fff', transition: 'left 150ms' }} />
          </span>
        </button>
        <div aria-live="polite" style={srOnly}>{live}</div>
      </div>
    </div>
  );
}

/* ── screens behind the sheet ─────────────────────────────────────── */
function StatusBar() {
  return <div aria-hidden="true" style={{ position: 'absolute', top: 0, left: 0, right: 0, height: 47, display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '0 30px 0 34px', font: `600 15px ${SANS}`, color: C.text, zIndex: 30, pointerEvents: 'none' }}>
    <span>9:41</span><span style={{ font: `600 11px ${SANS}`, letterSpacing: 2 }}>▮▮▮ ◔ ▭</span></div>;
}
function Field({ label, children, onClick, active }) {
  const Tag = onClick ? 'button' : 'div';
  return <Tag onClick={onClick} style={{ display: 'block', width: '100%', textAlign: 'left', padding: '12px 15px', borderRadius: 16, background: 'rgba(12,15,39,.6)', border: `1px solid ${active ? 'rgba(242,149,32,.55)' : C.border}`, marginTop: 10 }}>
    <Eyebrow color={active ? C.primary : C.faint}>{label}</Eyebrow>
    <div style={{ marginTop: 4, font: `500 15px ${SANS}`, color: C.text, display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>{children}</div>
  </Tag>;
}
function QuestScreen({ val, h12, open }) {
  return <div style={{ position: 'absolute', inset: 0, background: C.bg }}>
    <div style={{ padding: '60px 22px 0' }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}><span style={{ fontSize: 18, color: C.text2 }}>←</span><Eyebrow>The plan</Eyebrow><span style={{ color: C.text2 }}>⋯</span></div>
      <div style={{ marginTop: 18, font: `400 30px ${SERIF}`, color: C.text }}>Long overdue Bali</div>
      <img src="journal/balloons_wide.png" alt="" style={{ marginTop: 16, width: '100%', height: 130, objectFit: 'cover', borderRadius: 20, opacity: .8 }} />
    </div>
    <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, top: 330, borderRadius: '26px 26px 0 0', background: C.surface, border: `1px solid ${C.border}`, padding: '22px 22px 0' }}>
      <div style={{ font: `400 24px ${SERIF}`, color: C.text }}>Add quest</div>
      <Field label="Quest">Sunrise trek, Mount Batur</Field>
      <Field label="Time" onClick={open} active>
        <span style={{ font: val.t == null ? `400 15px ${SANS}` : `400 20px ${SERIF}`, color: val.t == null ? C.muted : C.text }}>{fmt(val.t, h12)}</span><span style={{ color: C.primaryLight, fontSize: 14 }}>◷</span>
      </Field>
      <Field label="Detail (optional)"><span style={{ color: C.faint }}>e.g. head torch, warm layer</span></Field>
      <div style={{ marginTop: 22, height: 54, borderRadius: 16, background: C.primary, color: C.bg, font: `600 15px ${SANS}`, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>Save</div>
    </div>
  </div>;
}
function NoteScreen({ val, h12, open }) {
  return <div style={{ position: 'absolute', inset: 0, background: 'radial-gradient(120% 45% at 50% -5%, #1E1B45 0%, #111436 44%, #0C0F27 100%)', padding: '60px 22px 0' }}>
    <div style={{ display: 'flex', justifyContent: 'space-between' }}><span style={{ fontSize: 18, color: C.text2 }}>←</span><Eyebrow>Journal</Eyebrow><span style={{ color: C.text2 }}>⋯</span></div>
    <Eyebrow color={C.primary} style={{ marginTop: 20 }}>{DAYS[val.day].label}</Eyebrow>
    <div style={{ marginTop: 6, font: `400 28px/1.15 ${SERIF}`, color: C.text }}>Rice terraces before the rain</div>
    <div style={{ marginTop: 18, padding: '18px 18px 14px', borderRadius: 20, background: 'rgba(19,23,54,.7)', border: `1px solid ${C.border}` }}>
      <div style={{ font: `italic 400 16px/1.6 ${SANS}`, color: C.text2 }}>We got to Jatiluwih early and had the terraces almost to ourselves. Clouds rolled in over Batukaru just as we turned back.</div>
      <div style={{ marginTop: 14, paddingTop: 12, borderTop: `1px solid ${C.border}`, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <Eyebrow>58 words</Eyebrow>
        <button onClick={open} style={{ display: 'flex', alignItems: 'center', gap: 7, padding: '8px 12px', borderRadius: 999, background: 'rgba(242,149,32,.15)', border: '1px solid rgba(242,149,32,.45)', font: `600 12px ${SANS}`, color: C.primary }}>◷ {fmt(val.t, h12)}</button>
      </div>
    </div>
  </div>;
}
function PhotoScreen({ val, h12, open }) {
  return <div style={{ position: 'absolute', inset: 0, background: '#000' }}>
    <img src="guest/hero.png" alt="" style={{ position: 'absolute', top: 90, left: 0, width: '100%', height: 520, objectFit: 'cover' }} />
    <div style={{ position: 'absolute', top: 56, left: 22, right: 22, display: 'flex', justifyContent: 'space-between', color: C.text }}><span>✕</span><Eyebrow color={C.text2}>Photo</Eyebrow><span>⋯</span></div>
    <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, padding: '18px 22px 40px', background: 'linear-gradient(to top, #0C0F27 70%, rgba(12,15,39,0))' }}>
      <div style={{ font: `400 20px ${SERIF}`, color: C.text }}>Mount Batur, before dawn</div>
      <div style={{ marginTop: 10, display: 'flex', gap: 8, alignItems: 'center' }}>
        <span style={{ padding: '5px 9px', borderRadius: 999, background: 'rgba(255,109,121,.15)', border: '1px solid rgba(255,109,121,.4)', font: `500 10px ${MONO}`, letterSpacing: '.08em', color: C.coral }}>NO CAMERA TIME</span>
      </div>
      <button onClick={open} style={{ marginTop: 12, width: '100%', display: 'flex', justifyContent: 'space-between', alignItems: 'center', padding: '13px 15px', borderRadius: 16, background: 'rgba(19,23,54,.85)', border: '1px solid rgba(242,149,32,.45)' }}>
        <span style={{ font: `500 13.5px ${SANS}`, color: C.text }}>{DAYS[val.day].label} · <span style={{ font: `400 16px ${SERIF}` }}>{fmt(val.t, h12)}</span></span>
        <span style={{ font: `600 12px ${SANS}`, color: C.primary }}>Change</span>
      </button>
    </div>
  </div>;
}

/* ── page ──────────────────────────────────────────────────────────── */
const TIMES = [[370, '06:10'], [720, '12:00'], [1185, '19:45'], [1410, '23:30'], [null, 'No time']];
const INIT = { quest: { t: 370, day: 2 }, note: { t: 1185, day: 2 }, photo: { t: 370, day: 2 } };

function TimePickerProto() {
  const prefersRM = typeof matchMedia !== 'undefined' && matchMedia('(prefers-reduced-motion: reduce)').matches;
  const [use, setUse] = useState('quest');
  const [vals, setVals] = useState(INIT);
  const [open, setOpen] = useState(true);
  const [rev, setRev] = useState(0);
  const [demo, setDemo] = useState(null);
  const [h12, setH12] = useState(false);
  const [rm, setRM] = useState(prefersRM);
  const [log, setLog] = useState([]);
  const [scale, setScale] = useState(1);
  const [sel, setSel] = useState('quest-370');
  useEffect(() => { const fit = () => setScale(Math.max(0.62, Math.min(1, (window.innerHeight - 48) / PHONE_H))); fit(); window.addEventListener('resize', fit); return () => window.removeEventListener('resize', fit); }, []);
  const haptic = useCallback((kind, what) => {
    vibrate(kind); const now = performance.now();
    setLog((l) => (kind === 'tick' && l[0] && l[0].kind === 'tick' && now - l[0].t < 1500) ? [{ ...l[0], n: l[0].n + 1, what, t: now }, ...l.slice(1)] : [{ kind, what, n: 1, t: now, id: now + Math.random() }, ...l].slice(0, 9));
  }, []);
  const go = (u, tv, extra) => {
    setUse(u); setVals((v) => ({ ...v, [u]: { ...v[u], t: tv, last: tv == null ? 1185 : tv } })); setDemo(extra || null); setOpen(true); setRev((r) => r + 1);
    setSel(u + '-' + (extra ? 'typing' : tv));
  };
  const val = vals[use];
  const Screen = use === 'quest' ? QuestScreen : use === 'note' ? NoteScreen : PhotoScreen;
  const H = { light: ['●', 'Light'], tick: ['·', 'Tick'], medium: ['◉', 'Medium'], strong: ['⬤', 'Strong'] };
  const card = { padding: '14px 15px', borderRadius: 16, background: 'rgba(19,23,54,.7)', border: `1px solid ${C.border}` };
  const panel = { width: 290, flex: 'none', display: 'flex', flexDirection: 'column', gap: 16 };
  return (
    <div className="tp-root" style={{ minHeight: '100vh', background: 'radial-gradient(80% 50% at 10% 0%, #161232 0%, #07091A 60%)', display: 'flex', flexWrap: 'wrap', justifyContent: 'center', alignItems: 'flex-start', gap: 36, padding: '24px 28px 48px', fontFamily: SANS, color: C.text }}>
      <style>{CSS}</style>
      <div style={panel}>
        <div>
          <Eyebrow color={C.primary}>Storyni · Shared component</Eyebrow>
          <div style={{ marginTop: 8, font: `400 30px/1.08 ${SERIF}` }}>Time picker, <em style={{ color: C.primaryLight }}>the sky dial</em></div>
          <div style={{ marginTop: 10, font: `400 12.5px/1.6 ${SANS}`, color: C.muted }}>Drag the sun or moon for 5-minute steps, tap the big numbers to type, or use − / + for single minutes. Notes and photos also get a day row.</div>
        </div>
        {[['quest', 'Quest'], ['note', 'Journal note · with day'], ['photo', 'Photo · with day']].map(([u, lab]) => (
          <div key={u}>
            <Eyebrow style={{ padding: '0 8px 6px' }}>{lab}</Eyebrow>
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 4 }}>
              {TIMES.map(([tv, tl]) => { const k = u + '-' + tv, on = sel === k; return <button key={tl} onClick={() => go(u, tv)} style={{ padding: '7px 10px', borderRadius: 10, font: `600 12px ${SANS}`, color: on ? C.primary : C.text2, background: on ? 'rgba(242,149,32,.12)' : 'rgba(19,23,54,.5)' }}>{tl}</button>; })}
            </div>
          </div>
        ))}
        <div>
          <Eyebrow style={{ padding: '0 8px 6px' }}>More</Eyebrow>
          <button onClick={() => go('note', 1185, { editing: 'm', typed: '4' })} style={{ padding: '7px 10px', borderRadius: 10, font: `600 12px ${SANS}`, color: sel === 'note-typing' ? C.primary : C.text2, background: sel === 'note-typing' ? 'rgba(242,149,32,.12)' : 'rgba(19,23,54,.5)' }}>Typing the minutes</button>
        </div>
        <div style={{ ...card, display: 'flex', flexDirection: 'column', gap: 10 }}>
          {[['12-hour clock (phone setting)', h12, () => setH12(!h12)], ['Reduce motion', rm, () => setRM(!rm)]].map(([lab, on, fn]) => (
            <button key={lab} role="switch" aria-checked={on} onClick={fn} style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', font: `500 12.5px ${SANS}`, color: C.text }}>
              {lab}<span style={{ width: 36, height: 21, borderRadius: 11, background: on ? C.primary : 'rgba(174,172,183,.25)', position: 'relative' }}><span style={{ position: 'absolute', top: 2.5, left: on ? 17.5 : 2.5, width: 16, height: 16, borderRadius: 8, background: '#fff', transition: 'left 150ms' }} /></span>
            </button>
          ))}
        </div>
      </div>

      <div style={{ width: PHONE_W * scale, height: PHONE_H * scale, flex: 'none' }}>
        <div style={{ transform: `scale(${scale})`, transformOrigin: '0 0' }}>
          <div className={'tp-phone' + (rm ? ' tp-rm' : '')} style={{ position: 'relative', width: PHONE_W, height: PHONE_H, borderRadius: 50, overflow: 'hidden', background: C.bg, border: '1px solid rgba(174,172,183,.18)', boxShadow: '0 30px 80px rgba(0,0,0,.55)', fontFamily: SANS, color: C.text }}>
            <Screen val={val} h12={h12} open={() => { setDemo(null); setOpen(true); setRev((r) => r + 1); }} />
            {open && <TimeSheet key={use + rev} use={use} init={val} h12={h12} reduceMotion={rm} haptic={haptic} demo={demo}
              onCancel={() => { setOpen(false); setDemo(null); }}
              onDone={(r) => { haptic('strong', 'Done · ' + fmt(r.t, h12)); setVals((v) => ({ ...v, [use]: { t: r.t, day: r.day, last: r.last } })); setOpen(false); setDemo(null); }} />}
            <StatusBar />
          </div>
        </div>
      </div>

      <div style={panel}>
        <div style={card}>
          <Eyebrow color={C.primary}>Haptics</Eyebrow>
          <div style={{ marginTop: 4, font: `400 11px/1.5 ${SANS}`, color: C.muted }}>Shown here; also sent to <code style={{ font: `500 10px ${MONO}` }}>navigator.vibrate</code> on Android.</div>
          <div style={{ marginTop: 8, display: 'flex', flexDirection: 'column', gap: 5, minHeight: 120 }}>
            {log.length === 0 && <div style={{ font: `400 12px ${SANS}`, color: C.faint }}>Nothing yet — drag the sun.</div>}
            {log.map((h, i) => (
              <div key={h.id} style={{ display: 'flex', alignItems: 'center', gap: 9, opacity: 1 - i * 0.09 }}>
                <span style={{ width: 18, textAlign: 'center', color: h.kind === 'strong' ? C.primary : h.kind === 'tick' ? C.text2 : C.primaryLight, fontSize: h.kind === 'tick' ? 18 : 12 }}>{H[h.kind][0]}</span>
                <span style={{ font: `500 10px ${MONO}`, letterSpacing: '.06em', color: C.text2, width: 62 }}>{H[h.kind][1].toUpperCase()}{h.n > 1 ? ' ×' + h.n : ''}</span>
                <span style={{ flex: 1, font: `400 11.5px ${SANS}`, color: C.muted, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{h.what}</span>
              </div>
            ))}
          </div>
        </div>
        <div style={card}>
          <Eyebrow color={C.primary}>Saved value</Eyebrow>
          <div style={{ marginTop: 8, font: `400 22px ${SERIF}` }}>{fmt(val.t, h12)}</div>
          {use !== 'quest' && <div style={{ marginTop: 2, font: `500 11px ${MONO}`, color: C.muted }}>{DAYS[val.day].label.toUpperCase()}</div>}
        </div>
        <div style={card}>
          <Eyebrow color={C.primary}>Try</Eyebrow>
          <ul style={{ margin: '8px 0 0', paddingLeft: 16, font: `400 12px/1.6 ${SANS}`, color: C.text2 }}>
            <li>Drag across the sky: the sun sets at 20:00 and the moon takes over.</li>
            <li>Tap 19 or 45 and type, e.g. 2 1 4 0.</li>
            <li>Hold + to run through minutes.</li>
            <li>Keyboard: Tab to the dial, arrows ±5 min, Page Up/Down ±1 h.</li>
            <li>Turn on No time, then drag — the time comes back.</li>
          </ul>
        </div>
      </div>
    </div>
  );
}
window.TimePickerProto = TimePickerProto;
})();
