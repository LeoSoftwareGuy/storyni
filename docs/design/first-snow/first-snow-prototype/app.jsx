/* First Snow — prototype player (React + JSX). Engine: engine.js → window.FirstSnow */
const { useState, useEffect, useRef, useMemo } = React;
const FS = window.FirstSnow;
const NAMES = { opening: 'Opening', list: 'The list', snowday: 'Day · one place', footprints: 'Day · footprints', hero: 'Hero · ice frame', frozen: 'Frozen photo', pair: 'Pair · frozen reveal', scattered: 'Scattered on snow', icicle: 'Icicle line', strip: 'Film strip', window: 'Frosted window', note: 'Note page', warm: 'Warm evening', finale: 'Finale · snowflake', ending: 'Ending' };
const FILMS = [['birthday', 'Winter birthday · 1 day · 15 photos'], ['ski', 'Ski week · 5 days · 35 photos'], ['norway', 'Norway road trip · 8 days · 60 photos']];
const fmt = s => { const m = Math.floor(s / 60), r = s - m * 60; return `${m}:${r < 10 ? '0' : ''}${r.toFixed(1)}`; };

function usePhotos() {
  const [films, setFilms] = useState(null);
  useEffect(() => { const urls = {}; FS.POOL.forEach(k => { urls[k] = `photos/${k}.jpg`; });
    const plates = {}; ['p01', 'p02', 'p03_pair', 'p03_single', 'p04', 'p05_trail', 'p05_clean', 'p06', 'p08_3', 'p08_4', 'p08_5', 'p09', 'p09_frost', 'p10'].forEach(k => { plates[k] = `plates/${k}.webp`; });
    Promise.all([FS.loadImages(urls), FS.loadFonts(), FS.loadPlates(plates)]).then(() => { const ex = FS.examples(); const f = {}; for (const k in ex) f[k] = FS.plan(ex[k]); setFilms(f); }); }, []);
  return films;
}

function Player({ films }) {
  const [key, setKey] = useState('ski');
  const [T, setT] = useState(0);
  const [playing, setPlaying] = useState(false);
  const [reduce, setReduce] = useState(false);
  const cv = useRef(null), clock = useRef({ base: 0, t0: 0, cur: 0 });
  const film = films[key];
  const draw = t => cv.current && FS.renderFrame(cv.current.getContext('2d'), t, film, { reduce });
  const seek = t => { clock.current = { base: t, t0: performance.now(), cur: t }; setT(t); draw(t); };
  useEffect(() => { seek(0); setPlaying(false); }, [key]);
  useEffect(() => { draw(clock.current.cur); }, [reduce]);
  useEffect(() => { if (!playing) return; let raf, last = 0; clock.current.base = clock.current.cur; clock.current.t0 = performance.now();
    const loop = now => { const c = clock.current; c.cur = c.base + (now - c.t0) / 1000; if (c.cur >= film.duration) { c.cur = film.duration - 1e-3; setPlaying(false); } draw(c.cur); if (now - last > 120) { last = now; setT(c.cur); } raf = requestAnimationFrame(loop); };
    raf = requestAnimationFrame(loop); return () => cancelAnimationFrame(raf); }, [playing, key, reduce]);
  const cur = film.scenes.reduce((a, s, i) => s.start <= T + 1e-3 ? i : a, 0);
  const savePng = () => { const a = document.createElement('a'); const c = document.createElement('canvas'); c.width = 1080; c.height = 1920; FS.renderFrame(c.getContext('2d'), clock.current.cur, film, { reduce }); a.href = c.toDataURL('image/png'); a.download = `first-snow-${key}-${clock.current.cur.toFixed(2)}s.png`; a.click(); };
  return (
    <div className="wrap">
      <div className="phone"><canvas ref={cv} width={540} height={960} aria-label="First Snow film" /></div>
      <div className="side">
        <div className="kicker">Storyni memory film template</div>
        <h1>First Snow</h1>
        <div className="pills">{FILMS.map(([k, l]) => <button key={k} className={k === key ? 'pill on' : 'pill'} onClick={() => setKey(k)}>{l}</button>)}</div>
        <div className="row">
          <button className="play" onClick={() => { if (!playing && clock.current.cur >= film.duration - .05) seek(0); setPlaying(!playing); }}>{playing ? 'Pause' : 'Play'}</button>
          <input type="range" min={0} max={film.duration} step={0.01} value={Math.min(T, film.duration)} onChange={e => { setPlaying(false); seek(+e.target.value); }} aria-label="Film time" />
          <span className="mono">{fmt(T)} / {fmt(film.duration)}</span>
        </div>
        <div className="row small">
          <label><input type="checkbox" checked={reduce} onChange={() => setReduce(!reduce)} /> Reduce motion</label>
          <span>{Math.round(film.bpm)} bpm · beat {film.beat.toFixed(2)} s</span>
          <button className="link" onClick={savePng}>Save frame (1080×1920)</button>
        </div>
        <div className="scenes">{film.scenes.map((s, i) => (
          <button key={i} className={i === cur ? 'scene on' : 'scene'} onClick={() => { setPlaying(false); seek(s.start + .01); }}>
            <span className="mono dim">{String(i + 1).padStart(2, '0')}</span>
            <span>{NAMES[s.type]}{s.big ? ` — ${s.big}` : s.dayLabel ? ` — ${s.dayLabel}` : ''}</span>
            <span className="mono dim">{fmt(s.start)}</span>
            <span className="dim">{s.type === 'finale' ? `all ${s.photos.length}` : s.photos ? `${s.photos.length} photo${s.photos.length > 1 ? 's' : ''}` : ''}{s.line ? ' · line' : ''}</span>
          </button>))}
        </div>
        <ul className="report">{film.report.map((r, i) => <li key={i} className={r.ok ? 'ok' : 'bad'}>{r.ok ? '✓' : '!'} {r.label}</li>)}</ul>
      </div>
    </div>);
}
function App() { const films = usePhotos(); return films ? <Player films={films} /> : <div className="loading">Loading photos and fonts…</div>; }
ReactDOM.createRoot(document.getElementById('root')).render(<App />);
