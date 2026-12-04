// Render one still per scene (at a given progress) and a contact sheet
const fs = require('fs'); const path = require('path');
const { FN, film, createCanvas } = require('./node-env.js');
(async () => {
  const key = process.argv[2] || 'hike'; const at = parseFloat(process.argv[3] || '0.75'); const out = process.argv[4] || '/tmp/stills';
  fs.mkdirSync(out, { recursive: true });
  const f = await film(key); const cv = createCanvas(1080, 1920); const ctx = cv.getContext('2d');
  const sheet = createCanvas(270 * 6, 480 * Math.ceil(f.scenes.length / 6)); const sc = sheet.getContext('2d');
  f.scenes.forEach((s, i) => {
    const T = s.start + s.dur * at; FN.renderFrame(ctx, f, T, { reduce: process.env.REDUCE === '1' });
    fs.writeFileSync(path.join(out, `${key}_${String(i).padStart(2, '0')}_${s.type}.jpg`), cv.toBuffer('image/jpeg', 85));
    sc.drawImage(cv, (i % 6) * 270, Math.floor(i / 6) * 480, 270, 480);
    sc.fillStyle = '#000'; sc.fillRect((i % 6) * 270, Math.floor(i / 6) * 480, 140, 26); sc.fillStyle = '#fff'; sc.font = '18px sans-serif'; sc.fillText(i + ' ' + s.type, (i % 6) * 270 + 6, Math.floor(i / 6) * 480 + 19);
  });
  fs.writeFileSync(path.join(out, `${key}_sheet.jpg`), sheet.toBuffer('image/jpeg', 80));
  console.log('done', f.scenes.length);
})();
