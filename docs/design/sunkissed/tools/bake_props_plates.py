"""Rebuild Sunkissed's plates 01, 06, 08 and 11 with their props baked in (#594).

Usage: python bake_props_plates.py <folder with 01-opening-postcard.png ...> <out plates folder> [q]

Since #570 every prop (glasses, lemon, iced coffee, camera, candle) sits at parallax depth 1.0, so a separate
cut-out adds nothing, and on the phone the coffee's cut-out showed over the inpainting smear (a doubled glass).
These four plates are now the 1536 x 2752 originals, props and all, resized to 1440 x 2580 (INTER_AREA) and saved
as WebP q82 (method 6), the settings `rebuild_plates_hires.py` uses for every plate. No inpainting, no cut-outs.
The other plates are unchanged. Needs numpy, opencv-python-headless and pillow (WebP).
"""
import glob, os, sys
import cv2
from PIL import Image

SRC, OUT = sys.argv[1], sys.argv[2]
Q = int(sys.argv[3]) if len(sys.argv) > 3 else 82
W, H = 1440, 2580
OW, OH = 1536, 2752

os.makedirs(OUT, exist_ok=True)
for k in ['01', '06', '08', '11']:
    hit = sorted(glob.glob(os.path.join(SRC, k + '-*.png')))
    if not hit:
        sys.exit('missing plate ' + k)
    img = cv2.imread(hit[0])
    assert img.shape[:2] == (OH, OW), (hit[0], img.shape)
    plate = cv2.resize(img, (W, H), interpolation=cv2.INTER_AREA)
    path = os.path.join(OUT, 'p%s.webp' % k)
    Image.fromarray(cv2.cvtColor(plate, cv2.COLOR_BGR2RGB)).save(path, 'WEBP', quality=Q, method=6)
    print('p%s: %s -> %s, %d bytes' % (k, os.path.basename(hit[0]), path, os.path.getsize(path)))
print('done')
