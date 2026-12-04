// Needs: npm i @napi-rs/canvas · ffmpeg on PATH · python3 with numpy
// Render a film to MP4: frames from the engine (pure function of T) piped to ffmpeg, music muxed in.
const { spawn, execFileSync } = require('child_process');
const { FN, film, createCanvas } = require('./node-env.js');
(async () => {
  const key = process.argv[2] || 'hike'; const out = process.argv[3] || `/tmp/${key}.mp4`; const fps = 30;
  const reduce = process.env.REDUCE === '1';
  const f = await film(key);
  const music = `/tmp/${key}_music.wav`;
  execFileSync('python3', [__dirname + '/music.py', String(f.duration), music, String(f.bpm)]);
  const cv = createCanvas(1080, 1920); const ctx = cv.getContext('2d');
  const ff = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '1080x1920', '-r', String(fps), '-i', '-', '-i', music,
    '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '21', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '160k', '-shortest', '-movflags', '+faststart', out], { stdio: ['pipe', 'inherit', 'inherit'] });
  const N = Math.round(f.duration * fps); const t0 = Date.now();
  for (let i = 0; i < N; i++) {
    FN.renderFrame(ctx, f, i / fps, { reduce });
    const buf = cv.data ? Buffer.from(cv.data()) : ctx.getImageData(0, 0, 1080, 1920).data;
    if (!ff.stdin.write(buf)) await new Promise(r => ff.stdin.once('drain', r));
    if (i % 300 === 0) console.log(`frame ${i}/${N}  ${((Date.now() - t0) / 1000).toFixed(0)}s`);
  }
  ff.stdin.end(); await new Promise(r => ff.on('close', r));
  console.log('wrote', out, f.duration.toFixed(2) + 's');
})();
