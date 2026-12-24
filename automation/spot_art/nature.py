# 바위·나무·풀·땅(높낮이 지형)·산
from gb import *
def rock(g,cx,cy,rx,ry,seed,z=0,alb='7f8fc0',dark='4c5a94',warm='d8b8a0',cell=(.62,1.0),p=3.0,rz=None,fog=0.,line=1.,floor=None,moss=0.,mossc=('5c8a2a','a8c038'),crack=1.,wet=None,bump=1.,top=0.,jag=1.):
    """바위: 둥근 덩어리를 세로로 긴 면 여러 개로 나누고, 틈은 어둡게, 볕 드는 모서리는 밝게"""
    r=g.box(cx-rx*1.3-1,cy-ry*1.3-1,cx+rx*1.3+1,min(cy+ry*1.15+1,floor if floor is not None else 1e9))
    if r is None:return
    q=min(rx,ry);wx=(fbm(r.X,r.Y,q*.9+1.5,q*.8+1.5,seed,2)-.5)*q*.46*jag+(fbm(r.X,r.Y,2.6,2.2,seed+3,2)-.5)*1.3;wy=(fbm(r.X,r.Y,q*.8+1.5,q*.9+1.5,seed+5,2)-.5)*q*.40*jag+(fbm(r.X,r.Y,3.,2.4,seed+8,2)-.5)*1.1
    u=(r.X-cx+wx)/rx;v=(r.Y-cy+wy)/ry;v=v-top*u*.35;pv=np.where(v<0,p+1.2,p);d=np.abs(u)**p+np.abs(v)**pv;r=r.sub(d<1)
    if not r.m.any():return
    f=lambda a,b:(np.sign(a)*np.minimum(1,np.abs(a))**(p-1)*1.25,np.sign(b)*np.minimum(1,np.abs(b))**(p-.8)*1.25)
    nx,ny=f(u,v);nz=np.sqrt(np.clip(1-d,0,1))*.95+.30
    sx,sy=max(4.6,rx*cell[0]),max(5.2,ry*cell[1]);wax,way=(fbm(r.X,r.Y,5,7,seed+21,2)-.5)*3.2,(fbm(r.X,r.Y,6,6,seed+22,2)-.5)*3.4
    f1,ed,ci,cxx,cyy,ex,ey=wor(r.X+wax,r.Y+way,sx,sy,seed+31);ed=ed*min(sx,sy)
    cu,cv=np.clip((cxx-cx)/rx,-.95,.95),np.clip((cyy-cy)/ry,-.95,.95);bx,by=f(cu,cv);tx,ty=(h01(ci,1)-.5)*1.15*bump,(h01(ci,2)-.62)*1.0*bump
    bev=1-sm(.0,1.5,ed);N=(nx*.45+bx*.6+tx+ex*bev*.75,ny*.45+by*.6+ty+ey*bev*.75,nz*.75+.35)
    # 큰 면 안의 잔면
    g1,e2,c2,_,_,ex2,ey2=wor(r.X+way*.6,r.Y+wax*.6,max(2.4,sx*.42),max(2.6,sy*.42),seed+41);e2=e2*max(2.4,sx*.42);b2=(1-sm(0,.8,e2))*(h01(c2,3)>.55);fine=sm(5,12,q);b2=b2*fine;N=(N[0]+(h01(c2,1)-.5)*.42*bump*fine+ex2*b2*.3,N[1]+(h01(c2,2)-.5)*.42*bump*fine+ey2*b2*.3,N[2])
    wd=.42+.55*fbm(r.X,r.Y,6,9,seed+51,2);ck=(1-sm(wd*.55,wd*1.15,ed))*crack*(fbm(r.X,r.Y,5,8,seed+52,2)>.34)
    a=mixc(alb,dark,np.clip(.30+(h01(ci,4)-.5)*.9+(fbm(r.X,r.Y,7,7,seed+61,3)-.5)*1.4+sm(.1,1.,v)*.35,0,1));a=a*(1-(fbm(r.X,r.Y,1.4,1.4,seed+62,1)>.80)*.16)[...,None]
    if warm:a=a*(1-(sm(.52,.75,fbm(r.X,r.Y,9,6,seed+63,3))*.45)[...,None])+C(warm)*(sm(.52,.75,fbm(r.X,r.Y,9,6,seed+63,3))*.45)[...,None]
    th=0.
    if moss:
        l=np.sqrt(N[0]**2+N[1]**2+N[2]**2);k=(-N[1]/l*.8-v*.35+(fbm(r.X,r.Y,3.2,2.6,seed+71,3)-.5)*1.5)>(1.05-moss);a=np.where(k[...,None],mixc(mossc[0],mossc[1],fbm(r.X,r.Y,1.8,1.5,seed+72,2)),a);ck=ck*np.where(k,.25,1);th=k*.35
    oc=(1-.72*ck)*(1-.32*sm(.35,1.,v))
    if wet is not None:k=sm(wet-1.5,wet+1.,r.Y+(fbm(r.X,r.Y,4,2,seed+81,2)-.5)*4);a=a*(1-.42*k)[...,None]
    g.put(r,a,N,z+(rz or q*.7)*np.sqrt(np.clip(1-d,0,1)),oc,fog,line=line,thin=th)
def crown(g,cl,seed,z,cols=('2f6a3a','6f9a2c','b8c23c'),leaf=(2.,1.2),dens=1.,fog=0.,line=.5,thin=.35,flat=.85,core=.80,n2=0.):
    """잎 뭉치 여러 개. cl = [(x, y, 반지름, 앞뒤)] """
    r=np.random.default_rng(seed);c0,c1,c2=map(C,cols);D=[]
    for q_ in sorted(cl,key=lambda c:(c[3],-c[1])):
        x,y,R,dz=q_[:4];mx,my,mk=(q_[4],q_[5],.58) if len(q_)>4 else (0.,0.,0.);zz=z+dz;tone=r.uniform(-.12,.12);b=g.box(x-R-2,y-R*flat-2,x+R+2,y+R*flat+2)
        if b is None:continue
        # 뭉치 안쪽의 어두운 속
        u,v=(b.X-x)/R,(b.Y-y)/(R*flat);q=u*u+v*v+(fbm(b.X,b.Y,R*.45+.8,R*.4+.8,seed+int(x*3),2)-.5)*.9
        D.append(('core',b.sub(q<core*core),c0*(.86+tone),(u*.8*(1-mk)+mx*mk,v*.8*(1-mk)+my*mk,.75),zz,.62));n=int(dens*(R/leaf[0])**2*7.5+5);a=r.uniform(0,2*math.pi,n);k=np.sqrt(r.random(n))*np.where(r.random(n)<.10,1.16,1.);dx,dy=np.cos(a)*k,np.sin(a)*k;o=np.argsort(-dy+r.normal(0,.12,n));dx,dy=dx[o],dy[o]
        ex,ey=dx*(1-mk)+mx*mk,dy*(1-mk)+my*mk;lit=np.clip(.52-ey*.55+ex*.18+r.normal(0,.20,n),0,1);col=np.where(lit[:,None]<.5,c0+(c1-c0)*(lit[:,None]*2),c1+(c2-c1)*(lit[:,None]*2-1))*(1+tone)*r.uniform(.90,1.10,n)[:,None]
        ang=np.arctan2(dy*.8+.55,dx*1.1)+r.normal(0,.45,n);sz=r.uniform(.78,1.25,n);nz=np.sqrt(np.clip(1-dx*dx*.8-dy*dy*.8,.05,1))
        D.append(np.c_[x+dx*R*.98,y+dy*R*flat*.98,leaf[0]*sz,leaf[1]*sz,ang,ex*.85+r.normal(0,.16,n),ey*.85-.12+r.normal(0,.16,n),nz*.8+.1,col,np.full(n,zz+.4),.70+.30*np.clip(.6-dy*.6,0,1),np.full(n,fog),np.full(n,line),np.full(n,thin),np.full(n,.55)])
    for d in D:
        if isinstance(d,tuple):g.put(d[1],d[2],d[3],d[4],d[5],fog,line=line,thin=thin*.6)
        else:dabs(g,d)
def tree(g,x,y,h,w,seed,z,cols=('2c6440','6c962e','b6c23e'),trunk='6a4a3a',fog=0.,leaf=(1.9,1.2),line=.35,n=None):
    """둥근 나무(멀리 있는 것). y=밑동"""
    r=np.random.default_rng(seed);tw=max(1.,w*.09)
    for k in (-1,0,1):q=np.array([(x-tw*.6+k*w*.10,y),(x+tw*.6+k*w*.10,y),(x+tw*.35+k*w*.26,y-h*.55),(x-tw*.35+k*w*.26,y-h*.55)]);(k==0 or w>14) and g.put(g.poly(q),trunk,(k*.2+.2,0,1),z-.5,.8,fog)
    n=n or int(5+w*.35);cl=[]
    for i in range(n):
        t=i/max(1,n-1);a=r.uniform(-1,1);yy=y-h*(.36+.60*r.random()**.9);k=(y-h*.36-yy)/(h*.6);span=w*.5*math.sqrt(max(.08,1-(k*1.25-.42)**2));R=w*r.uniform(.17,.27);cl.append((x+a*(span-R*.55),yy+R*.3,R,r.uniform(0,2.5)+(1-k)*1.2))
    cl.append((x,y-h*.62,w*.30,0.));crown(g,cl,seed+1,z,cols,leaf,1.,fog,line)
def conifer(g,x,y,h,w,seed,z,cols=('1f4c48','35703f','7a9a3a'),fog=0.,trunk='5a4038'):
    r=np.random.default_rng(seed);g.put(g.poly([(x-w*.05,y),(x+w*.05,y),(x+w*.03,y-h*.4),(x-w*.03,y-h*.4)]),trunk,(.2,0,1),z-.5,.7,fog);c0,c1,c2=map(C,cols);D=[];T=max(4,int(h/3.2))
    for i in range(T):
        t=(i+.5)/T;yy=y-h*(.10+.86*t);half=w*.5*(1-t)**.85+.5;n=int(4+half*3.2);dx=np.sort(r.uniform(-1,1,n));dx=dx[np.argsort(-np.abs(dx))];lit=np.clip(.35+dx*.35+r.normal(0,.2,n),0,1)[:,None];col=np.where(lit<.5,c0+(c1-c0)*lit*2,c1+(c2-c1)*(lit*2-1));D.append(np.c_[x+dx*half*.85,yy+np.abs(dx)*h*.055,np.full(n,1.2+half*.20),np.full(n,.9+half*.05),math.pi/2-dx*1.0+r.normal(0,.2,n),dx*.8,np.full(n,-.45),np.full(n,.6),col,np.full(n,z+t*1.5),.62+.38*np.abs(dx),np.full(n,fog),np.full(n,.3),np.full(n,.25),np.full(n,.5)])
    dabs(g,np.concatenate(D))
def grass(g,xs,ys,zs,seed,h=(2.,4.5),cols=('3f6e2a','9ab83a'),w=1.,fog=0.,thin=.4,bend=.9,occ=1.):
    r=np.random.default_rng(seed);n=len(xs);H=r.uniform(*h,n);a,b=map(C,cols);k=r.random(n)[:,None];lo=(a*(1-k*.35)+b*k*.35)*r.uniform(.85,1.1,n)[:,None];hi=(a*(.25*(1-k))+b*(1-.25*(1-k)))*r.uniform(.88,1.14,n)[:,None];o=np.argsort(ys)
    D=np.c_[xs,ys,H,r.normal(0,bend,n)*H*.30,np.full(n,w)*r.uniform(.8,1.3,n),lo,hi,zs,np.full(n,occ),np.full(n,fog),np.full(n,thin),r.normal(0,.35,n)];strokes(g,D[o])
# ── 높낮이 지형
@njit(fastmath=True,cache=True)
def _erode(H,n,seed,inertia,cap,ero,dep,evap,rad):
    np.random.seed(seed);h,w=H.shape
    for q in range(n):
        x=np.random.random()*(w-3)+1;y=np.random.random()*(h-3)+1;dx=dy=0.;v=1.;wa=1.;s=0.
        for k in range(64):
            ix=int(x);iy=int(y);u=x-ix;t=y-iy;a=H[iy,ix];b=H[iy,ix+1];c=H[iy+1,ix];d=H[iy+1,ix+1];gx=(b-a)*(1-t)+(d-c)*t;gy=(c-a)*(1-u)+(d-b)*u;h0=a*(1-u)*(1-t)+b*u*(1-t)+c*(1-u)*t+d*u*t
            dx=dx*inertia-gx*(1-inertia);dy=dy*inertia-gy*(1-inertia);l=math.sqrt(dx*dx+dy*dy)
            if l<1e-7:break
            dx/=l;dy/=l;x+=dx;y+=dy
            if x<1 or y<1 or x>=w-2 or y>=h-2:break
            jx=int(x);jy=int(y);u2=x-jx;t2=y-jy;h1=H[jy,jx]*(1-u2)*(1-t2)+H[jy,jx+1]*u2*(1-t2)+H[jy+1,jx]*(1-u2)*t2+H[jy+1,jx+1]*u2*t2;dh=h1-h0;cp=max(-dh,.01)*v*wa*cap
            if s>cp or dh>0:
                m=min(dh,s) if dh>0 else (s-cp)*dep;s-=m;H[iy,ix]+=m*(1-u)*(1-t);H[iy,ix+1]+=m*u*(1-t);H[iy+1,ix]+=m*(1-u)*t;H[iy+1,ix+1]+=m*u*t
            else:
                m=min((cp-s)*ero,-dh);s+=m;H[iy,ix]-=m*(1-u)*(1-t);H[iy,ix+1]-=m*u*(1-t);H[iy+1,ix]-=m*(1-u)*t;H[iy+1,ix+1]-=m*u*t
            v=math.sqrt(max(0.,v*v-dh*4.));wa*=1-evap
    return H
def erode(H,n=60000,seed=1,inertia=.08,cap=6.,ero=.3,dep=.25,evap=.02,rad=2):return _erode(H.astype(np.float64),n,seed,inertia,cap,ero,dep,evap,rad)
@njit(parallel=True,fastmath=True,cache=True)
def _march(H,Hx,Hz,gs,gx0,w,h,S,y0,se,ce,ymax):
    """앞에서 뒤로 훑으며 보이는 지형만 남긴다. 화면마다 깊이와 높이, 면 방향"""
    nz,nx=H.shape;W=np.full((h,w),-1.,np.float32);V=np.zeros((h,w),np.float32);A=np.zeros((h,w,3),np.float32)
    for i in prange(w):
        x=((i+.5)/S-gx0)/gs
        if x<0 or x>=nx+1:continue
        x=min(x,nx-1.001);ix=int(x);u=x-ix;top=int(ymax*S);pz=0.
        for k in range(nz):
            hh=H[k,ix]*(1-u)+H[k,ix+1]*u;y=(y0-k*gs*se-hh*ce)*S;j1=int(math.ceil(y-.5))
            if j1<top:
                a=-(Hx[k,ix]*(1-u)+Hx[k,ix+1]*u);b=Hz[k,ix]*(1-u)+Hz[k,ix+1]*u
                for j in range(max(0,j1),min(h,top)):W[j,i]=k*gs;V[j,i]=hh;A[j,i,0]=a;A[j,i,1]=-(ce-b*se);A[j,i,2]=max(.05,b*ce+se)
                top=j1
            if top<=0:break
    return W,V,A
class Land:
    """높낮이 지형 하나. H[깊이, x] 격자(간격 gs), 물가가 y0"""
    def __init__(s,g,H,gs,gx0,y0,elev=14.,z0=0.,ymax=None):
        s.g,s.H,s.gs,s.gx0,s.y0,s.z0=g,H.astype(np.float32),gs,gx0,y0,z0;s.se,s.ce=math.sin(math.radians(elev)),math.cos(math.radians(elev));Hz,Hx=np.gradient(s.H,gs)
        s.Hx,s.Hz=Hx,Hz;s.D,s.V,s.N=_march(s.H,Hx.astype(np.float32),Hz.astype(np.float32),gs,gx0,g.w,g.h,float(S),float(y0),s.se,s.ce,float(ymax or y0));s.m=s.D>=0;ys=np.nonzero(s.m.any(1))[0];xs=np.nonzero(s.m.any(0))[0];s.b=(ys[0],ys[-1]+1,xs[0],xs[-1]+1)
    def region(s):
        a,b,c,d=s.b;return R(a,b,c,d,s.m[a:b,c:d].copy(),s.g.X[a:b,c:d],s.g.Y[a:b,c:d]),s.D[a:b,c:d],s.V[a:b,c:d],s.N[a:b,c:d]
    def at(s,x,d):
        """땅 위의 자리(x, 물가에서 거리 d) → 화면 y, 앞뒤 z"""
        x=np.asarray(x,float);d=np.asarray(d,float);i=np.clip((x-s.gx0)/s.gs,0,s.H.shape[1]-1.01);k=np.clip(d/s.gs,0,s.H.shape[0]-1.01);a,b=i.astype(int),k.astype(int);u,v=i-a,k-b;h=(s.H[b,a]*(1-u)+s.H[b,a+1]*u)*(1-v)+(s.H[b+1,a]*(1-u)+s.H[b+1,a+1]*u)*v;return s.y0-d*s.se-h*s.ce,s.z0-d

def ridged(X,Z,seed,scales,amp=.30):
    """골과 능선. 물결 길이마다 높이를 제한해 비탈이 자연스럽다"""
    h=np.zeros(np.shape(X),np.float32)
    for i,q in enumerate(scales):h+=q*amp*(1-np.abs(fbm(X+13*i,Z+7*i,q,q*.9,seed+i*5,2)*2-1))
    return h
def tufts(g,land,n,seed,cols,fog,xr,dr,per=(7,16),spread=(3.,1.6),h=(1.2,3.),mask=None,lift=1.2):
    """땅 위에 포기로 모여 난 풀"""
    r=np.random.default_rng(seed);cx=r.uniform(*xr,n);cd=r.uniform(*dr,n);X=[];Dd=[]
    for a,b in zip(cx,cd):m=r.integers(*per);X.append(a+r.normal(0,spread[0],m));Dd.append(np.clip(b+r.normal(0,spread[1],m),dr[0],dr[1]))
    X,Dd=np.concatenate(X),np.concatenate(Dd)
    if mask is not None:k=mask(X,Dd);X,Dd=X[k],Dd[k]
    y,z=land.at(X,Dd);grass(g,X,y+.4,z+lift,seed+1,h,cols,1.,fog)

def masses(ms,seed,R=(7,13)):
    """큰 잎 덩어리 (x, y, 가로, 세로, 앞뒤) → 작은 뭉치 여럿. 아래쪽은 납작하다"""
    r=np.random.default_rng(seed);o=[]
    for x,y,a,b,dz in ms:
        n=int(5+a*b/70)
        for i in range(n):
            t=(i+r.uniform(0,.7))/n;an=i*2.39996+r.uniform(-.3,.3);k=math.sqrt(t);u,v=math.cos(an)*k,math.sin(an)*k;v=v*.62 if v>0 else v;rr=r.uniform(*R)*(1.12-.35*k)*min(1.,.45+b/36);o.append((x+u*(a-rr*.5),y+v*(b-rr*.4),rr,dz+(1-k)*3+v*1.2,u*.75,v*1.1-.22))
    return o
