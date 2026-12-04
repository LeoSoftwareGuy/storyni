// Node harness: loads fonts + backgrounds and builds films with @napi-rs/canvas
const path = require('path');
const { createCanvas, loadImage, GlobalFonts } = require('@napi-rs/canvas');
const FN = require('../prototype/src/field-notes-engine.js');
const EX = require('../prototype/src/field-notes-examples.js');
const F = path.join(__dirname, '..', 'fonts');
GlobalFonts.registerFromPath(path.join(F, 'FieldHand-Caveat-500.ttf'), 'FN Hand');
GlobalFonts.registerFromPath(path.join(F, 'FieldHand-Caveat-700.ttf'), 'FN Hand Bold');
GlobalFonts.registerFromPath(path.join(F, 'FieldPencil-Neucha-400.ttf'), 'FN Pencil');
GlobalFonts.registerFromPath(path.join(F, 'FieldLabel-PlexMono-500.ttf'), 'FN Label');
GlobalFonts.registerFromPath(path.join(F, 'FieldStamp-Oswald-600.ttf'), 'FN Stamp');
async function loadAssets(dir = path.join(__dirname, '..', 'backgrounds', 'green')) {
  const a = {}; for (const k of Object.keys(FN.BG)) { const f = FN.BG[k].file; a[f] = await loadImage(path.join(dir, f)); } return a;
}
async function film(key, opts = {}) {
  const assets = await loadAssets();
  const f = FN.createFilm(EX[key], { bpm: opts.bpm || 96, assets, makeCanvas: (w, h) => createCanvas(w, h) });
  f.preload(); return f;
}
module.exports = { FN, EX, film, createCanvas, loadAssets };
