class Component extends DCLogic {
  constructor(props) {
    super(props);
    this.state = { n: 18, grade: 'auto', range: 'plan', tier: 'high', playing: true, ready: false, ui: 0, audit: null, auditing: 0 };
    this.T = 0; this.lastR = -1; this.dirty = true; this.pct = null; this.belowSince = null; this.lastUi = 0;
    this.plan = SK.buildPlan(18, null);
    this.setCv = (el) => { if (el) { this.cv = el; this.dirty = true; } };
    this.setMeter = (el) => { if (el) this.mcv = el; };
    this.setStrip = (el) => { if (el) { this.scv = el; this.drawStrip(); } };
    this.toggle = () => { this.setState({ playing: !this.state.playing }); this.lastR = -1; if (this.meter) this.meter.reset(); };
    this.onScrub = (e) => { const v = Number(e.target.value); this.T = (v / 1000) * this.plan.total; this.dirty = true; if (this.meter) this.meter.reset(); this.belowSince = null; this.setState({ ui: this.state.ui + 1 }); };
    this.runAudit = () => this.audit();
  }
  componentDidMount() {
    this.alive = true; this.meter = SK.makeMeter(); this.last = performance.now();
    const fonts = (document.fonts && document.fonts.load) ? Promise.all(['700 40px SKHand', '500 40px SKHand', '700 16px "DM Sans"'].map((f) => document.fonts.load(f).catch(() => null))) : Promise.resolve();
    Promise.all([SK.loadAll(), fonts]).then(() => { if (!this.alive) return; this.dirty = true; this.setState({ ready: true }); });
    const tick = (now) => {
      if (!this.alive) return;
      const dt = Math.min(0.1, (now - this.last) / 1000); this.last = now;
      if (this.state.playing && this.state.ready) { this.T += dt; if (this.T >= this.plan.total) { this.T = 0; this.meter.reset(); this.belowSince = null; } }
      this.frame(now);
      this.raf = requestAnimationFrame(tick);
    };
    this.raf = requestAnimationFrame(tick);
  }
  componentWillUnmount() { this.alive = false; cancelAnimationFrame(this.raf); }
  env() { return { grade: this.state.grade, tier: this.state.tier }; }
  rebuild(patch) {
    const st = Object.assign({}, this.state, patch);
    const frac = this.T / this.plan.total;
    this.plan = SK.buildPlan(st.n, st.range === 'plan' ? null : st.range);
    this.T = Math.min(frac * this.plan.total, this.plan.total - 0.01); this.dirty = true; this.belowSince = null; if (this.meter) this.meter.reset();
    this.setState(Object.assign(patch, { audit: null }), () => this.drawStrip());
  }
  frame(now) {
    if (!this.cv || !this.state.ready) return;
    const playing = this.state.playing;
    if (!this.dirty && (!playing || this.T - this.lastR < 1 / 30 && this.T >= this.lastR)) return;
    let s = null; const doSample = playing;
    if (this.T < this.lastR) this.meter.reset();
    this.idx = SK.renderFrame(this.cv, this.plan, this.T, this.env(), doSample ? (c) => { s = this.meter.sample(c); } : null);
    this.lastR = this.T; this.dirty = false;
    if (doSample && s != null) { this.pct = s; if (s < SK.THRESH) { if (this.belowSince == null) this.belowSince = this.T; } else this.belowSince = null; }
    if (!playing) { this.pct = null; this.belowSince = null; }
    this.drawMeter();
    if (now - this.lastUi > 120) { this.lastUi = now; this.setState({ ui: this.state.ui + 1 }); }
  }
  drawMeter() {
    const c = this.mcv; if (!c) return; const x = c.getContext('2d'), w = c.width, h = c.height;
    x.clearRect(0, 0, w, h); x.fillStyle = '#EADCC6'; x.beginPath(); x.roundRect ? x.roundRect(0, 0, w, h, 6) : x.rect(0, 0, w, h); x.fill();
    const scale = (v) => Math.min(1, Math.log10(1 + v * 3) / Math.log10(1 + 30 * 3));
    const still = this.belowSince != null && this.T - this.belowSince > 1.5;
    if (this.pct != null) { x.fillStyle = still ? '#C8432E' : this.pct < SK.THRESH ? '#D99A2B' : '#2E8C84'; x.fillRect(0, 0, w * scale(this.pct), h); }
    x.fillStyle = '#3B2A20'; x.fillRect(w * scale(SK.THRESH) - 1, 0, 2, h);
  }
  audit() {
    if (this.state.auditing) return;
    const plan = this.plan, env = this.env(), fps = 30, nF = Math.floor(plan.total * fps), cv = document.createElement('canvas'); cv.width = SK.W; cv.height = SK.H;
    const m = SK.makeMeter(), vals = new Float32Array(nF); let f = 0;
    this.setState({ auditing: 1 });
    const step = () => {
      if (!this.alive || plan !== this.plan) { this.setState({ auditing: 0 }); return; }
      const end = Math.min(nF, f + 24);
      for (; f < end; f++) { let s = 0; SK.renderFrame(cv, plan, f / fps, env, (c) => { s = m.sample(c); }); vals[f] = s == null ? 100 : s; }
      if (f < nF) { this.setState({ auditing: Math.max(1, Math.round(f / nF * 100)) }); setTimeout(step, 0); return; }
      // runs below threshold
      let below = 0, longest = 0, run = 0, redFrames = 0; const red = new Uint8Array(nF);
      for (let i = 0; i < nF; i++) { if (vals[i] < SK.THRESH) { below++; run++; } else run = 0; if (run > longest) longest = run; }
      run = 0; for (let i = 0; i <= nF; i++) { if (i < nF && vals[i] < SK.THRESH) run++; else { if (run / fps > 1.5) for (let k = i - run; k < i; k++) { red[k] = 1; redFrames++; } run = 0; } }
      this.auditVals = vals; this.auditRed = red;
      this.setState({ auditing: 0, audit: { below: (below / nF * 100).toFixed(1), longest: (longest / fps).toFixed(2), red: (redFrames / fps).toFixed(1), pass: redFrames === 0 } }, () => this.drawStrip());
    };
    setTimeout(step, 0);
  }
  drawStrip() {
    const c = this.scv; if (!c) return; const x = c.getContext('2d'), w = c.width, h = c.height; x.clearRect(0, 0, w, h);
    const plan = this.plan;
    x.fillStyle = '#EADCC6'; x.fillRect(0, 0, w, h);
    if (this.auditVals && this.state.audit) {
      const v = this.auditVals, r = this.auditRed, n = v.length;
      for (let px = 0; px < w; px++) { const a = Math.floor(px / w * n), b = Math.max(a + 1, Math.floor((px + 1) / w * n)); let red = 0, low = 0;
        for (let k = a; k < b && k < n; k++) { if (r[k]) red = 1; if (v[k] < SK.THRESH) low = 1; }
        x.fillStyle = red ? '#C8432E' : low ? '#D99A2B' : '#2E8C84'; x.fillRect(px, 0, 1, h); }
    }
    x.fillStyle = 'rgba(59,42,32,0.55)'; plan.scenes.forEach((s, i) => { if (i) x.fillRect(Math.round(s.start / plan.total * w), 0, 1, h); });
  }
  renderVals() {
    const st = this.state, plan = this.plan, idx = SK.sceneAt(plan, this.T);
    const pill = (active) => ({ bg: active ? '#3B2A20' : '#FFFFFF', fg: active ? '#FBF1DE' : '#3B2A20', bd: active ? '#3B2A20' : '#DCC9AE' });
    const mkPills = (vals, labels, key, cb) => vals.map((v, i) => Object.assign({ label: labels[i], pick: () => cb(v) }, pill(st[key] === v)));
    const counts = mkPills([5, 12, 18, 30], ['5', '12', '18', '30'], 'n', (v) => this.rebuild({ n: v }));
    const grades = mkPills(['auto', 'sunrise', 'noon', 'golden', 'dusk'], ['Auto', 'Sunrise', 'Noon', 'Golden', 'Dusk'], 'grade', (v) => { this.dirty = true; this.setState({ grade: v, audit: null }, () => this.drawStrip()); });
    const ranges = mkPills(['plan', 'min', 'max'], ['Planner', 'Range min', 'Range max'], 'range', (v) => this.rebuild({ range: v }));
    const tiers = mkPills(['high', 'low'], ['High', 'Low'], 'tier', (v) => { this.dirty = true; this.setState({ tier: v }); });
    const TRN = { leak: 'light leak', flare: 'sun flare', flash: 'flash cut', splash: 'splash ripple' };
    const scenes = plan.scenes.map((s, i) => {
      const n = s.photos.length, active = i === idx;
      return {
        num: String(i + 1).padStart(2, '0'), name: s.name, beats: (+s.beats.toFixed(1)) + ' b', secs: s.dur.toFixed(1) + ' s',
        photos: n ? n + ' · ' + SK.band(n) : 'no photo', tin: s.tIn ? TRN[s.tIn] : 'first', carry: s.carryIn != null ? 'carries photo ' + (s.carryIn + 1) : s.balloonCarry ? 'carries balloon' : '',
        bg: active ? '#FFFFFF' : 'transparent', bd: active ? '#E46F55' : 'transparent', dot: active ? '#E46F55' : '#CDB89C',
        go: () => { this.T = s.start + (i ? SK.TR / 2 + 0.01 : 0); this.dirty = true; if (this.meter) this.meter.reset(); this.belowSince = null; this.setState({ ui: st.ui + 1 }); }
      };
    });
    const still = this.belowSince != null && this.T - this.belowSince > 1.5;
    const cur = plan.scenes[idx];
    const grade = cur && cur.type === 'day1' ? SK.gradeOf(cur, plan, st.grade) : null;
    const A = st.audit;
    return {
      setCv: this.setCv, setMeter: this.setMeter, setStrip: this.setStrip, toggle: this.toggle, onScrub: this.onScrub, runAudit: this.runAudit,
      playing: st.playing, paused: !st.playing, loading: !st.ready,
      scrub: Math.round(this.T / plan.total * 1000),
      tLabel: this.T.toFixed(1) + ' s', totalLabel: plan.total.toFixed(1) + ' s', beatLabel: 'beat ' + Math.floor(this.T / SK.BEAT + 1) + ' / ' + Math.round(plan.total / SK.BEAT),
      sceneLabel: cur ? cur.name + (grade ? ' · ' + grade : '') : '',
      counts, grades, ranges, tiers, scenes, checks: plan.checks.map((c) => ({ text: c.text, mark: c.ok ? '✓' : '✕', col: c.ok ? '#2E7A72' : '#B23A26' })),
      pctLabel: this.pct == null ? (st.playing ? '—' : 'paused') : this.pct.toFixed(1) + '% of pixels changed',
      meterState: this.pct == null ? 'Measures while playing' : still ? 'Still for more than 1.5 s' : this.pct < SK.THRESH ? 'Below threshold' : 'Moving',
      meterCol: still ? '#B23A26' : '#6E5442',
      auditBtn: st.auditing ? 'Auditing… ' + st.auditing + '%' : 'Run stillness audit',
      hasAudit: !!A, auditLine: A ? A.below + '% of frames below threshold · longest still run ' + A.longest + ' s' : '',
      auditVerdict: A ? (A.pass ? 'Pass: nothing is still for more than 1.5 s' : 'Fail: ' + A.red + ' s inside still runs over 1.5 s') : '',
      auditCol: A && A.pass ? '#2E7A72' : '#B23A26',
      thresh: SK.THRESH.toFixed(1) + '%'
    };
  }
}
