"""Rebuild Sunkissed's plates and cut-outs at 1440 px wide (#551).

Usage: python rebuild_plates_hires.py <folder with 01-opening-postcard.png ...> <export assets folder> <out folder>

  <export assets folder>  the design export's `assets` (only `cutouts/*.png` is read, for each prop's alpha and
                          rect; its 720 px inpainted plates are NOT used).
  <out folder>            receives plates/pNN.webp (1440 x 2580) and cutouts/<name>.webp (2x the export's).

Every plate is the 1536 x 2752 original resized to 1440. On plates 01, 06, 08 and 11 the props are drawn as
separate cut-outs at their own parallax depth, so the plate under each prop must be clean. For each prop:
  1. mask = the cut-out's alpha (upscaled to the original's size) dilated by 8 px. A prop that moves under parallax
     only ever uncovers its own footprint, so that is all that must be clean; `max_shift_px` (the largest plate-to-
     prop shift the scenes' cameras cause) is computed and printed, and `SK_MARGIN=shift` dilates by it too. That was
     tried and rejected: it fills a ring up to 140 px wide with smooth inpaint that shows even at rest;
  2. that area is re-inpainted on the 1536 px original (Telea), then given matching grain: noise with the std of
     the surrounding pixels' fine detail, smoothed along the direction of the surrounding texture (wood grain).
No upscaling of lower-resolution art. Needs numpy, opencv-python-headless and pillow (WebP).
"""
import math, glob, os, sys
import cv2, numpy as np
from PIL import Image

SRC, ASSETS, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
W, H = 1440, 2580
OW, OH = 1536, 2752
LW, LH = 720, 1290
FW, FH = 540.0, 960.0  # the engine's logical frame
MARGIN = os.environ.get('SK_MARGIN', 'edge')  # 'edge': alpha + 8 px; 'shift': alpha + camera shift + 8 px
WEBP_Q = {'default': 82}  # per-plate overrides: {'03': 90}
if len(sys.argv) > 4:
    for kv in sys.argv[4].split(','):
        k, v = kv.split('=')
        WEBP_Q[k] = int(v)
CUTS = {  # name: (plate, depth f, x, y, w, h fractions of the frame)
    'glasses': ('01', 1.10, 0.0, 0.0667, 0.4319, 0.2566),
    'lemon': ('01', 1.08, 0.7986, 0.6930, 0.2014, 0.1574),
    'coffee': ('06', 1.12, 0.3208, 0.0, 0.3583, 0.1946),
    'camera': ('08', 1.06, 0.1375, 0.6891, 0.7292, 0.2574),
    'candle': ('11', 1.10, 0.3778, 0.8341, 0.2444, 0.1419),
}

def lerp(a, b, t): return a + (b - a) * t
def sat(x): return max(0.0, min(1.0, x))
def seg(u, a, b): return sat((u - a) / (b - a))
def io(t): return 4 * t * t * t if t < 0.5 else 1 - pow(-2 * t + 2, 3) / 2

def clamp_cam(s, cx, cy):
    m = 0.5 / s
    return s, max(m, min(1 - m, cx)), max(m, min(1 - m, cy))

def cameras(scene):
    """Every camera (s, cx, cy) a scene can show, with its small sways at both extremes."""
    for i in range(0, 101):
        q = i / 100
        if scene == 'open':
            k = io(seg(q, 0, 0.5))
            for sw in (-0.01, 0, 0.01):
                yield clamp_cam(lerp(1.6, 1.04, k) + q * 0.09, lerp(0.82, 0.5, k) + sw, lerp(0.79, 0.5, k) - q * 0.02)
        elif scene == 'pair':
            for sw in (-0.008, 0, 0.008):
                yield clamp_cam(1.16 + q * 0.03, lerp(0.4, 0.6, q), 0.47 + sw)
        elif scene == 'montage':
            for sw in (-0.015, 0, 0.015):
                yield clamp_cam(1.05 + q * 0.09, 0.5 + sw, 0.5)
        elif scene == 'night':
            p = (io(q) + q) / 2
            for sw in (-0.01, 0, 0.01):
                yield clamp_cam(lerp(1.3, 1.06, p), 0.5 + sw, lerp(0.78, 0.4, p))

SCENES = {'glasses': ['open'], 'lemon': ['open'], 'coffee': ['pair'], 'camera': ['montage'], 'candle': ['night']}

def max_shift_px(name):
    """The largest distance (frame px) between a point of the plate and the same point of the prop, while
    either is on screen. The prop at depth f sees s' = 1 + (s-1) f and c' = .5 + (c-.5) f."""
    _, f, fx, fy, fw, fh = CUTS[name]
    best = 0.0
    for scene in SCENES[name]:
        for s, cx, cy in cameras(scene):
            s2, cx2, cy2 = 1 + (s - 1) * f, 0.5 + (cx - 0.5) * f, 0.5 + (cy - 0.5) * f
            for gx in range(0, 11):
                for gy in range(0, 11):
                    x = fx + fw * gx / 10; y = fy + fh * gy / 10
                    px, py = (x - cx) * s * FW + FW / 2, (y - cy) * s * FH + FH / 2
                    qx, qy = (x - cx2) * s2 * FW + FW / 2, (y - cy2) * s2 * FH + FH / 2
                    onscreen = (-20 < px < FW + 20 and -20 < py < FH + 20) or (-20 < qx < FW + 20 and -20 < qy < FH + 20)
                    if onscreen: best = max(best, math.hypot(px - qx, py - qy))
    return best

os.makedirs(OUT + '/plates', exist_ok=True)
os.makedirs(OUT + '/cutouts', exist_ok=True)

def save_webp(path, arr_bgr, alpha=None, q=82):
    rgb = cv2.cvtColor(arr_bgr, cv2.COLOR_BGR2RGB)
    if alpha is not None:
        Image.fromarray(np.dstack([rgb, alpha]), 'RGBA').save(path, 'WEBP', quality=90, alpha_quality=95, method=6)
    else:
        Image.fromarray(rgb).save(path, 'WEBP', quality=q, method=6)

orig = {}
for k in ['%02d' % i for i in range(1, 14)]:
    hit = sorted(glob.glob(os.path.join(SRC, k + '-*.png')))
    if not hit: sys.exit('missing plate ' + k)
    orig[k] = cv2.imread(hit[0])
    assert orig[k].shape[:2] == (OH, OW), orig[k].shape

def prop_alpha_full(name):
    """The cut-out's alpha, in the original's pixel space (a full-size mask)."""
    lo = cv2.imread(os.path.join(ASSETS, 'cutouts', name + '.png'), cv2.IMREAD_UNCHANGED)
    _, f, fx, fy, fw, fh = CUTS[name]
    x = int(round(fx * LW)); y = int(round(fy * LH)); h, w = lo.shape[:2]
    k = OW / LW
    a = cv2.resize(lo[..., 3], (int(round(w * k)), int(round(h * k))), interpolation=cv2.INTER_CUBIC)
    full = np.zeros((OH, OW), np.uint8)
    X, Y = int(round(x * k)), int(round(y * k))
    hh, ww = min(a.shape[0], OH - Y), min(a.shape[1], OW - X)
    full[Y:Y + hh, X:X + ww] = a[:hh, :ww]
    return full

def grain_for(img, mask, ring):
    """Noise with the fine-detail std of `ring`, smoothed along the ring's dominant texture direction."""
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY).astype(np.float32)
    detail = gray - cv2.GaussianBlur(gray, (0, 0), 2.0)
    std = float(detail[ring > 0].std())
    gx = np.abs(cv2.Sobel(cv2.GaussianBlur(gray, (0, 0), 1.5), cv2.CV_32F, 1, 0))[ring > 0].mean()
    gy = np.abs(cv2.Sobel(cv2.GaussianBlur(gray, (0, 0), 1.5), cv2.CV_32F, 0, 1))[ring > 0].mean()
    rng = np.random.default_rng(551)
    n = rng.standard_normal(gray.shape).astype(np.float32)
    # Streaks run along the weaker gradient: strong x-gradient = vertical grain.
    sx, sy = (0.7, 4.0) if gx > gy else (4.0, 0.7)
    n = cv2.GaussianBlur(n, (0, 0), sigmaX=sx, sigmaY=sy)
    n = n / (n.std() + 1e-6) * std
    return n, std

def clean_plate(k):
    img = orig[k]
    names = [n for n, v in CUTS.items() if v[0] == k]
    if not names: return img
    out = img.copy()
    for name in names:
        shift = max_shift_px(name)
        r = (int(math.ceil(shift * OW / FW)) if MARGIN == 'shift' else 0) + 8  # in original px
        alpha = prop_alpha_full(name)
        hard = (alpha > 16).astype(np.uint8) * 255
        # Fill holes and join slivers before growing.
        hard = cv2.morphologyEx(hard, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (15, 15)))
        mask = cv2.dilate(hard, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1)))
        x, y, w, h = cv2.boundingRect(mask)
        pad = 40
        x0, y0, x1, y1 = max(0, x - pad), max(0, y - pad), min(OW, x + w + pad), min(OH, y + h + pad)
        crop = out[y0:y1, x0:x1]; m = mask[y0:y1, x0:x1]
        filled = cv2.inpaint(crop, m, 9, cv2.INPAINT_TELEA)
        ring = cv2.dilate(m, np.ones((61, 61), np.uint8)) & ~cv2.dilate(m, np.ones((9, 9), np.uint8))
        n, std = grain_for(crop, m, ring)
        filled = filled.astype(np.float32) + n[..., None]
        soft = cv2.GaussianBlur(m, (0, 0), 3).astype(np.float32)[..., None] / 255.0
        res = crop.astype(np.float32) * (1 - soft) + filled * soft
        out[y0:y1, x0:x1] = np.clip(res, 0, 255).astype(np.uint8)
        print('%s: shift %.1f frame px -> dilation %d px, mask bbox %s, grain std %.2f' % (name, shift, r, (x, y, w, h), std))
    return out

hi = {k: cv2.resize(v, (W, H), interpolation=cv2.INTER_AREA) for k, v in orig.items()}
for k in orig:
    plate = cv2.resize(clean_plate(k), (W, H), interpolation=cv2.INTER_AREA)
    save_webp(OUT + '/plates/p%s.webp' % k, plate, q=WEBP_Q.get(k, WEBP_Q['default']))

for name, (k, f, fx, fy, fw, fh) in CUTS.items():
    lo = cv2.imread(os.path.join(ASSETS, 'cutouts', name + '.png'), cv2.IMREAD_UNCHANGED)
    x = int(round(fx * LW)); y = int(round(fy * LH)); h, w = lo.shape[:2]
    a = cv2.resize(lo[..., 3], (w * 2, h * 2), interpolation=cv2.INTER_CUBIC)
    a = np.clip(cv2.GaussianBlur(a, (0, 0), 0.8), 0, 255).astype(np.uint8)
    rgb = hi[k][y * 2:y * 2 + h * 2, x * 2:x * 2 + w * 2]  # the prop, from the unretouched original
    assert rgb.shape[:2] == a.shape[:2], (name, rgb.shape, a.shape)
    save_webp(OUT + '/cutouts/%s.webp' % name, rgb, a)
print('done')
