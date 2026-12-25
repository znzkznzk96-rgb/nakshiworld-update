# 손·팔·다리를 만화처럼: 매끈한 외곽선, 바탕·밝은 면·그늘 세 가지 색, 한 도트 선
from base import *
from gb import _shadow
SKIN3=('f3bd9b','ffdabd','d68d70','6a322a');SLEEVE3=('4e3e3d','665250','342830','170f16');PANT3=('463d43','5b5054','2f2831','15101a');BOOT3=('80492a','a4683c','552d1e','24120f');SOLE3=('b39062','d2b384','80623f','2a1a14')
def closed(p,n=12):
    """점들을 지나는 매끈한 닫힌 곡선"""
    p=np.array(p,float);m=len(p);o=[]
    for i in range(m):
        a,b,c,d=p[(i-1)%m],p[i],p[(i+1)%m],p[(i+2)%m];t=np.linspace(0,1,n,endpoint=False)[:,None];o.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    return np.concatenate(o)
class Cel:
    def __init__(s,w,h,pad=40):
        """pad=화면 밖 여백. 화면 밖으로 이어지는 소매나 바지가 가장자리에서 어두워지지 않는다"""
        s.w,s.h,s.p=w,h,pad;s.g=G(w+2*pad,h+2*pad);s.I=np.zeros(((h+2*pad)*S,(w+2*pad)*S),np.int16);s.P=[None];s.L=[];s.T=[]
    def _in(s,a):return a[S//2::S,S//2::S][s.p:s.p+s.h,s.p:s.p+s.w]
    def _tag(s,Z0,id_):m=s.g.Z!=Z0;s.I[m]=id_
    def new(s,cols,th=(.34,.93)):s.P.append((np.stack([hx(c) for c in cols]),th));return len(s.P)-1
    def shape(s,id_,pts,z,puff=14.,round_=.9,bump=None,cut=None,smooth=True,deep=.45,blur=2.2):
        """외곽선 모양 하나"""
        g=s.g;Z0=g.Z.copy();q=(closed(pts) if smooth else np.array(pts,float))+s.p;r=g.poly(q);m=r.m.copy()
        if min(m.shape)<2:return
        if cut is not None:m&=cut(r.X-s.p,r.Y-s.p)
        d=cv2.distanceTransform(np.pad(m.astype(np.uint8),2),cv2.DIST_L2,5)[2:-2,2:-2]/S;t=np.clip(d/puff,0,1);h=puff*np.sqrt(np.clip(1-(1-t)**2,0,1));h=cv2.GaussianBlur(h.astype(np.float32),(0,0),S*blur)
        if bump is not None:h=h+bump(r.X-s.p,r.Y-s.p,d)
        gy,gx=np.gradient(h.astype(np.float32));k=round_*S;g.put(r.sub(m),'808080',(-gx*k,-gy*k,np.ones(h.shape,np.float32)),z+h*deep,1.);s._tag(Z0,id_)
    def limb(s,id_,p,z,round_=1.,deep=.45,cut=None,bump=None):
        """마디 없이 매끈하게 휘는 막대. p=[(x,y,굵기,앞뒤)…]"""
        o=s.p;p=[(q[0]+o,q[1]+o)+tuple(q[2:]) for q in p];cut0,bump0=cut,bump
        if cut0:cut=lambda X,Y:cut0(X-o,Y-o)
        if bump0:bump=lambda X,Y,D:bump0(X-o,Y-o,D)
        Z0=s.g.Z.copy();body(s.g,chain(p,14) if len(p)>2 else [tuple(p[0])+(0,)*(4-len(p[0]))+tuple(p[1])+(0,)*(4-len(p[1]))],z,'808080',1.5,bump,flat=round_,deep=deep,soft=1.2,cut=cut);s._tag(Z0,id_)
    def line(s,pts,col,w=1,n=10,over=None):
        """안쪽 선(손가락 사이, 주름). 점들을 매끈하게 잇는다. over=이 재질 위에만 긋는다"""
        s.L.append((np.array(spline(np.array(pts,float),n)) if len(pts)>2 else np.array(pts,float),col,w,over))
    def tint(s,fn):s.T.append(fn)
    def fold(s,id_,pts,w,line=.72,lite=True):
        """옷 주름 한 줄: 휘는 선 아래로 초승달 모양 그늘이 지고, 선 위쪽에는 얇게 빛이 든다. w=그늘 폭(음수면 반대쪽)"""
        q=np.array(spline(np.array(pts,float),14) if len(pts)>2 else pts,float);d=np.gradient(q,axis=0);l=np.hypot(d[:,0],d[:,1])+1e-6;n=np.stack([-d[:,1]/l,d[:,0]/l],1);t=np.linspace(0,1,len(q));o=q+n*(w*np.sin(np.pi*np.clip(t*.95+.03,0,1))**.75)[:,None];up_=q-n*np.sign(w)*1.0
        def f(im,I,nl):
            h,wd=I.shape;P=s.P[id_][0];m=np.zeros((h,wd),np.uint8);cv2.fillPoly(m,[np.floor(np.concatenate([q,o[::-1]])).astype(np.int32)],1);im[(m>0)&(I==id_)]=P[2]
            if lite:m[:]=0;cv2.polylines(m,[np.floor(up_[int(len(q)*.12):int(len(q)*.62)]).astype(np.int32).reshape(-1,1,2)],False,1,1);im[(m>0)&(I==id_)]=P[1]
            m[:]=0;cv2.polylines(m,[np.floor(q[:max(2,int(len(q)*line))]).astype(np.int32).reshape(-1,1,2)],False,1,1);im[(m>0)&(I==id_)]=P[3];return im
        s.T.append(f)
    def done(s,light=(-.42,-.62,.66),cast=16,dith=.10,sh=.55):
        g=s.g;L=np.array(light,float);L/=np.linalg.norm(L);l2=math.hypot(L[0],L[1]);vis=_shadow(g.Z,L[0]/l2,L[1]/l2,L[2]/l2*2/S,int(cast*S/2),2.,18.,1.2) if cast else np.ones(g.Z.shape,np.float32)
        nl=s._in(cv2.blur(g.N@L.astype(np.float32),(S,S)));v=s._in(cv2.blur(vis,(S,S)));I=s._in(s.I);Z=s._in(g.Z);h,w=I.shape;b=np.tile(B4,(h//4+1,w//4+1))[:h,:w];t=nl+b*dith;t=np.where(v<.5,np.minimum(t,-1),t);im=np.zeros((h,w,3),np.float32)
        for i in range(1,len(s.P)):
            m=I==i;P,th=s.P[i];im=np.where(m[...,None],np.where((t<th[0])[...,None],P[2],np.where((t>th[1])[...,None],P[1],P[0])),im)
        a=I>0
        for fn in s.T:im=fn(im,I,nl)
        ln=np.zeros((h,w),bool);lc=np.zeros((h,w),int);PI,PZ=np.pad(I,1,mode='edge'),np.pad(Z,1,mode='edge')
        for dy,dx in ((0,1),(0,-1),(1,0),(-1,0)):
            n=PI[1+dy:h+1+dy,1+dx:w+1+dx];nz=PZ[1+dy:h+1+dy,1+dx:w+1+dx];e=a&(n!=I)&((n==0)|(nz>Z));ln|=e;lc=np.where(e,np.where(n==0,I,I),lc)
        for i in range(1,len(s.P)):im[ln&(I==i)]=s.P[i][0][3]
        for p,col,wd,ov in s.L:
            q=np.zeros((h,w),np.uint8);cv2.polylines(q,[np.floor(p).astype(np.int32).reshape(-1,1,2)],False,1,wd);im[(q>0)&(a if ov is None else I==ov)]=hx(col)
        return np.dstack([(np.clip(im,0,1)*255+.5).astype(np.uint8),(a*255).astype(np.uint8)])
def folds3(L):
    """옷 주름 높이. (x0,y0,x1,y1,휨,폭,깊이)"""
    def f(X,Y,D):
        h=np.zeros(X.shape,np.float32)
        for x0,y0,x1,y1,b,w,a in L:
            dx,dy=x1-x0,y1-y0;l=math.hypot(dx,dy);t=np.clip(((X-x0)*dx+(Y-y0)*dy)/(l*l),0,1);nx,ny=-dy/l,dx/l;off=b*4*t*(1-t);sd=(X-x0-dx*t-nx*off)*nx+(Y-y0-dy*t-ny*off)*ny;e=np.hypot(X-x0-dx*t-nx*off,Y-y0-dy*t-ny*off);h+=a*np.tanh(sd/w*1.6)*np.exp(-(e/(w*2.2))**2)*np.sin(np.pi*np.clip(t*.92+.04,0,1))**.7
        return h
    return f
