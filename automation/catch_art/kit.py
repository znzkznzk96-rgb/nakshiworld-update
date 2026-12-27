"""잡은 뒤 연출(2.43)의 그림 도구. 물건은 낚시터 배경과 같은 붓(spot_art/gb.py: 재질색·면 방향·깊이를 적고 빛을 비춘다)으로,
물은 겨루기 물살과 같은 붓(fight_fx/make.py)으로 그린다. 좌표 한 칸 = 폰 2픽셀, 완성 도트 한 칸 = 폰 3픽셀(1.5칸)."""
import os,sys,math,pathlib
os.environ.setdefault('DOT','3')
HERE=pathlib.Path(__file__).resolve().parent;sys.path[:0]=[str(HERE.parent/'spot_art'),str(HERE.parent/'fight_fx')]
import numpy as np,cv2
from PIL import Image,ImageDraw,ImageFont
import gb,props
from gb import G,C,sm,mixc,fbm,wor,nrm,Env,shade,down,crisp,quant,S
OUT=HERE.parents[1]/'game/art/catch';OUT.mkdir(parents=True,exist_ok=True)
FONT=os.environ.get('GAME_FONT','/home/claude/p238/font/neodgm.ttf')      # 게임 글꼴(전체 프로젝트의 font/neodgm.ttf)
U=1.5      # 도트 한 칸
DAY=Env((-.42,-.62,.66),'fff6e4','8fa6c8','6a5a58','8090a0',rim='fff4cf',rim_a=.45)
def lit(g,e=DAY,k=72,lights=(),thin=.5,ks=.80,ka=.44,kb=.24,**kw):
    """빛을 비춰 도트로 줄인다 → RGBA"""
    img=np.clip(shade(g,e,ks=ks,ka=ka,kb=kb,shadow_len=26,thick=18.,lights=lights,**kw),0,1).astype(np.float32);m=(g.Z>-9e5).astype(np.float32)
    w=m[...,None];a=down(m);c=down(img*w)/np.maximum(a,1e-3)[...,None];sol=a>=thin
    b=cv2.GaussianBlur(c*sol[...,None].astype(np.float32),(0,0),1.)/np.maximum(cv2.GaussianBlur(sol.astype(np.float32),(0,0),1.),1e-3)[...,None];c=np.clip(c+(c-b)*.38,0,1)
    q=np.zeros_like(c);px=c[sol][None];q[sol]=quant(px,min(k,max(8,len(px[0])//6)))[0];return np.dstack([(q*255+.5).astype(np.uint8),sol.astype(np.uint8)*255])
def save(a,name):
    im=a if isinstance(a,Image.Image) else Image.fromarray(np.asarray(a).astype(np.uint8));im.save(OUT/(name+'.png'),compress_level=9);return im
def rgba(h,a=255):return tuple(int(h[i:i+2],16) for i in (0,2,4))+(a,)
def rrect(r,x0,y0,x1,y1,rad):
    """둥근 네모 안쪽까지의 거리(안이 양수)"""
    dx=np.abs(r.X-(x0+x1)/2)-(x1-x0)/2+rad;dy=np.abs(r.Y-(y0+y1)/2)-(y1-y0)/2+rad
    return rad-(np.hypot(np.maximum(dx,0),np.maximum(dy,0))+np.minimum(np.maximum(dx,dy),0))
def slab(g,x0,y0,x1,y1,rad,z,alb,edge=4.,h=3.,line=1.,occ=1.):
    """가장자리가 깎인 판"""
    r=g.box(x0-1,y0-1,x1+1,y1+1);d=rrect(r,x0,y0,x1,y1,rad);r.m=r.m&(d>0);t=np.clip(d/edge,0,1);gy,gx=np.gradient(d);k=(1-t)*1.15
    g.put(r,alb if not callable(alb) else alb(r,d),(-gx*k*S,-gy*k*S,np.full(d.shape,.95)),z+t*h,occ,line=line);return r,d
def metal(g,p,z,alb,seed=1,edge=1.6,line=1.,shine=.35):
    """두드린 쇠붙이: 어두운 테, 밝은 모서리, 옅은 얼룩"""
    r=g.poly(p)
    if r is None:return
    m=r.m.astype(np.uint8);d=cv2.distanceTransform(np.pad(m,1),cv2.DIST_L2,5)[1:-1,1:-1]/S;gy,gx=np.gradient(cv2.GaussianBlur(d,(0,0),1.));t=np.clip(d/edge,0,1);n=fbm(r.X,r.Y,5,5,seed,3)
    A=C(alb)*(.82+.36*n)[...,None];A=np.where((n>.66)[...,None],A*(1+shine),A);g.put(r,A,(-gx*(1-t)*2.2,-gy*(1-t)*2.2,.8),z+t*1.4,1,line=line)
def rivet(g,x,y,z,alb='c8c4bc',r=2.1):
    q=g.box(x-r-2,y-r-2,x+r+2,y+r+2);d=np.hypot(q.X-x,q.Y-y);g.put(q.sub(d<r+.9),C(alb)*.28,(0,0,1),z,1);g.put(q.sub(d<r),alb,((q.X-x)/r*.95,(q.Y-y)/r*.95,.55),z+1.4,1)
def crystal(g,x,y,l,w,a,z,alb,glow=.25):
    """결정 하나: 두 면이 다르게 빛난다"""
    ca,sa=math.cos(a),math.sin(a);T=lambda u,v:(x+ca*u-sa*v,y+sa*u+ca*v);tip=T(l,0);b0,b1=T(0,-w),T(0,w);m0,m1=T(l*.74,-w*.86),T(l*.74,w*.86);c0,c1=T(0,-w*.12),T(l*.74,-w*.12)
    for p,n,k in (([b0,m0,c1,c0],(sa*.8,-ca*.8,.5),1.12),([c0,c1,m1,b1],(-sa*.7,ca*.7,.55),.74),([m0,tip,c1],(sa*.5+ca*.4,-ca*.5+sa*.4,.7),1.4),([c1,tip,m1],(-sa*.5+ca*.3,ca*.5+sa*.3,.7),.92)):
        r=g.poly(p)
        if r is None:continue
        g.put(r,np.clip(C(alb)*k,0,1),n,z,1,line=.9,emis=C(alb)*glow*k)
def text_mask(t,px,bold=0):
    f=ImageFont.truetype(FONT,16);b=f.getbbox(t);im=Image.new('1',(b[2]+2,18),0);ImageDraw.Draw(im).text((1,1),t,font=f,fill=1);a=np.array(im);y=np.nonzero(a.any(1))[0];x=np.nonzero(a.any(0))[0];a=a[y[0]:y[-1]+1,x[0]:x[-1]+1]
    a=np.kron(a,np.ones((px,px),bool))
    for _ in range(bold):a=a|np.pad(a,((0,0),(1,0)))[:,:-1]
    return a
def sheet(frames):return np.concatenate(frames,1)
def beads(a,seed,n,box,tint=(214,238,255),big=4.2,keep=None):
    """맺힌 물방울: 속은 살짝 밝고, 왼쪽 위에 빛, 오른쪽 아래에 되비친 빛, 아래에 그림자"""
    R=np.random.default_rng(seed);a=a.copy();f=a[...,:3].astype(float);x0,y0,x1,y1=box;t=np.array(tint,float);used=[]
    for i in range(n):
        q=big*R.random()**2.6+.8;x,y=R.uniform(x0+q,x1-q),R.uniform(y0+q,y1-q)
        if any((x-u)**2+(y-v)**2<(q+w+1.5)**2 for u,v,w in used):continue
        used.append((x,y,q));sx=q*R.uniform(1.0,1.35);yy,xx=np.mgrid[int(y-q-1):int(y+q+4),int(x-sx-1):int(x+sx+3)];ok=(yy>=0)&(yy<a.shape[0])&(xx>=0)&(xx<a.shape[1]);yy,xx=yy[ok],xx[ok]
        d=((xx-x)/sx)**2+((yy-y)/q)**2;ds=((xx-x-.8)/sx)**2+((yy-y-1.2)/q)**2;al=a[yy,xx,3]>0
        k=(ds<1)&(d>=1)&al;f[yy[k],xx[k]]*=.62;k=(d<1)&al;f[yy[k],xx[k]]=f[yy[k],xx[k]]*.80+t*.20
        if q>1.6:k=(d<1)&(d>.45)&((xx-x)/sx+(yy-y)/q>.55)&al;f[yy[k],xx[k]]=f[yy[k],xx[k]]*.45+t*.55
        i,j=int(y-q*.38),int(x-sx*.38);f[i,j]=255
        if q>2.6:f[i,j+1]=255;f[i+1,j]=f[i+1,j]*.4+255*.6
    a[...,:3]=f.clip(0,255);return a
def look(ims,f='/tmp/ca/v.png',bg=(38,62,100),z=2,cols=1,gap=6):
    ims=[Image.fromarray(np.asarray(i).astype(np.uint8)) if not isinstance(i,Image.Image) else i for i in ims];cw=max(i.width for i in ims)+gap;ch=max(i.height for i in ims)+gap;rows=(len(ims)+cols-1)//cols;o=Image.new('RGB',(cw*cols,ch*rows),bg)
    for k,i in enumerate(ims):i=i.convert('RGBA');o.paste(i,(k%cols*cw,k//cols*ch),i)
    o.resize((o.width*z,o.height*z),0).save(f)
