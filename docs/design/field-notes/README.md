# Field Notes — Storyni memory film

- **Spec:** `FIELD_NOTES_SPEC.md`
- **Prototype:** open `prototype/Field-Notes-prototype.html` (self-contained). The split version `prototype/index.html` loads `src/app.jsx` and needs a local server: `cd prototype && python3 -m http.server`, then open http://localhost:8000.
- **Reference video:** `reference/Field-Notes-reference-4-day-hike.mp4` (1080×1920, 30 fps, 70.0 s)
- **Re-render:** `npm i @napi-rs/canvas`, then `node tools/render-mp4.js hike out.mp4` (needs ffmpeg and python3 with numpy). `REDUCE=1` renders the reduce-motion version.
