// Standalone player: the same engine as Main.dc.html, with plain DOM controls instead of the canvas runtime.
(function () {
  const $ = (id) => document.getElementById(id);
  const cv = $('film'), mcv = $('meter'), scv = $('strip');
  const st = { n: 18, grade: 'auto', range: 'plan', tier: 'high', playing: true, ready: false };
  let plan = SK.buildPlan(18, null), T = 0, last = performance.now(), lastR = -1, dirty = true, pct = null, belowSince = null, meter = SK.makeMeter();
  let auditVals = null, auditRed = null, auditing = false;
  const env = () => ({ grade: st.grade, tier: st.tier });
  const TRN = { leak: 'light leak', flare: 'sun flare', flash: 'flash cut', splash: 'splash ripple' };

  function pills(id, vals, labels, key, cb) {
    const el = $(id); el.innerHTML = '';
    vals.forEach((v, i) => { const b = document.createElement('button'); b.className = 'pill' + (st[key] === v ? ' on' : ''); b.textContent = labels[i]; b.onclick = () => cb(v); el.appendChild(b); });
  }
  function rebuild() {
    const frac = T / plan.total; plan = SK.buildPlan(st.n, st.range === 'plan' ? null : st.range);
    T = Math.min(frac * plan.total, plan.total - 0.01); dirty = true; belowSince = null; meter.reset(); auditVals = null; $('auditOut').textContent = ''; ui(); drawStrip();
  }
  function ui() {
    pills('counts', [5, 12, 18, 30], ['5', '12', '18', '30'], 'n', (v) => { st.n = v; rebuild(); });
    pills('grades', ['auto', 'sunrise', 'noon', 'golden', 'dusk'], ['Auto', 'Sunrise', 'Noon', 'Golden', 'Dusk'], 'grade', (v) => { st.grade = v; dirty = true; ui(); });
    pills('ranges', ['plan', 'min', 'max'], ['Planner', 'Range min', 'Range max'], 'range', (v) => { st.range = v; rebuild(); });
    pills('tiers', ['high', 'low'], ['High', 'Low'], 'tier', (v) => { st.tier = v; dirty = true; ui(); });
    $('checks').innerHTML = plan.checks.map((c) => '<div class="chk"><b style="color:' + (c.ok ? '#2E7A72' : '#B23A26') + '">' + (c.ok ? '✓' : '✕') + '</b> ' + c.text + '</div>').join('');
    const sl = $('scenes'); sl.innerHTML = '';
    plan.scenes.forEach((s, i) => {
      const b = document.createElement('button'); b.className = 'row'; b.dataset.i = i; const n = s.photos.length;
      b.innerHTML = '<span class="num">' + String(i + 1).padStart(2, '0') + '</span><span><b>' + s.name + '</b><br><small>' + (n ? n + ' · ' + SK.band(n) : 'no photo') + ' · in: ' + (s.tIn ? TRN[s.tIn] : 'first') + ' <span class="carry">' + (s.carryIn != null ? 'carries photo ' + (s.carryIn + 1) : s.balloonCarry ? 'carries balloon' : '') + '</span></small></span><span class="dur">' + (+s.beats.toFixed(1)) + ' b · ' + s.dur.toFixed(1) + ' s</span>';
      b.onclick = () => { T = s.start + (i ? SK.TR / 2 + 0.01 : 0); dirty = true; meter.reset(); belowSince = null; };
      sl.appendChild(b);
    });
  }
  function drawMeter() {
    const x = mcv.getContext('2d'), w = mcv.width, h = mcv.height; x.clearRect(0, 0, w, h); x.fillStyle = '#EADCC6'; x.fillRect(0, 0, w, h);
    const sc = (v) => Math.min(1, Math.log10(1 + v * 3) / Math.log10(91)), still = belowSince != null && T - belowSince > 1.5;
    if (pct != null) { x.fillStyle = still ? '#C8432E' : pct < SK.THRESH ? '#D99A2B' : '#2E8C84'; x.fillRect(0, 0, w * sc(pct), h); }
    x.fillStyle = '#3B2A20'; x.fillRect(w * sc(SK.THRESH) - 1, 0, 2, h);
    $('pct').textContent = pct == null ? (st.playing ? '—' : 'paused') : pct.toFixed(1) + '% of pixels changed';
    $('mstate').textContent = pct == null ? 'Measures while playing' : still ? 'Still for more than 1.5 s' : pct < SK.THRESH ? 'Below threshold' : 'Moving';
  }
  function drawStrip() {
    const x = scv.getContext('2d'), w = scv.width, h = scv.height; x.fillStyle = '#EADCC6'; x.fillRect(0, 0, w, h);
    if (auditVals) { const n = auditVals.length; for (let px = 0; px < w; px++) { const a = Math.floor(px / w * n), b = Math.max(a + 1, Math.floor((px + 1) / w * n)); let red = 0, low = 0; for (let k = a; k < b && k < n; k++) { if (auditRed[k]) red = 1; if (auditVals[k] < SK.THRESH) low = 1; } x.fillStyle = red ? '#C8432E' : low ? '#D99A2B' : '#2E8C84'; x.fillRect(px, 0, 1, h); } }
    x.fillStyle = 'rgba(59,42,32,0.55)'; plan.scenes.forEach((s, i) => { if (i) x.fillRect(Math.round(s.start / plan.total * w), 0, 1, h); });
  }
  function audit() {
    if (auditing) return; auditing = true; const p = plan, e = env(), fps = 30, nF = Math.floor(p.total * fps), c = document.createElement('canvas'); c.width = SK.W; c.height = SK.H;
    const m = SK.makeMeter(), vals = new Float32Array(nF); let f = 0;
    const step = () => {
      if (p !== plan) { auditing = false; $('audit').textContent = 'Run stillness audit'; return; }
      const end = Math.min(nF, f + 24); for (; f < end; f++) { let s = 0; SK.renderFrame(c, p, f / fps, e, (cc) => { s = m.sample(cc); }); vals[f] = s == null ? 100 : s; }
      if (f < nF) { $('audit').textContent = 'Auditing… ' + Math.round(f / nF * 100) + '%'; setTimeout(step, 0); return; }
      let below = 0, longest = 0, run = 0, redF = 0; const red = new Uint8Array(nF);
      for (let i = 0; i < nF; i++) { if (vals[i] < SK.THRESH) { below++; run++; } else run = 0; longest = Math.max(longest, run); }
      run = 0; for (let i = 0; i <= nF; i++) { if (i < nF && vals[i] < SK.THRESH) run++; else { if (run / fps > 1.5) for (let k = i - run; k < i; k++) { red[k] = 1; redF++; } run = 0; } }
      // longest still run per scene
      const per = p.scenes.map((s) => { let L = 0, r = 0; const a = Math.floor(s.start * fps), b = Math.floor((s.start + s.dur) * fps); for (let i = a; i < b && i < nF; i++) { if (vals[i] < SK.THRESH) { r++; L = Math.max(L, r); } else r = 0; } return s.name + ' ' + (L / fps).toFixed(2) + ' s'; });
      auditVals = vals; auditRed = red; auditing = false; $('audit').textContent = 'Run stillness audit';
      $('auditOut').innerHTML = '<b style="color:' + (redF ? '#B23A26' : '#2E7A72') + '">' + (redF ? 'Fail: ' + (redF / fps).toFixed(1) + ' s inside still runs over 1.5 s' : 'Pass: nothing is still for more than 1.5 s') + '</b><br>' + (below / nF * 100).toFixed(1) + '% of frames below threshold · longest still run ' + (longest / fps).toFixed(2) + ' s<br><small>' + per.join(' · ') + '</small>';
      drawStrip();
    };
    setTimeout(step, 0);
  }
  $('play').onclick = () => { st.playing = !st.playing; $('play').textContent = st.playing ? 'Pause' : 'Play'; lastR = -1; meter.reset(); };
  $('scrub').oninput = (e) => { T = Number(e.target.value) / 1000 * plan.total; dirty = true; meter.reset(); belowSince = null; };
  $('audit').onclick = audit;
  $('thresh').textContent = 'threshold ' + SK.THRESH.toFixed(1) + '%';
  ui(); drawStrip();
  Promise.all([SK.loadAll(), document.fonts.load('700 40px SKHand')]).then(() => { st.ready = true; dirty = true; });
  let lastUi = 0;
  function tick(now) {
    const dt = Math.min(0.1, (now - last) / 1000); last = now;
    if (st.playing && st.ready) { T += dt; if (T >= plan.total) { T = 0; meter.reset(); belowSince = null; } }
    if (st.ready && (dirty || (st.playing && (T - lastR >= 1 / 30 || T < lastR)))) {
      let s = null; if (T < lastR) meter.reset();
      const idx = SK.renderFrame(cv, plan, T, env(), st.playing ? (c) => { s = meter.sample(c); } : null); lastR = T; dirty = false;
      if (st.playing && s != null) { pct = s; if (s < SK.THRESH) { if (belowSince == null) belowSince = T; } else belowSince = null; }
      if (!st.playing) { pct = null; belowSince = null; }
      drawMeter();
      if (now - lastUi > 120) { lastUi = now; $('scrub').value = Math.round(T / plan.total * 1000); $('time').textContent = T.toFixed(1) + ' s / ' + plan.total.toFixed(1) + ' s';
        const cur = plan.scenes[idx]; $('cur').textContent = cur.name + (cur.type === 'day1' ? ' · ' + SK.gradeOf(cur, plan, st.grade) : '');
        document.querySelectorAll('.row').forEach((r) => r.classList.toggle('on', +r.dataset.i === idx)); }
    }
    requestAnimationFrame(tick);
  }
  requestAnimationFrame(tick);
  window.SKPlayer = { renderAt: (t) => { T = t; dirty = true; }, plan: () => plan };
})();
