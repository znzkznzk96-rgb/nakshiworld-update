from PIL import Image, ImageDraw
import math
W,H=160,112
cx,cy=60,56
top=[(10,56),(18,48),(32,38),(52,24),(76,10),(96,4),(104,6),(98,16),(96,28),(104,40),(114,50),(122,56)]
poly=top+[(x,H-1-y) for x,y in reversed(top)]
m=Image.new('L',(W,H),0); ImageDraw.Draw(m).polygon(poly,fill=255)
mp=m.load()
# distance to edge
def inside(x,y): return 0<=x<W and 0<=y<H and mp[x,y]>0
edge={}
for y in range(H):
    for x in range(W):
        if mp[x,y]:
            d=0
            for r in range(1,12):
                if any(not inside(x+dx,y+dy) for dx,dy in [(r,0),(-r,0),(0,r),(0,-r),(r,r),(-r,-r),(r,-r),(-r,r)]): d=r;break
            else: d=12
            edge[(x,y)]=d
LIGHT=[(246,190,226),(232,150,208),(206,112,190),(170,80,168),(128,56,140)]
im=Image.new('RGBA',(W,H),(0,0,0,0)); p=im.load()
for (x,y),d in edge.items():
    # light from upper-left, belly of wing darker toward trailing edge
    t=min(d,8)/8
    dy=abs(y-cy)/50
    k=0.0
    k+= (1-t)*2.2
    k+= dy*1.2
    k+= (x-cx)/120
    ci=max(0,min(4,int(k+0.3)))
    c=LIGHT[ci]
    # dither between bands
    if (x+y)%2==0 and ci<4 and (k+0.3-int(k+0.3))>0.6: c=LIGHT[ci+1]
    p[x,y]=c+(255,)
# spine ridge
for x in range(14,114):
    for dy in (0,):
        if (x,cy+dy) in edge: p[x,cy+dy]=(250,215,240,255)
# veins radiating to wingtips with glow
def line(a,b,col):
    n=int(max(abs(b[0]-a[0]),abs(b[1]-a[1])))
    for i in range(n+1):
        x=round(a[0]+(b[0]-a[0])*i/n); y=round(a[1]+(b[1]-a[1])*i/n)
        if (x,y) in edge and edge[(x,y)]>1: p[x,y]=col+(255,)
CY=(110,235,255); CW=(220,250,255)
for ys in (1,-1):
    for tgt in [(92,10),(78,20),(62,34)]:
        ty=cy+ys*(cy-tgt[1])
        line((50,cy+ys*6),(tgt[0],ty),CY)
# glow dots
import random; random.seed(7)
for (x,y),d in edge.items():
    if d>=3 and random.random()<0.008 and x>30:
        p[x,y]=CW+(255,)
        for dx,dy in((1,0),(-1,0)):
            if (x+dx,y+dy) in edge and p[x+dx,y+dy][:3]!=CW: p[x+dx,y+dy]=CY+(255,)
# outline
OUT=(60,24,92,255)
for (x,y),d in edge.items():
    if d==0 or d==1 and False: pass
for (x,y),d in list(edge.items()):
    if d<=1 or any(not inside(x+dx,y+dy) for dx,dy in[(1,0),(-1,0),(0,1),(0,-1)]):
        p[x,y]=OUT
# eyes
for ey in (cy-12,cy+12):
    for dx,dy in[(0,0),(1,0),(0,1),(1,1)]: p[28+dx,ey+dy]=(30,10,40,255)
    p[28,ey]=(150,240,255,255)
# cephalic lobes
for ys in(1,-1):
    for i in range(6): 
        x=10-i//2; y=cy+ys*(4+i)
        if 0<=x<W: p[x,y]=OUT
# tail
pts=[(120,56),(130,58),(140,62),(148,68),(154,76),(158,80)]
for a,b in zip(pts,pts[1:]):
    n=max(abs(b[0]-a[0]),abs(b[1]-a[1]))
    for i in range(n+1):
        x=round(a[0]+(b[0]-a[0])*i/n); y=round(a[1]+(b[1]-a[1])*i/n)
        p[x,y]=OUT; p[x,y-1]=(206,112,190,255) if i<n-1 else OUT
im.save('out/ghostray_P.png')
bg=Image.new('RGBA',(W*4,H*4),(8,28,48,255)); bg.alpha_composite(im.resize((W*4,H*4),Image.NEAREST)); bg.save('ray_prev.png')
