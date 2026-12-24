# 도트 배경 화가. 물체마다 재질색·면 방향·앞뒤 깊이를 적어 두고, 마지막에 한 번 빛을 비춰 칠한다.
# 좌표 단위 u = 완성 그림의 도트 한 칸. 안에서는 S배로 크게 그린 뒤 줄인다. 앞에 있을수록 z가 크다.
import numpy as np, cv2, math, os
from numba import njit, prange
S=2
def hx(s):return np.array([int(s[i:i+2],16)/255 for i in (0,2,4)],np.float32)
def C(c):return hx(c) if isinstance(c,str) else np.asarray(c,np.float32)
def nrm(x,y,z):
    l=np.sqrt(x*x+y*y+z*z)+1e-9;return x/l,y/l,z/l
def sm(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mixc(a,b,t):t=np.asarray(t,np.float32)[...,None];return C(a)*(1-t)+C(b)*t
# ── 잡음
@njit(fastmath=True,cache=True,inline='always')
def _h(ix,iy,s):
    n=(ix*374761393+iy*668265263+s*1442695041)&0xFFFFFFFF;n=((n^(n>>13))*1274126177)&0xFFFFFFFF;n=((n^(n>>16))*2246822519)&0xFFFFFFFF;return ((n^(n>>15))&0xFFFFFF)/16777216.
@njit(parallel=True,fastmath=True,cache=True)
def _fbm(X,Y,seed,octv,gain):
    out=np.empty(X.shape,np.float32)
    for j in prange(X.shape[0]):
        for i in range(X.shape[1]):
            x=float(X[j,i]);y=float(Y[j,i]);a=1.;t=0.;o=0.
            for k in range(octv):
                fx=math.floor(x);fy=math.floor(y);u=x-fx;v=y-fy;u=u*u*(3-2*u);v=v*v*(3-2*v);ix=int(fx);iy=int(fy);s=seed+k*31
                p=_h(ix,iy,s);q=_h(ix+1,iy,s);r=_h(ix,iy+1,s);w=_h(ix+1,iy+1,s);n=p+(q-p)*u;m=r+(w-r)*u;o+=a*(n+(m-n)*v);t+=a;a*=gain;x=x*2.03+17.13;y=y*2.03+9.71
            out[j,i]=o/t
    return out
def fbm(X,Y,sx,sy,seed,octv=3,gain=.5):return _fbm(np.asarray(X/sx,np.float32),np.asarray(Y/sy,np.float32),seed,octv,gain)
@njit(parallel=True,fastmath=True,cache=True)
def _wor(X,Y,seed,jit):
    h,w=X.shape;f1=np.empty((h,w),np.float32);f2=np.empty((h,w),np.float32);idv=np.empty((h,w),np.float32);cx=np.empty((h,w),np.float32);cy=np.empty((h,w),np.float32);ex=np.empty((h,w),np.float32);ey=np.empty((h,w),np.float32)
    for j in prange(h):
        for i in range(w):
            x=float(X[j,i]);y=float(Y[j,i]);ix=int(math.floor(x));iy=int(math.floor(y));a=1e9;b=1e9;ax=ay=bx=by=0.;c=0.
            for q in range(-1,2):
                for p in range(-1,2):
                    gx=ix+p;gy=iy+q;px=gx+.5+(_h(gx,gy,seed)-.5)*jit;py=gy+.5+(_h(gx,gy,seed+7)-.5)*jit;d=(px-x)**2+(py-y)**2
                    if d<a:b=a;bx=ax;by=ay;a=d;ax=px;ay=py;c=_h(gx,gy,seed+13)
                    elif d<b:b=d;bx=px;by=py
            dx=bx-ax;dy=by-ay;l=math.sqrt(dx*dx+dy*dy)+1e-9
            f1[j,i]=math.sqrt(a);f2[j,i]=((ax+bx)*.5-x)*dx/l+((ay+by)*.5-y)*dy/l;idv[j,i]=c;cx[j,i]=ax;cy[j,i]=ay;ex[j,i]=dx/l;ey[j,i]=dy/l
    return f1,f2,idv,cx,cy,ex,ey
def wor(X,Y,sx,sy,seed,jit=.9):
    """칸 나누기. 돌려주는 값: 중심까지 거리, 가장자리까지 거리(칸 단위), 칸 번호(0~1), 중심 x,y(u), 가장자리 방향"""
    f1,f2,c,cx,cy,ex,ey=_wor(np.asarray(X/sx,np.float32),np.asarray(Y/sy,np.float32),seed,jit);return f1,f2,c,cx*sx,cy*sy,ex,ey
def h01(v,k):return np.modf(np.abs(np.sin(v*(127.1+k*37.7)+k*11.3)*43758.5453))[0]
# ── 판
class R:
    """칠할 조각: 네모 범위와 마스크"""
    __slots__=('y0','y1','x0','x1','m','X','Y')
    def __init__(s,y0,y1,x0,x1,m,X,Y):s.y0,s.y1,s.x0,s.x1,s.m,s.X,s.Y=y0,y1,x0,x1,m,X,Y
    def sub(s,m):return R(s.y0,s.y1,s.x0,s.x1,s.m&m,s.X,s.Y)
class G:
    def __init__(s,W,H):
        s.W,s.H=W,H;s.w,s.h=W*S,H*S;h,w=s.h,s.w
        s.A=np.zeros((h,w,3),np.float32);s.N=np.zeros((h,w,3),np.float32);s.N[...,2]=1;s.Z=np.full((h,w),-1e6,np.float32);s.O=np.ones((h,w),np.float32);s.F=np.zeros((h,w),np.float32);s.E=np.zeros((h,w,3),np.float32);s.lit=[];s.Q=np.zeros((h,w),np.float32);s.T=np.zeros((h,w),np.float32)
        s.Y,s.X=np.mgrid[0:h,0:w].astype(np.float32);s.X=(s.X+.5)/S;s.Y=(s.Y+.5)/S
    def box(s,x0,y0,x1,y1):
        a,b,c,d=max(0,int(math.floor(y0*S))),min(s.h,int(math.ceil(y1*S))),max(0,int(math.floor(x0*S))),min(s.w,int(math.ceil(x1*S)))
        if b<=a or d<=c:return R(0,1,0,1,np.zeros((1,1),bool),s.X[:1,:1],s.Y[:1,:1])   # 화면 밖
        return R(a,b,c,d,np.ones((b-a,d-c),bool),s.X[a:b,c:d],s.Y[a:b,c:d])
    def poly(s,p,holes=()):
        p=np.asarray(p,float);r=s.box(p[:,0].min()-1,p[:,1].min()-1,p[:,0].max()+1,p[:,1].max()+1)
        if r is None:return None
        m=np.zeros(r.m.shape,np.uint8);f=lambda q:np.round((np.asarray(q,float)*S-[r.x0+.5,r.y0+.5])*256).astype(np.int32);cv2.fillPoly(m,[f(p)],1,cv2.LINE_8,8);[cv2.fillPoly(m,[f(q)],0,cv2.LINE_8,8) for q in holes];r.m=m>0;return r
    def put(s,r,alb,n=(0,0,1),z=0.,occ=1.,fog=0.,emis=None,line=0.,thin=0.,zt=None):
        """조각을 칠한다. 이미 더 앞에 있는 것은 덮지 않는다. line=바깥선 세기, zt=움푹 들어간 것(창문 유리)을 칠할 때 앞뒤를 견줄 깊이, thin=빛이 비쳐 드는 정도(잎)"""
        if r is None:return
        b=(slice(r.y0,r.y1),slice(r.x0,r.x1));m=r.m&(np.broadcast_to(np.asarray(z if zt is None else zt,np.float32),r.m.shape)>=s.Z[b])
        if not m.any():return
        g=lambda v:v[m] if isinstance(v,np.ndarray) and v.ndim>=2 else v
        s.A[b][m]=g(alb) if not isinstance(alb,str) else C(alb);s.Z[b][m]=g(z);s.O[b][m]=g(occ);s.F[b][m]=g(fog);s.Q[b][m]=g(line);s.T[b][m]=g(thin);s.E[b][m]=0 if emis is None else (g(emis) if not isinstance(emis,str) else C(emis))
        N=s.N[b]
        if isinstance(n,tuple) and any(isinstance(q,np.ndarray) for q in n):
            x,y,zz=nrm(*[np.broadcast_to(np.asarray(q,np.float32),r.m.shape)[m] for q in n]);N[m]=np.stack([x,y,zz],-1)
        else:N[m]=np.array(nrm(*map(float,n)),np.float32)
    def tint(s,r,c,a):
        """이미 칠한 자리의 재질색만 물들인다"""
        if r is None:return
        b=(slice(r.y0,r.y1),slice(r.x0,r.x1));a=np.where(r.m,np.broadcast_to(np.asarray(a,np.float32),r.m.shape),0)[...,None];s.A[b]=s.A[b]*(1-a)+C(c)*a
@njit(fastmath=True,cache=True)
def _dabs(A,N,Z,O,F,Q,T,E,D,S):
    """잎·풀잎 같은 작은 붓 자국 여러 개. D 한 줄 = x y 긴반지름 짧은반지름 각도 nx ny nz r g b z occ fog line thin 볼록함"""
    h,w=Z.shape
    for k in range(D.shape[0]):
        x,y,a,b,t,nx,ny,nz,cr,cg,cb,z,oc,fg,ln,th,cv=D[k,0],D[k,1],D[k,2],D[k,3],D[k,4],D[k,5],D[k,6],D[k,7],D[k,8],D[k,9],D[k,10],D[k,11],D[k,12],D[k,13],D[k,14],D[k,15],D[k,16]
        c=math.cos(t);s=math.sin(t);R=max(a,b)+.6;x0=max(0,int((x-R)*S));x1=min(w,int((x+R)*S)+1);y0=max(0,int((y-R)*S));y1=min(h,int((y+R)*S)+1)
        for j in range(y0,y1):
            for i in range(x0,x1):
                dx=(i+.5)/S-x;dy=(j+.5)/S-y;u=(dx*c+dy*s)/a;v=(-dx*s+dy*c)/b;q=u*u+v*v
                if u>0:q=u*u*(1+.5*u)+v*v*(1+1.4*u)      # 끝이 뾰족한 잎 모양
                if q<1 and z>=Z[j,i]:
                    mx=nx+(u*c-v*s)*cv;my=ny+(u*s+v*c)*cv;l=math.sqrt(mx*mx+my*my+nz*nz)+1e-9
                    A[j,i,0]=cr;A[j,i,1]=cg;A[j,i,2]=cb;N[j,i,0]=mx/l;N[j,i,1]=my/l;N[j,i,2]=nz/l;Z[j,i]=z;O[j,i]=oc*(1-.25*max(0.,dy/R));F[j,i]=fg;Q[j,i]=ln;T[j,i]=th;E[j,i,0]=0;E[j,i,1]=0;E[j,i,2]=0
def dabs(g,D):
    if len(D):_dabs(g.A,g.N,g.Z,g.O,g.F,g.Q,g.T,g.E,np.asarray(D,np.float64),S)
@njit(fastmath=True,cache=True)
def _strokes(A,N,Z,O,F,Q,T,E,D,S):
    """풀잎 하나 = 아래에서 위로 휘어 올라가며 가늘어지는 선. 한 줄 = x y 높이 휨 굵기 r g b r2 g2 b2 z occ fog thin nx"""
    h,w=Z.shape
    for k in range(D.shape[0]):
        x,y,H,bn,wd=D[k,0],D[k,1],D[k,2],D[k,3],D[k,4];z=D[k,11];n=int(H*S*1.3)+2
        for q in range(n):
            t=q/(n-1);px=x+bn*t*t;py=y-H*t;ww=max(.5/S,wd*(1-t)**.7*.5);x0=max(0,int((px-ww)*S+.5));x1=min(w,max(x0+1,int((px+ww)*S+.5)));j=int(py*S)
            if j<0 or j>=h:continue
            for i in range(x0,x1):
                if z>=Z[j,i]:
                    for c in range(3):A[j,i,c]=D[k,5+c]*(1-t)+D[k,8+c]*t;E[j,i,c]=0
                    N[j,i,0]=D[k,15];N[j,i,1]=-.55-.3*t;N[j,i,2]=.7;Z[j,i]=z;O[j,i]=D[k,12]*(.55+.45*t);F[j,i]=D[k,13];Q[j,i]=0;T[j,i]=D[k,14]
def strokes(g,D):
    if len(D):_strokes(g.A,g.N,g.Z,g.O,g.F,g.Q,g.T,g.E,np.asarray(D,np.float64),S)
# ── 빛
@njit(parallel=True,fastmath=True,cache=True)
def _shadow(Z,lx,ly,lz,n,step,thick,bias):
    h,w=Z.shape;out=np.ones((h,w),np.float32)
    for j in prange(h):
        for i in range(w):
            z=Z[j,i]
            if z<-9e5:continue
            v=1.
            for k in range(1,n+1):
                d=k*step;x=int(i+lx*d+.5);y=int(j+ly*d+.5)
                if x<0 or y<0 or x>=w or y>=h:break
                q=Z[y,x]-(z+lz*d/2)
                if q>bias and q<thick+d*.4:v=min(v,min(1.,.0+d/(n*step*1.0))*.0);break
            out[j,i]=v
    return out
@njit(parallel=True,fastmath=True,cache=True)
def _ao(Z,rad,thick):
    h,w=Z.shape;out=np.ones((h,w),np.float32);ds=[(math.cos(a*math.pi/4+.2),math.sin(a*math.pi/4+.2)) for a in range(8)]
    for j in prange(h):
        for i in range(w):
            z=Z[j,i]
            if z<-9e5:continue
            o=0.
            for (c,s) in ds:
                for k in range(1,4):
                    d=rad*k/3.;x=int(i+c*d+.5);y=int(j+s*d+.5)
                    if x<0 or y<0 or x>=w or y>=h:continue
                    q=Z[y,x]-z
                    if q>.35 and q<thick:o+=min(1.,q/(d*.5+1.))*(1.25-k*.25)
            out[j,i]=max(0.,1-o/14.)
    return out
def blur(a,s):return cv2.GaussianBlur(a,(0,0),s*S) if s>0 else a
class Env:
    """하루 중 한때의 빛: sun=해 방향(x오른쪽 y아래 z앞), key=볕 색, sky=하늘빛, bounce=땅에서 되비치는 빛, fog=멀수록 섞이는 색"""
    def __init__(s,sun,key,sky,bounce,fog,steps=(.06,.30,.58,.84),tones=(0.,.34,.66,.92,1.12),rim='fff0b0',rim_a=.5,sat=1.):s.sun=np.array(sun,float)/np.linalg.norm(sun);s.key,s.sky,s.bounce,s.fog=C(key),C(sky),C(bounce),C(fog);s.steps,s.tones=steps,tones;s.rim,s.rim_a=C(rim),rim_a;s.sat=sat
def shade(g,e,ks=1.0,ka=.62,kb=.30,fogmap=None,jitter=.10,shadow_len=46,thick=26.,lights=()):
    L=e.sun;l2=math.hypot(L[0],L[1])+1e-9
    vis=_shadow(g.Z,L[0]/l2,L[1]/l2,L[2]/l2*2/S*1.0,int(shadow_len*S/2),2.,thick,.6)
    ao=_ao(g.Z,2.2*S,14.)*(.45+.55*_ao(g.Z,7.*S,26.))
    nl=g.N@L.astype(np.float32);nl=nl*(1-g.T*.45)+g.T*.45*np.abs(nl)*.9+g.T*.10
    nz=fbm(g.X,g.Y,4.2,3.2,991,2)-.5;t=np.clip(nl,0,1)*(.12+.88*vis)+nz*jitter
    v=np.full(t.shape,e.tones[0],np.float32)
    for a,b0,b1 in zip(e.steps,e.tones[:-1],e.tones[1:]):v+=(b1-b0)*sm(a-.018,a+.018,t)
    up=.5-.5*g.N[...,1]+(fbm(g.X,g.Y,5.,3.6,993,2)-.5)*.10;up=(np.floor(up*5)+sm(.40,.60,up*5%1))/5;amb=e.sky*(ka*(.45+.75*up))[...,None]+e.bounce*(kb*(1-up))[...,None]
    occ=(g.O*ao)[...,None];col=g.A*(e.key*(v*ks)[...,None]*(.55+.45*occ)+amb*occ)
    for x,y,z,c,R in list(lights)+g.lit:   # 등불·창문 같은 가까운 불빛. z가 없으면 앞뒤를 가리지 않고 비춘다
        x0,x1,y0,y1=max(0,int((x-R)*S)),min(g.w,int((x+R)*S)),max(0,int((y-R)*S)),min(g.h,int((y+R)*S))
        if x1<=x0 or y1<=y0:continue
        q=(slice(y0,y1),slice(x0,x1));dx,dy,dz=x-g.X[q],y-g.Y[q],40. if z is None else np.clip(z-g.Z[q],-30,40);d=np.sqrt(dx*dx+dy*dy+dz*dz)+1e-3;n=np.clip((g.N[q][...,0]*dx+g.N[q][...,1]*dy+g.N[q][...,2]*np.maximum(dz,6))/d,0,1)*.75+.25;f=np.clip(1-np.hypot(dx,dy)/R,0,1)**(1.15 if z is None else 1.7)*n*(1. if z is None else np.abs(z-g.Z[q])<70);f=f+(fbm(g.X[q],g.Y[q],3.5,3,997,2)-.5)*.10*(f>.02);f=np.where(f>.01,(np.floor(f*7)+sm(.35,.65,f*7%1))/7,0);col[q]+=g.A[q]*C(c)*(f*g.O[q]*(.4+.6*ao[q]))[...,None]
    # 바깥선: 앞에 있는 물체의 가장자리, 특히 그늘진 쪽을 제 색보다 어둡게
    Zm=cv2.erode(np.maximum(g.Z,-3000.),np.ones((3,3),np.uint8));edge=np.clip((g.Z-Zm-2.5)/3,0,1)*g.Q;side=np.clip(.62-.75*(g.N[...,0]*L[0]+g.N[...,1]*L[1]),.18,1)
    col*=(1-.80*np.clip(edge*side*1.35,0,1))[...,None]
    # 볕 드는 모서리에 얇게 맺히는 빛
    M=np.float32([[1,0,-L[0]/l2*S*1.1],[0,1,-L[1]/l2*S*1.1]]);Zo=cv2.warpAffine(g.Z,M,(g.w,g.h),flags=cv2.INTER_NEAREST|cv2.WARP_INVERSE_MAP*0,borderMode=cv2.BORDER_REPLICATE);rim=np.clip((g.Z-Zo-2.5)/3,0,1)*np.minimum(1,g.Q*1.5)*vis*(fbm(g.X,g.Y,3.5,3.5,77,2)>.44)*e.rim_a;col=col*(1-rim[...,None])+(col*.35+e.rim*.75)*rim[...,None]
    fc=e.fog if fogmap is None else fogmap;col=col*(1-g.F[...,None])+fc*g.F[...,None];return col+g.E
# ── 도트로 찍기
DOT=int(os.environ.get('DOT','3'))   # 플립6 화면에서 도트 한 칸이 차지하는 픽셀(낚시꾼 그림은 4)
SHARP={2:.12,3:.35,4:.55}[DOT]
def down(img):return cv2.resize(img,(round(img.shape[1]/DOT),round(img.shape[0]/DOT)),interpolation=cv2.INTER_AREA)
def crisp(c,m=None):
    """도트로 줄이며 흐려진 가장자리를 또렷하게"""
    w=np.ones(c.shape[:2],np.float32) if m is None else m.astype(np.float32);b=cv2.GaussianBlur(c*w[...,None],(0,0),1.)/np.maximum(cv2.GaussianBlur(w,(0,0),1.),1e-3)[...,None];return np.clip(c+(c-b)*SHARP,0,1)
def lab(c):
    c=np.clip(c,0,1);c=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4);M=np.array([[.4122214708,.5363325363,.0514459929],[.2119034982,.6806995451,.1073969566],[.0883024619,.2817188376,.6299787005]]);q=np.cbrt(c@M.T);return (q@np.array([[.2104542553,.7936177850,-.0040720468],[1.9779984951,-2.4285922050,.4505937099],[.0259040371,.7827717662,-.8086757660]]).T).astype(np.float32)
def palette(img,k=96,seed=3,extra=None):
    p=lab(img).reshape(-1,3);r=np.random.default_rng(seed);q=p[r.choice(len(p),min(len(p),60000),replace=False)]
    # 드물지만 튀는 색도 살아남게 색 칸마다 고르게 뽑는다
    key=np.floor(p*[24,60,60]).astype(np.int64);kk=key[:,0]*1000003+key[:,1]*1009+key[:,2];_,ix=np.unique(kk[r.permutation(len(kk))],return_index=True);q=np.r_[q[:40000],np.repeat(p[r.permutation(len(kk))][ix],4,0)].astype(np.float32)
    cv2.setRNGSeed(seed);_,_,c=cv2.kmeans(q,k,None,(3,30,1e-4),1,cv2.KMEANS_PP_CENTERS);return c
def quant(img,k=96,pal=None):
    from scipy.spatial import cKDTree
    h,w=img.shape[:2];p=lab(img).reshape(-1,3);c=palette(img,k) if pal is None else pal;d,i=cKDTree(c).query(p,workers=2);cnt=np.bincount(i,minlength=len(c));rgb=np.stack([np.bincount(i,np.clip(img.reshape(-1,3)[:,j],0,1),len(c))/np.maximum(cnt,1) for j in range(3)],-1);return rgb[i].reshape(h,w,3)
def save(img,f,z=1):
    from PIL import Image
    im=Image.fromarray((np.clip(img,0,1)*255+.5).astype(np.uint8));(im.resize((im.width*z,im.height*z),0) if z>1 else im).save(f)
