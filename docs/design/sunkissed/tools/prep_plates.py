"""Rebuild assets/plates and assets/cutouts from the 13 original 1536x2752 plates.

Usage: python3 prep_plates.py <folder with 01-opening-postcard.png ... 13-ending-dusk.png> <assets folder>

Plates are resized to 720x1290 JPEG. For plates 01, 06, 08 and 11 the foreground props are cut out
(colour thresholds + hand-drawn polygons, feathered) and the plate behind them is inpainted (OpenCV TELEA),
so the props can move at a different parallax depth (Rule 4).
"""
import cv2, numpy as np, sys, os, glob
SRC, DST = sys.argv[1], sys.argv[2]
OUT = os.path.join(DST, 'plates') + '/'
CUT = os.path.join(DST, 'cutouts') + '/'
os.makedirs(OUT, exist_ok=True); os.makedirs(CUT, exist_ok=True)
NAMES = {'f01_glasses': 'glasses', 'f01_lemon': 'lemon', 'f06_coffee': 'coffee', 'f08_camera': 'camera', 'f11_candle': 'candle'}
m = {}
for k in ['01','02','03','04','05','06','07','08','09','10','11','12','13']:
    hit = sorted(glob.glob(os.path.join(SRC, k + '-*.png')))
    if not hit: sys.exit('missing plate ' + k)
    m[k] = hit[0]
W,H=720,1290
imgs={}
for k,v in m.items():
    im=cv2.imread(v)
    im=cv2.resize(im,(W,H),interpolation=cv2.INTER_AREA)
    imgs[k]=im
def P(pts): return np.array([[int(x*W),int(y*H)] for x,y in pts],np.int32)
def save(k,im): cv2.imwrite(OUT+f'p{k}.jpg',im,[cv2.IMWRITE_JPEG_QUALITY,84])
def cut(k,mask,name):
    im=imgs[k]
    mask=cv2.GaussianBlur(mask,(0,0),1.6)
    hard=(mask>40).astype(np.uint8)*255
    dil=cv2.dilate(hard,np.ones((15,15),np.uint8))
    base=cv2.inpaint(im,dil,9,cv2.INPAINT_TELEA)
    x,y,w,h=cv2.boundingRect(hard)
    pad=8;x=max(0,x-pad);y=max(0,y-pad);w=min(W-x,w+2*pad);h=min(H-y,h+2*pad)
    rgba=np.dstack([im,mask])[y:y+h,x:x+w]
    cv2.imwrite(CUT+NAMES[name]+'.png',rgba)
    print(name,'rect',x/W,y/H,w/W,h/H)
    return base
# plate 01: sunglasses + lemon/mint
im=imgs['01'];hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
box=np.zeros((H,W),np.uint8);cv2.rectangle(box,(0,int(.075*H)),(int(.42*W),int(.315*H)),255,-1)
v=hsv[...,2];s=hsv[...,1];h=hsv[...,0]
sg=((v<105)|((h>75)&(h<100)&(s>70)))&(box>0)
sg=sg.astype(np.uint8)*255
sg=cv2.morphologyEx(sg,cv2.MORPH_CLOSE,np.ones((13,13),np.uint8))
sg=cv2.morphologyEx(sg,cv2.MORPH_OPEN,np.ones((9,9),np.uint8))
# fill holes
cnts,_=cv2.findContours(sg,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
cnts=sorted(cnts,key=cv2.contourArea)[-2:]
sgm=np.zeros_like(sg);cv2.drawContours(sgm,cnts,-1,255,-1)
box2=np.zeros((H,W),np.uint8);cv2.rectangle(box2,(int(.6*W),int(.69*H)),(W,int(.95*H)),255,-1)
lm=(((h>36)&(h<85)&(s>70)))&(box2>0)
lm=lm.astype(np.uint8)*255
lm=cv2.morphologyEx(lm,cv2.MORPH_OPEN,np.ones((3,3),np.uint8));lm=cv2.morphologyEx(lm,cv2.MORPH_CLOSE,np.ones((9,9),np.uint8))
cnts,_=cv2.findContours(lm,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
cnts=[c for c in cnts if cv2.contourArea(c)>600]
lmm=np.zeros_like(lm);cv2.circle(lmm,(int(.94*W),int(.772*H)),int(.128*W),255,-1)
imgs['01']=cut('01',sgm,'f01_glasses'); imgs['01']=cut('01',lmm,'f01_lemon')
# plate 06 iced coffee
mk=np.zeros((H,W),np.uint8)
cv2.fillPoly(mk,[P([(.335,0),(.665,0),(.66,.155),(.63,.175),(.5,.18),(.37,.175),(.345,.155)])],255)
imgs['06']=cut('06',mk,'f06_coffee')
# plate 08 camera
mk=np.zeros((H,W),np.uint8)
cv2.fillPoly(mk,[P([(.152,.795),(.36,.762),(.52,.735),(.6,.705),(.66,.697),(.78,.704),(.852,.792),(.852,.845),(.42,.935),(.38,.938),(.30,.928),(.155,.89)])],255)
imgs['08']=cut('08',mk,'f08_camera')
# plate 11 candle glass
mk=np.zeros((H,W),np.uint8)
cv2.fillPoly(mk,[P([(.392,.842),(.607,.842),(.605,.87),(.585,.958),(.57,.968),(.43,.968),(.415,.958),(.394,.87)])],255)
imgs['11']=cut('11',mk,'f11_candle')
for k in m: save(k,imgs[k])
