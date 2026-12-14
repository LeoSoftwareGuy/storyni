"""Rebuild Sunkissed's plates and cut-outs at 1440 px wide (#551, PR 2).

Usage: python rebuild_plates_hires.py <folder with 01-opening-postcard.png ...> <720 assets folder> <out folder>

  <720 assets folder>  the export's assets (plates/p01.jpg ..., cutouts/*.png), 720 x 1290: the plates
                       with their props removed and the gap inpainted (made by prep_plates.py).
  <out folder>         receives plates/pNN.webp (1440 x 2580) and cutouts/<name>.webp (2x the 720 ones).

Each plate is the 1536 x 2752 original resized to 1440. On plates 01, 06, 08 and 11, where props are drawn
as separate cut-outs, the original still shows the prop; there the inpainted 720 plate (upscaled) is blended in,
only where it differs from the original (the removed prop plus its inpainting margin), inside the cut-out's
rect + 24 px, feathered. That area is under the cut-out, so its softness never shows.
Cut-outs are cropped from the 1440 original at 2x their 720 rect, with the 720 alpha upscaled.
Needs numpy, opencv-python-headless and pillow (WebP).
"""
import glob, os, sys
import cv2, numpy as np
from PIL import Image

SRC, ASSETS, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
W, H = 1440, 2580
LW, LH = 720, 1290
WEBP_Q = 82
CUTS = {  # name: (plate, x, y, w, h fractions of the frame)
    'glasses': ('01', 0.0, 0.0667, 0.4319, 0.2566),
    'lemon': ('01', 0.7986, 0.6930, 0.2014, 0.1574),
    'coffee': ('06', 0.3208, 0.0, 0.3583, 0.1946),
    'camera': ('08', 0.1375, 0.6891, 0.7292, 0.2574),
    'candle': ('11', 0.3778, 0.8341, 0.2444, 0.1419),
}
os.makedirs(OUT + '/plates', exist_ok=True)
os.makedirs(OUT + '/cutouts', exist_ok=True)

def save_webp(path, arr_bgr, alpha=None, q=WEBP_Q):
    rgb = cv2.cvtColor(arr_bgr, cv2.COLOR_BGR2RGB)
    if alpha is not None:
        im = Image.fromarray(np.dstack([rgb, alpha]), 'RGBA')
        im.save(path, 'WEBP', quality=90, alpha_quality=95, method=6)
    else:
        Image.fromarray(rgb).save(path, 'WEBP', quality=q, method=6)

def rect_px(fx, fy, fw, fh, margin):
    x0 = max(0, int(round(fx * LW)) * 2 - margin); y0 = max(0, int(round(fy * LH)) * 2 - margin)
    x1 = min(W, int(round((fx + fw) * LW)) * 2 + margin); y1 = min(H, int(round((fy + fh) * LH)) * 2 + margin)
    return x0, y0, x1, y1

hi = {}
for k in ['%02d' % i for i in range(1, 14)]:
    hit = sorted(glob.glob(os.path.join(SRC, k + '-*.png')))
    if not hit: sys.exit('missing plate ' + k)
    hi[k] = cv2.resize(cv2.imread(hit[0]), (W, H), interpolation=cv2.INTER_AREA)

plates = {}
for k, im in hi.items():
    jpg = cv2.imread(os.path.join(ASSETS, 'plates', 'p' + k + '.jpg'))
    out = im
    rects = [v for v in CUTS.values() if v[0] == k]
    if rects:
        inp = cv2.resize(jpg, (W, H), interpolation=cv2.INTER_CUBIC)
        lo = cv2.resize(im, (LW, LH), interpolation=cv2.INTER_AREA)
        diff = cv2.GaussianBlur(cv2.absdiff(lo, jpg), (0, 0), 1.5).max(axis=2)
        changed = (diff > 26).astype(np.uint8) * 255
        changed = cv2.morphologyEx(changed, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
        changed = cv2.dilate(changed, np.ones((9, 9), np.uint8))
        m = cv2.resize(changed, (W, H), interpolation=cv2.INTER_LINEAR)
        zone = np.zeros((H, W), np.uint8)
        for _, fx, fy, fw, fh in rects:
            x0, y0, x1, y1 = rect_px(fx, fy, fw, fh, 24)
            zone[y0:y1, x0:x1] = 255
        m = cv2.GaussianBlur(cv2.bitwise_and(m, zone), (0, 0), 6).astype(np.float32)[..., None] / 255.0
        out = (im.astype(np.float32) * (1 - m) + inp.astype(np.float32) * m).round().astype(np.uint8)
    plates[k] = out
    save_webp(OUT + '/plates/p%s.webp' % k, out)

for name, (k, fx, fy, fw, fh) in CUTS.items():
    lo = cv2.imread(os.path.join(ASSETS, 'cutouts', name + '.png'), cv2.IMREAD_UNCHANGED)
    x = int(round(fx * LW)); y = int(round(fy * LH)); h, w = lo.shape[:2]
    a = cv2.resize(lo[..., 3], (w * 2, h * 2), interpolation=cv2.INTER_CUBIC)
    a = np.clip(cv2.GaussianBlur(a, (0, 0), 0.8), 0, 255).astype(np.uint8)
    rgb = hi[k][y * 2:y * 2 + h * 2, x * 2:x * 2 + w * 2]
    assert rgb.shape[:2] == a.shape[:2], (name, rgb.shape, a.shape)
    save_webp(OUT + '/cutouts/%s.webp' % name, rgb, a)
    print(name, w * 2, h * 2)
print('done')
