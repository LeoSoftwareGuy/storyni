/* Field Notes — clickable prototype player (React, JSX).
 * Expects window.FieldNotes (engine), window.FieldNotesExamples and window.FN_ASSETS
 * ({ bg: {file: url}, music: url }) to be present before it mounts. */
const { useState, useEffect, useRef, useMemo, useCallback } = React;
const FN = window.FieldNotes, EX = window.FieldNotesExamples;

const TYPE_LABEL = {
  opening: 'Trailhead', plan: 'The plan', daytrans: 'Day transition', chapter: 'Clothesline chapter', hero: 'Hero', lake: 'Lake hero',
  specimen: 'Picnic blanket board', filmstrip: 'Film strip', note: 'Field notes page', campfire: 'Campfire', roll: 'Film roll', finale: 'Mosaic finale', closing: 'Closing',
};
const TYPE_COLOR = {
  opening: '#6d7f5a', plan: '#a47a43', daytrans: '#93392a', chapter: '#3f5a6b', hero: '#c08a3a', lake: '#55788f', specimen: '#7c8f4e',
  filmstrip: '#3b3530', note: '#1f3247', campfire: '#c2602d', roll: '#86735e', finale: '#b2883c', closing: '#4c6a48',
};
const fmt = s => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}.${Math.floor((s % 1) * 10)}`;

function useAssets() {
  const [assets, setAssets] = useState(null);
  useEffect(() => {
    let alive = true;
    const files = Object.entries(window.FN_ASSETS.bg);
    const fonts = Object.values(FN.FAM).map(f => document.fonts.load(`40px "${f}"`, 'AaЖж'));
    Promise.all([...fonts, ...files.map(([k, url]) => new Promise((res, rej) => { const im = new Image(); im.onload = () => res([k, im]); im.onerror = rej; im.src = url; }))])
      .then(r => { if (alive) setAssets(Object.fromEntries(r.filter(Array.isArray))); });
    return () => { alive = false; };
  }, []);
  return assets;
}

function App() {
  const assets = useAssets();
  const [filmKey, setFilmKey] = useState('hike');
  const [playing, setPlaying] = useState(false);
  const [T, setT] = useState(0);
  const [reduce, setReduce] = useState(false);
  const [music, setMusic] = useState(true);
  const canvasRef = useRef(null), audioRef = useRef(null), clock = useRef({ t0: 0, T0: 0 });

  const film = useMemo(() => {
    if (!assets) return null;
    const ex = EX.list.find(e => e.key === filmKey);
    const f = FN.createFilm(ex.mem, { bpm: 96, assets, makeCanvas: (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; } });
    f.preload(); return f;
  }, [assets, filmKey]);

  const draw = useCallback(t => { const cv = canvasRef.current; if (!cv || !film) return; FN.renderFrame(cv.getContext('2d'), film, t, { reduce, scale: cv.width / FN.W }); }, [film, reduce]);
  useEffect(() => { draw(T); }, [draw, T]);
  useEffect(() => { setT(0); setPlaying(false); }, [filmKey]);

  // the film clock drives everything; music is a separate track synced to it
  useEffect(() => {
    const a = audioRef.current;
    if (!playing || !film) { if (a) a.pause(); return; }
    clock.current = { t0: performance.now(), T0: T >= film.duration - 0.05 ? 0 : T };
    if (a && music) { a.currentTime = clock.current.T0 % a.duration || 0; a.volume = 0.7; a.play().catch(() => {}); }
    let raf;
    const tick = () => {
      const t = clock.current.T0 + (performance.now() - clock.current.t0) / 1000;
      if (t >= film.duration) { setT(film.duration - 0.001); setPlaying(false); return; }
      if (a && music && film.duration - t < 2.5) a.volume = Math.max(0, 0.7 * (film.duration - t) / 2.5);
      setT(t); raf = requestAnimationFrame(tick);
    };
    raf = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(raf);
  }, [playing, film, music]); // eslint-disable-line

  useEffect(() => { const a = audioRef.current; if (a && !music) a.pause(); }, [music]);

  if (!film) return <div className="loading">Loading backgrounds and fonts…</div>;
  const cur = film.scenes[FN.sceneAt(film, T)];
  const beatNo = Math.floor(T / film.beat);
  const seek = t => { setT(Math.max(0, Math.min(film.duration - 0.001, t))); if (playing) clock.current = { t0: performance.now(), T0: t }; const a = audioRef.current; if (a && playing && music) a.currentTime = t % (a.duration || 20); };
  const onBar = e => { const r = e.currentTarget.getBoundingClientRect(); seek(((e.clientX - r.left) / r.width) * film.duration); };
  const ex = EX.list.find(e => e.key === filmKey);

  return (
    <div className="app">
      <header>
        <div className="brand"><BalloonMark /> <span>Storyni</span> <em>Field Notes</em></div>
        <nav aria-label="Example films">
          {EX.list.map(e => (
            <button key={e.key} className={e.key === filmKey ? 'on' : ''} onClick={() => setFilmKey(e.key)}>
              <strong>{e.label}</strong><small>{e.sub}</small>
            </button>
          ))}
        </nav>
      </header>
      <main>
        <section className="stage">
          <div className="phone"><canvas ref={canvasRef} width={540} height={960} aria-label={`Field Notes film: ${ex.mem.name}`} /></div>
          <div className="transport">
            <button className="play" onClick={() => setPlaying(p => !p)} aria-label={playing ? 'Pause' : 'Play'}>{playing ? <PauseIcon /> : <PlayIcon />}</button>
            <div className="time"><b>{fmt(T)}</b> / {fmt(film.duration)}<span>beat {beatNo + 1} · bar {Math.floor(beatNo / 4) + 1}</span></div>
            <label className="tog"><input type="checkbox" checked={reduce} onChange={e => setReduce(e.target.checked)} /> Reduce motion</label>
            <label className="tog"><input type="checkbox" checked={music} onChange={e => setMusic(e.target.checked)} /> Music</label>
          </div>
          <div className="bar" onClick={onBar} role="slider" aria-label="Film time" aria-valuemin={0} aria-valuemax={Math.round(film.duration)} aria-valuenow={Math.round(T)} tabIndex={0}
            onKeyDown={e => { if (e.key === 'ArrowRight') seek(T + film.beat); if (e.key === 'ArrowLeft') seek(T - film.beat); if (e.key === ' ') { e.preventDefault(); setPlaying(p => !p); } }}>
            {film.scenes.map(s => <i key={s.i} style={{ left: `${(s.start / film.duration) * 100}%`, width: `${(s.dur / film.duration) * 100}%`, background: TYPE_COLOR[s.type] }} title={TYPE_LABEL[s.type]} />)}
            <b style={{ left: `${(T / film.duration) * 100}%` }} />
          </div>
          <p className="now">Now: <strong>{TYPE_LABEL[cur.type]}{cur.variant ? ` · ${cur.variant}` : ''}</strong> · {cur.beats} beats · {cur.dur.toFixed(2)} s{cur.photos ? ` · ${cur.photos.length} photo${cur.photos.length > 1 ? 's' : ''}` : ''}</p>
        </section>
        <aside>
          <h2>{ex.mem.name}</h2>
          <p className="meta">{ex.mem.dateLabel} · {ex.sub} · {film.scenes.length} scenes · {film.duration.toFixed(1)} s at {film.bpm} bpm</p>
          <ol className="scenes">
            {film.scenes.map(s => (
              <li key={s.i} className={s === cur ? 'cur' : ''}>
                <button onClick={() => seek(s.start + 0.01)}>
                  <span className="ix">{s.i + 1}</span><span className="sw" style={{ background: TYPE_COLOR[s.type] }} />
                  <span className="nm">{TYPE_LABEL[s.type]}{s.variant ? <em> {s.variant}</em> : null}{s.from ? <em> · day {s.from}{s.to !== s.from ? '–' + s.to : ''}</em> : null}</span>
                  <span className="dt">{s.beats}b · {s.dur.toFixed(1)}s</span>
                </button>
              </li>
            ))}
          </ol>
          <h3>Rhythm and content rules</h3>
          <ul className="checks">
            {film.checks.map(c => <li key={c.rule} className={c.ok ? 'ok' : 'bad'}><span aria-hidden="true">{c.ok ? '✓' : '✗'}</span> {c.rule}{c.note ? <em> · {c.note}</em> : null}</li>)}
          </ul>
          <p className="fine">Placeholder photos are drawn from each photo's time of day and kind. Every word on screen comes from the example memory's captions, notes, places and titles, or is a fixed label of the design.</p>
        </aside>
      </main>
      <audio ref={audioRef} src={window.FN_ASSETS.music} loop preload="auto" />
    </div>
  );
}
const PlayIcon = () => <svg width="22" height="22" viewBox="0 0 24 24" aria-hidden="true"><path d="M7 4.5v15l12-7.5z" fill="currentColor" /></svg>;
const PauseIcon = () => <svg width="22" height="22" viewBox="0 0 24 24" aria-hidden="true"><path d="M6.5 4.5h4v15h-4zM13.5 4.5h4v15h-4z" fill="currentColor" /></svg>;
const BalloonMark = () => (
  <svg width="26" height="30" viewBox="0 0 26 30" aria-hidden="true" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" strokeLinejoin="round">
    <path d="M13 2C21 2 22 11 15.6 18.5L15 20h-4l-.6-1.5C4 11 5 2 13 2z" /><path d="M13 2c3 4 3 10 .8 18M13 2c-3 4-3 10-.8 18M6.5 9.5Q13 11 19.5 9.5" />
    <path d="M11.2 20.2l.1 3.3M14.8 20.2l-.1 3.3" /><rect x="10.5" y="23.5" width="5" height="3.6" rx=".6" />
  </svg>
);

ReactDOM.createRoot(document.getElementById('root')).render(<App />);
