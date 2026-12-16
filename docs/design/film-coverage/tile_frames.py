import sys
from PIL import Image, ImageDraw, ImageFont
import os
# This folder; old_grid.txt is the mosaic's pre-#564 grid.
S=os.path.dirname(os.path.abspath(__file__))+'/'
old=open(S+'old_grid.txt').read().split()
new=['..cRRcRRc..','.ccRRcRRcc.','.ccRRcRRcc.','RccRRcRRccR','RccRRcRRccR','RccRRcRRccR','RccRRcRRccR','.ccRRcRRcc.','.ccRRcRRcc.','.ccRRcRRcc.','..cRRcRRc..','...RRcRR...','...RRcRR...','....RcR....']
try: font=ImageFont.truetype('arial.ttf',40); small=ImageFont.truetype('arial.ttf',15)
except: font=small=ImageFont.load_default()
N=60
def label(d,x,y,size,k):
    d.text((x+size/2,y+size/2),str(k%N+1),fill=(30,30,30),anchor='mm',font=ImageFont.truetype('arial.ttf',max(10,int(size*0.42))))
def sky(grid,pitch,size,left,top,bpitch,bsize,bcols,bleft,title):
    im=Image.new('RGB',(1080,1920),(28,24,52)); d=ImageDraw.Draw(im)
    cells=[]
    for r in range(2):
        for c in range(bcols): cells.append((bleft+bpitch*c,1212+bpitch*r,bsize,(150,120,90)))
    for r,row in enumerate(grid):
        for c,m in enumerate(row):
            if m=='.': continue
            cells.append((left+pitch*c,top+pitch*r,size,(225,120,110) if m=='R' else (240,225,195)))
    for k,(x,y,s,col) in enumerate(cells):
        d.rounded_rectangle([x,y,x+s,y+s],radius=s/6,fill=col); label(d,x,y,s,k)
    d.text((540,120),title,fill='white',anchor='mm',font=font)
    d.text((540,180),f'{len(cells)} tiles · {size:.0f} px = {size/10.8:.1f} % of width',fill=(200,200,200),anchor='mm',font=font)
    return im
# heart path
def bez(p0,p1,p2,p3,n=40):
    return [tuple((1-t)**3*a+3*(1-t)**2*t*b+3*(1-t)*t**2*c+t**3*e for a,b,c,e in zip(p0,p1,p2,p3)) for t in [i/n for i in range(1,n+1)]]
segs=[((100,172),(40,128),(6,96),(6,58)),((6,58),(6,28),(28,8),(56,8)),((56,8),(76,8),(92,20),(100,36)),((100,36),(108,20),(124,8),(144,8)),((144,8),(172,8),(194,28),(194,58)),((194,58),(194,96),(160,128),(100,172))]
poly=[(100,172)]
for s in segs: poly+=bez(*s)
poly=[(90+x*4.5,330+y*4.5) for x,y in poly]
def inside(x,y):
    c=False; n=len(poly)
    for i in range(n):
        x1,y1=poly[i]; x2,y2=poly[(i+1)%n]
        if (y1>y)!=(y2>y) and x < (x2-x1)*(y-y1)/(y2-y1)+x1: c=not c
    return c
def heart(pitch,cols,size,title):
    im=Image.new('RGB',(1080,1920),(10,6,22)); d=ImageDraw.Draw(im)
    rows=int(810//pitch); left=90+(900-cols*pitch)/2; top=330+(810-rows*pitch)/2
    cells=[(left+c*pitch,top+r*pitch) for r in range(rows) for c in range(cols) if inside(left+c*pitch+pitch/2,top+r*pitch+pitch/2)]
    pal=[(255,60,170),(60,230,255),(90,255,140),(170,110,255)]
    for k,(x,y) in enumerate(cells):
        ix=(pitch-size)/2
        d.rounded_rectangle([x+ix,y+ix,x+ix+size,y+ix+size],radius=size/8,fill=(70,60,90),outline=pal[k%4],width=3)
        d.text((x+pitch/2,y+pitch/2),str(k*N//len(cells)%N+1),fill='white',anchor='mm',font=ImageFont.truetype('arial.ttf',max(10,int(size*0.42))))
    d.text((540,120),title,fill='white',anchor='mm',font=font)
    d.text((540,180),f'{len(cells)} tiles · {size:.0f} px = {size/10.8:.1f} % of width',fill=(200,200,200),anchor='mm',font=font)
    return im
def pair(a,b,name):
    im=Image.new('RGB',(2200,1920),(0,0,0)); im.paste(a,(0,0)); im.paste(b,(1120,0)); im.resize((1100,960)).save(S+name)
pair(sky(old,40,36,222,320,38,34,4,466,'Sky Story mosaic · before'),sky(new,58,54,223,348,58,54,3,540-(3*58-4)/2,'Sky Story mosaic · after (#564)'),'sky_mosaic_before_after.png')
pair(heart(44,20,40,'Neon Night heart · before'),heart(58,15,54,'Neon Night heart · after (#564)'),'neon_heart_before_after.png')
print('ok')
