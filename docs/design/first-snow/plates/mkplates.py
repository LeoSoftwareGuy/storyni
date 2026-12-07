import cv2, numpy as np, json
S=1080/768; OY=7.5
def load(i): return cv2.imread(f'/home/claude/fs/refs/{i:02d}.png')
def big(img): # 768x1376 -> 1080x1920 (crop 7px)
    b=cv2.resize(img,(1080,int(round(1376*S))),interpolation=cv2.INTER_LANCZOS4); y=int(round(OY)); return b[y:y+1920]
def P(pts): return np.array([[x*S, y*S-OY] for x,y in pts],np.float32)
def rect(x0,y0,x1,y1): return [(x0,y0),(x1,y0),(x1,y1),(x0,y1)]
def mask_of(shapes,grow=0, ell=None):
    m=np.zeros((1920,1080),np.uint8)
    for s in shapes: cv2.fillPoly(m,[P(s).astype(np.int32)],255)
    for e in (ell or []): cv2.ellipse(m,(int(e[0]*S),int(e[1]*S-OY)),(int(e[2]*S),int(e[3]*S)),e[4] if len(e)>4 else 0,0,360,255,-1)
    if grow: m=cv2.dilate(m,np.ones((grow*2+1,grow*2+1),np.uint8))
    return m
def inpaint(img,m,donor=None,down=4,noise=1.0):
    h,w=img.shape[:2]; sm=cv2.resize(img,(w//down,h//down),interpolation=cv2.INTER_AREA); mm=cv2.resize(m,(w//down,h//down),interpolation=cv2.INTER_NEAREST); mm=cv2.dilate(mm,np.ones((3,3),np.uint8))
    f=cv2.inpaint(sm,mm,9,cv2.INPAINT_TELEA); f=cv2.GaussianBlur(f,(0,0),2.5); f=cv2.resize(f,(w,h),interpolation=cv2.INTER_CUBIC).astype(np.float32)
    if donor is not None: # add high-frequency texture from a clean region
        x0,y0,x1,y1=[int(v) for v in donor]; patch=img[y0:y1,x0:x1].astype(np.float32); hp=patch-cv2.GaussianBlur(patch,(0,0),6)
        reps=(h//hp.shape[0]+2, w//hp.shape[1]+2); tile=np.tile(hp,(reps[0],reps[1],1))[:h,:w]; f+=tile*noise
    a=cv2.GaussianBlur(m.astype(np.float32)/255,(0,0),3)[...,None]
    return np.clip(img*(1-a)+f*a,0,255).astype(np.uint8)
def shiftfill(img,m,dy):
    dyp=int(dy*S); src=np.roll(img,-dyp,axis=0).astype(np.float32); a=cv2.GaussianBlur(m.astype(np.float32)/255,(0,0),8)[...,None]
    return np.clip(img*(1-a)+src*a,0,255).astype(np.uint8)
def holes(img,m,feather=1.5):
    a=255-m; a=cv2.GaussianBlur(a,(0,0),feather) if feather else a
    out=cv2.cvtColor(img,cv2.COLOR_BGR2BGRA); out[...,3]=a; return out
O='/home/claude/fs/plates/'; meta={}
def D(x0,y0,x1,y1): return (x0*S,y0*S-OY,x1*S,y1*S-OY)

# 04 opening: remove "Day 3" + "Market night"
im=big(load(4)); m=mask_of([rect(155,870,615,1140),rect(245,1155,525,1222)],grow=4)
cv2.imwrite(O+'p04.jpg',inpaint(im,m,donor=D(560,700,760,860),noise=.9),[cv2.IMWRITE_JPEG_QUALITY,90])
# 05 footprints: texts; trail
TR=[(5,1385),(45,1290),(90,1180),(135,1060),(175,960),(215,860),(250,770),(285,700),(320,640),(370,575),(420,525),(470,480),(520,442)]
im=big(load(5)); mt=mask_of([rect(60,80,290,185),rect(528,505,660,580),rect(115,1245,300,1312)],grow=5)
p05=inpaint(im,mt,donor=D(300,850,520,1050)); cv2.imwrite(O+'p05_trail.jpg',p05,[cv2.IMWRITE_JPEG_QUALITY,90])
mtr=np.zeros((1920,1080),np.uint8); cv2.polylines(mtr,[P(TR).astype(np.int32)],False,255,int(80))
cv2.imwrite(O+'p05_clean.jpg',inpaint(p05,mtr,donor=D(300,850,520,1050),down=2),[cv2.IMWRITE_JPEG_QUALITY,90])
meta['trail']=P(TR).round(1).tolist()
# 02 hero: hole in frame, text removed
im=big(load(2)); im=inpaint(im,mask_of([rect(195,1048,570,1092),rect(340,1102,425,1138)],grow=4),donor=D(300,1150,500,1300))
H2=rect(186,438,583,937); cv2.imwrite(O+'p02.png',holes(im,mask_of([H2]))); meta['hero']=P(H2).round(1).tolist()
# 03 pair: holes on both prints, strip text removed, shards removed; single: everything removed
im=big(load(3)); L=rect(62,388,371,966); Rr=rect(394,384,713,971)
im2=inpaint(im,mask_of([rect(170,1008,262,1036),rect(470,1008,640,1036)],grow=3),donor=D(70,1005,160,1038),noise=.3)
im2=inpaint(im2,mask_of([rect(440,968,690,1115)],grow=4),donor=D(100,1100,700,1300))
cv2.imwrite(O+'p03_pair.png',holes(im2,mask_of([L,Rr]),0)); meta['pair']=[P(L).round(1).tolist(),P(Rr).round(1).tolist()]; meta['pairStrips']=[P(rect(62,1003,370,1041)).round(1).tolist(),P(rect(398,1003,707,1041)).round(1).tolist()]
sg=inpaint(im,mask_of([rect(50,375,725,1120)],grow=6),donor=D(60,1150,700,1370),down=8,noise=1)
cv2.imwrite(O+'p03_single.jpg',sg,[cv2.IMWRITE_JPEG_QUALITY,90])
# 08 icicles: photo holes, captions removed; 3/4/5 slot variants
im=big(load(8))
SL=[[(0,588),(122,603),(110,812),(0,800)],[(133,628),(300,644),(293,838),(126,826)],[(321,650),(478,650),(480,842),(322,842)],[(495,638),(656,628),(662,830),(510,834)],[(664,600),(768,592),(768,800),(679,808)]]
CAP=[rect(0,806,70,842),rect(165,836,240,866),rect(370,846,445,876),rect(545,824,632,858),rect(722,792,768,826)]
im=inpaint(im,mask_of(CAP,grow=2),donor=D(323,846,367,880),down=2,noise=.5)
meta['icicle']=[P(s).round(1).tolist() for s in SL]
cv2.imwrite(O+'p08_5.png',holes(im,mask_of(SL),1))
POL1=[(-5,575),(135,588),(122,860),(-5,858)]; PEG1=rect(28,505,80,600); POL5=[(655,580),(775,575),(775,840),(668,850)]; PEG5=rect(700,510,752,625)
twine=np.zeros((1920,1080),np.uint8)
im4=shiftfill(im,mask_of([POL5,PEG5],grow=16),440)
cv2.imwrite(O+'p08_4.png',holes(im4,mask_of(SL[:4]),1))
im3=shiftfill(im4,mask_of([POL1,PEG1],grow=16),440)
cv2.imwrite(O+'p08_3.png',holes(im3,mask_of(SL[1:4]),1))
# 09 window: holes as ellipses; words removed; all-frost version
im=big(load(9)); im=inpaint(im,mask_of([rect(185,452,278,512),rect(458,1180,680,1262)],grow=4),donor=D(600,450,760,620),down=2,noise=.8)
EL=[(215,322,128,108,-6),(560,325,128,108,6),(220,678,128,118,-4),(560,676,138,118,-6),(210,1048,128,122,0),(560,1055,133,120,4)]
cv2.imwrite(O+'p09.png',holes(im,mask_of([],ell=EL),2.5)); meta['window']=[[e[0]*S,e[1]*S-OY,e[2]*S,e[3]*S,e[4]] for e in EL]
fr=inpaint(im,mask_of([],ell=[(e[0],e[1],e[2]+42,e[3]+40,e[4]) for e in EL]),donor=D(0,450,90,900),down=4,noise=.35)
cv2.imwrite(O+'p09_frost.jpg',fr,[cv2.IMWRITE_JPEG_QUALITY,90])
# 10 warm: remove the 5 photos
im=big(load(10)); WQ=[[(28,312),(310,232),(378,440),(95,530)],[(410,108),(622,145),(585,340),(375,300)],[(420,400),(688,445),(648,645),(382,592)],[(85,680),(302,595),(390,800),(170,888)],[(492,752),(692,818),(600,1022),(400,950)]]
cv2.imwrite(O+'p10.jpg',inpaint(im,mask_of(WQ,grow=10),down=4),[cv2.IMWRITE_JPEG_QUALITY,90])
# 01 film strip: frame holes (rotated squares)
im=big(load(1)); import math
FR=[]; c3=(405.5,698.75); step=(-77.25,251.9); ang=math.radians(15); hs=118
for k in range(-2,3):
    cx,cy=c3[0]+step[0]*k, c3[1]+step[1]*k; pts=[]
    for dx,dy in [(-hs,-hs),(hs,-hs),(hs,hs),(-hs,hs)]: pts.append((cx+dx*math.cos(ang)-dy*math.sin(ang), cy+dx*math.sin(ang)+dy*math.cos(ang)))
    FR.append(pts)
cv2.imwrite(O+'p01.png',holes(im,mask_of(FR),1)); meta['strip']=[P(f).round(1).tolist() for f in FR]
# 06 finale: remove flake + strays
im=big(load(6)); FL=[rect(50,318,722,1062)]; ST=[[(0,280),(112,300),(112,500),(0,495)],[(565,190),(740,170),(745,380),(575,385)],[(0,870),(112,890),(112,1075),(0,1070)],[(645,890),(768,880),(768,1085),(650,1085)],[(555,1100),(768,1100),(768,1376),(555,1376)]]
cv2.imwrite(O+'p06.jpg',inpaint(im,mask_of(FL+ST,grow=8),down=8,donor=D(200,1150,500,1350),noise=.5),[cv2.IMWRITE_JPEG_QUALITY,90])
json.dump(meta,open(O+'slots.json','w'))
print('ok')
