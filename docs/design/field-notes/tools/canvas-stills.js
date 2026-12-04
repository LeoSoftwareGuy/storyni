const fs = require('fs'); const { FN, film, createCanvas } = require('./node-env.js');
(async () => {
  const F = { hike: await film('hike'), fishing: await film('fishing'), roadtrip: await film('roadtrip') };
  const pick = [['opening', 'hike', 'opening', 0, 0.9], ['plan', 'hike', 'plan', 0, 0.95], ['route', 'hike', 'daytrans', 2, 0.92], ['camp', 'fishing', 'daytrans', 1, 0.8],
    ['chapter', 'hike', 'chapter', 0, 0.55], ['hero', 'hike', 'hero', 0, 0.9], ['lake', 'hike', 'lake', 0, 0.9], ['specimen', 'hike', 'specimen', 0, 0.95],
    ['filmstrip', 'fishing', 'filmstrip', 0, 0.5], ['note', 'hike', 'note', 0, 0.92], ['campfire', 'hike', 'campfire', 0, 0.85], ['roll', 'roadtrip', 'roll', 0, 0.95],
    ['finale', 'hike', 'finale', 0, 0.88], ['closing', 'hike', 'closing', 0, 0.86]];
  const cv = createCanvas(1080, 1920), ctx = cv.getContext('2d'), sm = createCanvas(720, 1280), sc = sm.getContext('2d');
  fs.mkdirSync('/home/claude/fn/canvas-stills', { recursive: true });
  for (const [name, fk, type, nth, p] of pick) {
    const f = F[fk]; const s = f.scenes.filter(s => s.type === type)[nth];
    FN.renderFrame(ctx, f, s.start + s.dur * p, {}); sc.drawImage(cv, 0, 0, 720, 1280);
    fs.writeFileSync(`/home/claude/fn/canvas-stills/fn-${name}.jpg`, sm.toBuffer('image/jpeg', 84));
  }
  console.log('ok');
})();
