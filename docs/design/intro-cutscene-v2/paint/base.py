# 첫 실행 컷신 새 그림의 붓. 낚시터 배경(automation/spot_art)과 같은 화가를 쓰고, 1u = 화면 도트 한 칸(폰 3픽셀)으로 맞춘다.
import sys, os, pathlib, math
HERE=pathlib.Path(__file__).resolve().parent;OUT=HERE.parent
sys.path.insert(0,str(HERE.parents[3]/'automation'/'spot_art'))
import gb;gb.S=3
from common import *
from props import *
from PIL import Image
S=gb.S
B16=np.tile(B4,(300,180))
@njit(parallel=True,fastmath=True,cache=True)
def _form(X,Y,P,k):
    """막대들을 살처럼 이어 붙인다. P 한 줄 = x0 y0 r0 z0 x1 y1 r1 z1 묶음. 같은 묶음(이어진 막대)끼리는 마디 없이 잇는다. 돌려주는 값: 앞뒤 높이, 둥근 정도"""
    h,w=X.shape;Z=np.full((h,w),-1e4,np.float32);D=np.zeros((h,w),np.float32)
    for j in prange(h):
        for i in range(w):
            x=X[j,i];y=Y[j,i];z=-1e4;d0=0.;q=0;n=P.shape[0]
            while q<n:
                gid=P[q,8];v=-1e4;dm=0.
                while q<n and P[q,8]==gid:
                    ax=P[q,0];ay=P[q,1];dx=P[q,4]-ax;dy=P[q,5]-ay;t=((x-ax)*dx+(y-ay)*dy)/(dx*dx+dy*dy+1e-6);t=min(1.,max(0.,t));r=P[q,2]+(P[q,6]-P[q,2])*t;ex=x-ax-t*dx;ey=y-ay-t*dy;d=ex*ex+ey*ey
                    if d<r*r:
                        e=math.sqrt(r*r-d)
                        if e>dm:dm=e;v=e+P[q,3]+(P[q,7]-P[q,3])*t
                    q+=1
                if v<-9e3:continue
                if z<-9e3:z=v;d0=dm
                else:a=min(1.,max(0.,.5+.5*(v-z)/k));z=z*(1-a)+v*a+k*a*(1-a)*.5;d0=d0*(1-a)+dm*a
            Z[j,i]=z;D[j,i]=d0
    return Z,D
class GO(G):
    """왼쪽 위가 (ox,oy)인 판"""
    def __init__(s,W,H,ox=0,oy=0):G.__init__(s,W,H);s.ox,s.oy=ox,oy;s.X=s.X+ox;s.Y=s.Y+oy
    def box(s,x0,y0,x1,y1):return G.box(s,x0-s.ox,y0-s.oy,x1-s.ox,y1-s.oy)
    def poly(s,p,holes=()):
        p=np.asarray(p,float);r=s.box(p[:,0].min()-1,p[:,1].min()-1,p[:,0].max()+1,p[:,1].max()+1);m=np.zeros(r.m.shape,np.uint8);f=lambda q:np.round(((np.asarray(q,float)-[s.ox,s.oy])*S-[r.x0+.5,r.y0+.5])*256).astype(np.int32)
        cv2.fillPoly(m,[f(p)],1,cv2.LINE_8,8);[cv2.fillPoly(m,[f(q)],0,cv2.LINE_8,8) for q in holes];r.m=r.m&(m>0);return r
def text(g,s,x,y,c,a=1.,size=9,dy=None,lit=0.):
    """도트 글씨(Galmuri). (x,y)=왼쪽 위, dy(x)=줄이 휘는 만큼"""
    from PIL import ImageFont,ImageDraw
    f=ImageFont.truetype(str(OUT/'font'/('Galmuri%d.ttf'%{8:7,10:9,12:11}[size])),size);w=int(f.getlength(s))+2;im=Image.new('L',(w,size+4));d=ImageDraw.Draw(im);d.fontmode='1';d.text((0,0),s,255,font=f);m=np.asarray(im)>127
    for i in range(w):
        yy=int(round(y+(dy(x+i) if dy else 0)))
        for j in np.flatnonzero(m[:,i]):
            r=g.box(x+i,yy+j,x+i+1,yy+j+1);g.tint(r,c,a)
            if lit:g.E[r.y0:r.y1,r.x0:r.x1]=C(c)*lit
    return w
GID=[0]
def chain(p,n=5):
    """[(x,y,굵기[,앞뒤])] → 매끄럽게 휘는 막대 여러 개"""
    p=[tuple(q)+(0.,)*(4-len(q)) for q in p];p=[tuple(q) for q in spline(np.array(p,float),n)] if len(p)>2 else p;GID[0]+=1;return [p[i]+p[i+1]+(GID[0],) for i in range(len(p)-1)]
def body(g,segs,z,alb,k=3.,bump=None,flat=.55,line=1.,fog=0.,occ=1.,cut=None,thin=0.,deep=.55,soft=.7):
    """살·옷 덩어리 하나. bump(X,Y,D)=주름 높이, cut(X,Y)=보일 자리, flat=둥근 느낌(작을수록 납작한 그림)"""
    q=np.array([tuple(v[:8])+(v[8] if len(v)>8 else -1.-i,) for i,v in enumerate(segs)],float);R=max(q[:,2].max(),q[:,6].max())+2;r=g.box(min(q[:,0].min(),q[:,4].min())-R,min(q[:,1].min(),q[:,5].min())-R,max(q[:,0].max(),q[:,4].max())+R,max(q[:,1].max(),q[:,5].max())+R)
    if min(r.m.shape)<2:return r      # 화면 밖
    Z,D=_form(r.X,r.Y,q,k);m=Z>-9e3
    if cut is not None:m&=cut(r.X,r.Y)
    h=np.where(m,D,0);h=h+(bump(r.X,r.Y,h) if bump is not None else 0);gy,gx=np.gradient(cv2.GaussianBlur(h.astype(np.float32),(0,0),S*soft));lim=lambda v:np.clip(v*S,-2.2,2.2)
    g.put(r.sub(m),alb(r.X,r.Y,h) if callable(alb) else alb,(-lim(gx)*flat,-lim(gy)*flat,np.ones(h.shape,np.float32)),z+Z*deep,occ,fog,line=line,thin=thin);return r.sub(m)
def folds(L):
    """천 주름: [(x0,y0,x1,y1,폭,높이)]"""
    def f(X,Y,D):
        h=0
        for x0,y0,x1,y1,w,a in L:dx,dy=x1-x0,y1-y0;t=np.clip(((X-x0)*dx+(Y-y0)*dy)/(dx*dx+dy*dy+1e-6),0,1);d=((X-x0-t*dx)*dy-(Y-y0-t*dy)*dx)/math.hypot(dx,dy);e=np.hypot(X-x0-t*dx,Y-y0-t*dy);h=h+a*np.exp(-(e/w)**2)*np.sin(np.pi*np.clip(t*.92+.04,0,1))**.7+a*.5*np.tanh(d/w)*np.exp(-(e/(w*2.2))**2)*np.sin(np.pi*t)
        return h*np.clip(D/5,0,1)
    return f
def stroke(g,pts,w,c,z,a=1.,emis=None):
    """이미 칠한 면 위에 가는 선(주름, 손금, 바느질). pts=[(x,y)] 굵기 w"""
    P=np.array(spline(np.array(pts,float),8) if len(pts)>2 else pts,float);r=g.box(P[:,0].min()-w-1,P[:,1].min()-w-1,P[:,0].max()+w+1,P[:,1].max()+w+1);D=np.full(r.X.shape,1e9,np.float32);T=np.zeros(r.X.shape,np.float32);n=len(P)-1
    for i in range(n):
        dx,dy=P[i+1]-P[i];t=np.clip(((r.X-P[i,0])*dx+(r.Y-P[i,1])*dy)/(dx*dx+dy*dy+1e-9),0,1);d=np.hypot(r.X-P[i,0]-t*dx,r.Y-P[i,1]-t*dy);m=d<D;D[m]=d[m];T[m]=((i+t)/n)[m]
    ww=w*.5*np.sin(np.pi*np.clip(T*.9+.05,0,1))**.5;m=r.sub(D<ww);g.tint(m,c,a);return m
def ink(c,m,Z,F=None,c0='1c1220',a=.62,step=3.2,dk=.34):
    """도트 바깥선: 뒤가 빈 곳이나 더 뒤에 있는 것과 맞닿은 도트를 제 색보다 어둡게"""
    h,w=m.shape;z=np.where(m,cv2.resize(cv2.erode(Z,np.ones((3,3),np.uint8)),(w,h),interpolation=cv2.INTER_NEAREST),-1e5);P=np.pad(z,1,mode='edge');n=np.minimum(np.minimum(P[:-2,1:-1],P[2:,1:-1]),np.minimum(P[1:-1,:-2],P[1:-1,2:]));e=m&(z-n>step)
    if F is not None:e&=cv2.resize(F,(w,h),interpolation=cv2.INTER_NEAREST)<.35
    c=c.copy();c[e]=c[e]*dk*(1-a*.5)+C(c0)*a*.5;return c
def out(img,mask=None,k=120,pal=None,cut=.5,dith=.018,Z=None,**kw):
    """크게 그린 그림 → 도트 RGBA. Z를 주면 바깥선까지"""
    c,m=shrink(img,np.ones(img.shape[:2],bool) if mask is None else mask,cut);h,w=m.shape
    if Z is not None:c=ink(c,m,Z,**kw)
    c=np.clip(c+B16[:h,:w,None]*dith,0,1);q=quant(np.where(m[...,None],c,c[m].mean(0)),k,pal);return np.dstack([(q*255+.5).astype(np.uint8),(m*255).astype(np.uint8)])
def write(im,f):p=OUT/f;p.parent.mkdir(parents=True,exist_ok=True);Image.fromarray(im).save(p,compress_level=9);print(f,im.shape[1],im.shape[0])
def show(ims,f,z=3,bg=(58,64,78),cols=None):
    """확인용: 여러 장을 크게 나란히"""
    ims=[Image.fromarray(i) if isinstance(i,np.ndarray) else i for i in ims];W=sum(i.width*z+8 for i in ims);H=max(i.height*z for i in ims);o=Image.new('RGBA',(W,H),bg+(255,));x=0
    for i in ims:o.alpha_composite(i.convert('RGBA').resize((i.width*z,i.height*z),0),(x,0));x+=i.width*z+8
    o.convert('RGB').save(f);print(f,o.size)
DAY=Env((-.42,-.62,.66),(1.02,.98,.92),(.62,.66,.80),(.50,.42,.36),'000000',steps=(.10,.34,.58,.82),tones=(0.,.36,.66,.90,1.10),rim='fff6e0',rim_a=.35)
def skin(X,Y,h):n=fbm(X,Y,22,22,5,2);return mixc('eeb490','e4a07e',sm(.4,.7,n))
def cloth_c(a,b,seed=3,s=(14.,14.)):
    def f(X,Y,h):n=fbm(X,Y,*s,seed,2);w=fbm(X,Y,1.,1.,seed+1,1);return mixc(a,b,np.clip(sm(.2,.8,n)*.45+(w-.5)*.20,0,1))
    return f
